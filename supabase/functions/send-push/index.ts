// ─────────────────────────────────────────────────────
// Just One+ — Send Push Notification Edge Function
// Supabase Database Webhook + Admin HTTP POST → FCM
//
// İKİ MOD:
//   1. Webhook Modu: notifications tablosuna INSERT →
//      Tek kullanıcıya bildirim (device_tokens tablosundan token)
//   2. Toplu Gönderim Modu: Admin panelinden HTTP POST →
//      Hedef kitleye toplu bildirim (all_devices, guests_only, user_ids)
//
// Token Kaynağı: device_tokens tablosu
//   - Ziyaretçiler: user_id IS NULL
//   - Üyeler: user_id = UUID
//
// FCM Batch: sendEachForMulticast (max 500 token/istek)
// Geçersiz Token: Otomatik DELETE (messaging/registration-token-not-registered)
//
// iOS Bildirim Gereksinimleri:
//   - notification bloğu: iOS banner gösterimi için ZORUNLU
//   - apns.payload.aps: iOS-specific ayarlar (badge, sound, alert)
//   - apns-push-type: "alert" → iOS'un bildirimi görsel göstermesi için
//   - content-available: 1 → arka planda veri işleme
//   - mutable-content: 1 → bildirim içeriğini değiştirme (ileride)
// ─────────────────────────────────────────────────────

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient, SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2";
import admin from "npm:firebase-admin@12";

// ═══════════════════════════════════════════════════
// SABİTLER
// ═══════════════════════════════════════════════════

/** FCM sendEachForMulticast tek seferde max 500 token destekler */
const FCM_BATCH_SIZE = 500;

// ═══════════════════════════════════════════════════
// TİP TANIMLARI
// ═══════════════════════════════════════════════════

/** device_tokens tablosundan dönen satır */
interface DeviceToken {
  token: string;
}

/** Toplu gönderim isteğinin body yapısı */
interface BulkPayload {
  target_audience: "all_devices" | "guests_only" | "user_ids";
  user_ids?: string[];
  title: string;
  message: string;
  type?: string;
  action_route?: string;
}

/** FCM gönderim sonucu */
interface SendResult {
  totalTokens: number;
  successCount: number;
  failureCount: number;
  invalidTokensRemoved: number;
}

// ═══════════════════════════════════════════════════
// FIREBASE BAŞLATMA — Idempotent
// ═══════════════════════════════════════════════════

function initializeFirebase(): void {
  if (admin.apps.length > 0) {
    console.log("✅ [FCM] Firebase zaten başlatılmış, mevcut instance kullanılıyor.");
    return;
  }

  const serviceAccountJson = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!serviceAccountJson) {
    throw new Error(
      "❌ [FCM] FIREBASE_SERVICE_ACCOUNT environment variable bulunamadı! " +
      "Supabase Dashboard → Edge Functions → Secrets bölümünden ekleyin."
    );
  }

  try {
    const serviceAccount = JSON.parse(serviceAccountJson);
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount),
    });
    console.log("✅ [FCM] Firebase Admin SDK başarıyla başlatıldı.");
  } catch (error) {
    throw new Error(`❌ [FCM] Firebase başlatma hatası: ${(error as Error).message}`);
  }
}

// ═══════════════════════════════════════════════════
// SUPABASE CLIENT OLUŞTURMA
// ═══════════════════════════════════════════════════

function createSupabaseClient(): SupabaseClient {
  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  return createClient(supabaseUrl, supabaseServiceKey);
}

// ═══════════════════════════════════════════════════
// GEÇERSİZ TOKEN TEMİZLEME
// ═══════════════════════════════════════════════════

/**
 * FCM gönderim sonuçlarını tarar, geçersiz token'ları
 * device_tokens tablosundan siler.
 *
 * Geçersiz token nedenleri:
 * - Kullanıcı uygulamayı silmiş
 * - Token süresi dolmuş
 * - Cihaz resetlenmiş
 */
async function removeInvalidTokens(
  supabase: SupabaseClient,
  tokens: string[],
  responses: admin.messaging.SendResponse[],
): Promise<number> {
  const invalidTokens: string[] = [];

  responses.forEach((resp, idx) => {
    if (!resp.success) {
      const errorCode = resp.error?.code || "";
      if (
        errorCode === "messaging/registration-token-not-registered" ||
        errorCode === "messaging/invalid-registration-token"
      ) {
        invalidTokens.push(tokens[idx]);
      }
    }
  });

  if (invalidTokens.length === 0) return 0;

  try {
    const { error } = await supabase
      .from("device_tokens")
      .delete()
      .in("token", invalidTokens);

    if (error) {
      console.error(`⚠️ [Cleanup] Geçersiz token silme hatası: ${error.message}`);
      return 0;
    }

    console.log(`🗑️ [Cleanup] ${invalidTokens.length} geçersiz token device_tokens'dan silindi.`);
    return invalidTokens.length;
  } catch (e) {
    console.error(`⚠️ [Cleanup] Token temizleme hatası: ${(e as Error).message}`);
    return 0;
  }
}

// ═══════════════════════════════════════════════════
// ORTAK FCM GÖNDERİM FONKSİYONU
// ═══════════════════════════════════════════════════

/**
 * Token listesine FCM bildirimi gönderir.
 * 500'er batch'ler halinde sendEachForMulticast kullanır.
 * Geçersiz token'ları otomatik temizler.
 *
 * @param supabase - Supabase client (token temizleme için)
 * @param tokens - Gönderilecek FCM token listesi
 * @param notification - Bildirim başlık ve içerik
 * @param data - Data payload (deep link vb.)
 * @param badge - iOS badge sayısı (opsiyonel)
 */
async function sendToDevices(
  supabase: SupabaseClient,
  tokens: string[],
  notification: { title: string; body: string },
  data: Record<string, string>,
  badge?: number,
): Promise<SendResult> {
  const result: SendResult = {
    totalTokens: tokens.length,
    successCount: 0,
    failureCount: 0,
    invalidTokensRemoved: 0,
  };

  if (tokens.length === 0) {
    console.warn("⚠️ [FCM] Gönderilecek token bulunamadı.");
    return result;
  }

  console.log(`📤 [FCM] ${tokens.length} token'a bildirim gönderiliyor (batch: ${FCM_BATCH_SIZE})...`);

  // ── Token'ları batch'lere böl ──
  for (let i = 0; i < tokens.length; i += FCM_BATCH_SIZE) {
    const batchTokens = tokens.slice(i, i + FCM_BATCH_SIZE);
    const batchIndex = Math.floor(i / FCM_BATCH_SIZE) + 1;
    const totalBatches = Math.ceil(tokens.length / FCM_BATCH_SIZE);

    console.log(`📦 [FCM] Batch ${batchIndex}/${totalBatches} — ${batchTokens.length} token`);

    try {
      const multicastMessage: admin.messaging.MulticastMessage = {
        tokens: batchTokens,

        // ── TOP-LEVEL NOTIFICATION ──
        notification: {
          title: notification.title,
          body: notification.body,
        },

        // ── DATA PAYLOAD ──
        data,

        // ── ANDROID-SPECIFIC ──
        android: {
          priority: "high" as const,
          notification: {
            channelId: "just_one_plus_default",
            sound: "default",
            priority: "high" as const,
            defaultVibrateTimings: true,
            defaultSound: true,
          },
          ttl: 86400000, // 24 saat (milisaniye)
        },

        // ── iOS (APNs) SPECIFIC ──
        apns: {
          headers: {
            "apns-push-type": "alert",
            "apns-priority": "10",
          },
          payload: {
            aps: {
              alert: {
                title: notification.title,
                body: notification.body,
              },
              ...(badge !== undefined ? { badge } : {}),
              sound: "default",
              "content-available": 1,
              "mutable-content": 1,
            },
          },
        },
      };

      const response = await admin.messaging().sendEachForMulticast(multicastMessage);

      result.successCount += response.successCount;
      result.failureCount += response.failureCount;

      console.log(
        `   ├─ Başarılı: ${response.successCount}, Başarısız: ${response.failureCount}`
      );

      // ── Geçersiz token temizleme ──
      if (response.failureCount > 0) {
        const removed = await removeInvalidTokens(
          supabase,
          batchTokens,
          response.responses,
        );
        result.invalidTokensRemoved += removed;
      }
    } catch (error) {
      console.error(`❌ [FCM] Batch ${batchIndex} gönderim hatası: ${(error as Error).message}`);
      result.failureCount += batchTokens.length;
    }
  }

  console.log(
    `✅ [FCM] Gönderim tamamlandı — ` +
    `Toplam: ${result.totalTokens}, ` +
    `Başarılı: ${result.successCount}, ` +
    `Başarısız: ${result.failureCount}, ` +
    `Temizlenen: ${result.invalidTokensRemoved}`
  );

  return result;
}

// ═══════════════════════════════════════════════════
// WEBHOOK MODU — Bireysel Bildirim
// notifications tablosuna INSERT → tek kullanıcıya
// ═══════════════════════════════════════════════════

async function handleWebhookNotification(
  supabase: SupabaseClient,
  record: Record<string, unknown>,
): Promise<Response> {
  const { user_id, title, message, type, action_route } = record as {
    user_id: string;
    title: string;
    message: string;
    type?: string;
    action_route?: string;
    id?: string;
  };

  if (!user_id || !title || !message) {
    console.warn("⚠️ [Webhook] Eksik alan — user_id, title veya message boş.");
    return new Response(
      JSON.stringify({ success: false, error: "Eksik alanlar: user_id, title, message" }),
      { status: 400, headers: { "Content-Type": "application/json" } }
    );
  }

  console.log(`📋 [Webhook] user_id=${user_id}, title="${title}", type=${type || "system"}`);

  // ── device_tokens tablosundan kullanıcının tüm token'larını çek ──
  // Bir kullanıcının birden fazla cihazı olabilir (tablet + telefon)
  const { data: deviceTokens, error: tokenError } = await supabase
    .from("device_tokens")
    .select("token")
    .eq("user_id", user_id);

  if (tokenError) {
    console.error("❌ [Supabase] device_tokens sorgu hatası:", tokenError.message);
    return new Response(
      JSON.stringify({ success: false, error: `Token sorgu hatası: ${tokenError.message}` }),
      { status: 500, headers: { "Content-Type": "application/json" } }
    );
  }

  if (!deviceTokens || deviceTokens.length === 0) {
    console.warn(`⚠️ [FCM] Kullanıcının (${user_id}) kayıtlı cihazı yok — bildirim gönderilmedi.`);
    return new Response(
      JSON.stringify({ success: true, skipped: true, reason: "Kayıtlı cihaz bulunamadı" }),
      { status: 200, headers: { "Content-Type": "application/json" } }
    );
  }

  // ═══════════════════════════════════════════════════
  // OKUNMAMIŞ BİLDİRİM SAYISI — Dinamik Badge
  // ═══════════════════════════════════════════════════

  let unreadCount = 1; // Fallback
  try {
    const { count, error: countError } = await supabase
      .from("notifications")
      .select("*", { count: "exact", head: true })
      .eq("user_id", user_id)
      .eq("is_read", false)
      .is("deleted_at", null);

    if (!countError && count !== null) {
      unreadCount = count;
      console.log(`📊 [Badge] Okunmamış bildirim sayısı: ${unreadCount}`);
    } else {
      console.warn(`⚠️ [Badge] Unread count sorgusu başarısız, fallback=1: ${countError?.message}`);
    }
  } catch (e) {
    console.warn(`⚠️ [Badge] Unread count hatası, fallback=1: ${(e as Error).message}`);
  }

  // ── Data payload ──
  const data: Record<string, string> = {
    click_action: "FLUTTER_NOTIFICATION_CLICK",
    type: (type as string) || "system",
    route: (action_route as string) || "",
    action_route: (action_route as string) || "",
    notification_id: (record.id as string) || "",
  };

  const tokens = deviceTokens.map((dt: DeviceToken) => dt.token);

  console.log(`🚀 [FCM] Bildirim gönderiliyor — ${tokens.length} cihaz`);
  console.log(`   ├─ title: "${title}"`);
  console.log(`   ├─ body: "${message}"`);
  console.log(`   ├─ badge: ${unreadCount}`);
  console.log(`   └─ type: ${type || "system"}, route: ${action_route || "(yok)"}`);

  const result = await sendToDevices(
    supabase,
    tokens,
    { title: title as string, body: message as string },
    data,
    unreadCount,
  );

  return new Response(
    JSON.stringify({
      success: true,
      ...result,
    }),
    { status: 200, headers: { "Content-Type": "application/json" } }
  );
}

// ═══════════════════════════════════════════════════
// TOPLU GÖNDERİM MODU — Admin HTTP POST
// all_devices, guests_only, user_ids
// ═══════════════════════════════════════════════════

async function handleBulkNotification(
  supabase: SupabaseClient,
  payload: BulkPayload,
): Promise<Response> {
  const { target_audience, user_ids, title, message, type, action_route } = payload;

  // ── Validasyon ──
  if (!target_audience || !title || !message) {
    return new Response(
      JSON.stringify({ success: false, error: "Eksik alanlar: target_audience, title, message" }),
      { status: 400, headers: { "Content-Type": "application/json" } }
    );
  }

  if (target_audience === "user_ids" && (!user_ids || user_ids.length === 0)) {
    return new Response(
      JSON.stringify({ success: false, error: "user_ids boş — target_audience=user_ids ise zorunlu" }),
      { status: 400, headers: { "Content-Type": "application/json" } }
    );
  }

  console.log(`📋 [Bulk] target_audience=${target_audience}, title="${title}"`);

  // ── Hedef kitleye göre token sorgula ──
  let deviceTokens: DeviceToken[] | null = null;
  let queryError: { message: string } | null = null;

  switch (target_audience) {
    case "all_devices": {
      const { data, error } = await supabase
        .from("device_tokens")
        .select("token");
      deviceTokens = data;
      queryError = error;
      break;
    }
    case "guests_only": {
      const { data, error } = await supabase
        .from("device_tokens")
        .select("token")
        .is("user_id", null);
      deviceTokens = data;
      queryError = error;
      break;
    }
    case "user_ids": {
      const { data, error } = await supabase
        .from("device_tokens")
        .select("token")
        .in("user_id", user_ids!);
      deviceTokens = data;
      queryError = error;
      break;
    }
    default:
      return new Response(
        JSON.stringify({
          success: false,
          error: `Geçersiz target_audience: ${target_audience}. Geçerli değerler: all_devices, guests_only, user_ids`,
        }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
  }

  if (queryError) {
    console.error("❌ [Supabase] device_tokens sorgu hatası:", queryError.message);
    return new Response(
      JSON.stringify({ success: false, error: `Token sorgu hatası: ${queryError.message}` }),
      { status: 500, headers: { "Content-Type": "application/json" } }
    );
  }

  if (!deviceTokens || deviceTokens.length === 0) {
    console.warn(`⚠️ [Bulk] Hedef kitlede (${target_audience}) token bulunamadı.`);
    return new Response(
      JSON.stringify({ success: true, skipped: true, reason: "Hedef kitlede token bulunamadı" }),
      { status: 200, headers: { "Content-Type": "application/json" } }
    );
  }

  // ── Data payload ──
  const data: Record<string, string> = {
    click_action: "FLUTTER_NOTIFICATION_CLICK",
    type: type || "marketing",
    route: action_route || "",
    action_route: action_route || "",
  };

  const tokens = deviceTokens.map((dt: DeviceToken) => dt.token);

  console.log(`🚀 [Bulk] ${tokens.length} cihaza bildirim gönderiliyor (${target_audience})`);
  console.log(`   ├─ title: "${title}"`);
  console.log(`   └─ body: "${message}"`);

  // Toplu gönderimlerde badge kullanılmaz
  // (kullanıcı-spesifik unread count hesaplanamaz)
  const result = await sendToDevices(supabase, tokens, { title, body: message }, data);

  return new Response(
    JSON.stringify({
      success: true,
      target_audience,
      ...result,
    }),
    { status: 200, headers: { "Content-Type": "application/json" } }
  );
}

// ═══════════════════════════════════════════════════
// GÜVENLİK — Service Role Kontrolü
// ═══════════════════════════════════════════════════

/**
 * Toplu gönderim endpoint'i sadece service_role key ile
 * çağrılabilir. Authorization header'daki Bearer token
 * service_role key ile eşleşmeli.
 */
function isServiceRole(req: Request): boolean {
  const authHeader = req.headers.get("Authorization") || "";
  const token = authHeader.replace("Bearer ", "");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
  return token === serviceRoleKey;
}

// ═══════════════════════════════════════════════════
// EDGE FUNCTION — Ana Handler
// ═══════════════════════════════════════════════════

serve(async (req: Request) => {
  try {
    // ── Firebase'i başlat (idempotent) ──
    initializeFirebase();

    // ── Payload'u al ──
    const payload = await req.json();
    console.log("📨 [Edge Function] Payload alındı:", JSON.stringify(payload, null, 2));

    // ── Supabase client — service_role ile (RLS bypass) ──
    const supabase = createSupabaseClient();

    // ═══════════════════════════════════════════════════
    // MOD TESPİTİ
    //
    // Webhook modu: payload.record varsa (DB webhook INSERT)
    // Toplu gönderim modu: payload.target_audience varsa (HTTP POST)
    // ═══════════════════════════════════════════════════

    if (payload.record) {
      // ── WEBHOOK MODU — notifications INSERT tetikledi ──
      console.log("🔔 [Mod] Webhook modu — bireysel bildirim");

      // ── Güvenlik: Webhook Secret Kontrolü ──
      const webhookSecret = Deno.env.get("WEBHOOK_SECRET");
      const incomingSecret = req.headers.get("x-webhook-secret");

      if (!webhookSecret || incomingSecret !== webhookSecret) {
        console.warn("🚫 [Güvenlik] Geçersiz veya eksik x-webhook-secret header.");
        return new Response(
          JSON.stringify({ success: false, error: "Yetkisiz erişim: Geçersiz x-webhook-secret" }),
          { status: 401, headers: { "Content-Type": "application/json" } }
        );
      }

      return await handleWebhookNotification(supabase, payload.record);
    }

    if (payload.target_audience) {
      // ── TOPLU GÖNDERİM MODU — Admin HTTP POST ──
      console.log("📢 [Mod] Toplu gönderim modu");

      // Güvenlik kontrolü: Sadece service_role
      if (!isServiceRole(req)) {
        console.warn("🚫 [Güvenlik] Yetkisiz toplu gönderim denemesi.");
        return new Response(
          JSON.stringify({ success: false, error: "Yetkisiz — service_role key gerekli" }),
          { status: 403, headers: { "Content-Type": "application/json" } }
        );
      }

      return await handleBulkNotification(supabase, payload as BulkPayload);
    }

    // ── Bilinmeyen payload yapısı ──
    console.warn("⚠️ [Edge Function] Tanınmayan payload yapısı.");
    return new Response(
      JSON.stringify({
        success: false,
        error: "Tanınmayan payload. Beklenen: { record: ... } (webhook) veya { target_audience: ... } (bulk)",
      }),
      { status: 400, headers: { "Content-Type": "application/json" } }
    );
  } catch (error) {
    const err = error as Record<string, string>;
    const errorCode = err.code || "UNKNOWN";
    console.error("❌ [Edge Function] Hata:", errorCode, err.message);

    return new Response(
      JSON.stringify({ success: false, error: err.message, code: errorCode }),
      { status: 500, headers: { "Content-Type": "application/json" } }
    );
  }
});
