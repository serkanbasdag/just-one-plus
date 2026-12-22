#!/bin/bash
# ─────────────────────────────────────────────────────
# Just One+ — iOS Full Clean & Rebuild Script
# APNs/FCM token sorunu sonrası tam temizlik.
#
# Kullanım:
#   chmod +x ios_full_clean.sh
#   ./ios_full_clean.sh
# ─────────────────────────────────────────────────────

set -e

echo "🧹 ═══════════════════════════════════════════"
echo "   Just One+ — iOS Full Clean & Rebuild"
echo "═══════════════════════════════════════════════"

# ── 1. Flutter temizliği ──
echo ""
echo "🔹 [1/7] Flutter clean..."
flutter clean

# ── 2. iOS Pods temizliği ──
echo ""
echo "🔹 [2/7] CocoaPods temizliği..."
cd ios
rm -rf Pods
rm -f Podfile.lock
cd ..

# ── 3. DerivedData temizliği (Xcode cache) ──
echo ""
echo "🔹 [3/7] Xcode DerivedData temizleniyor..."
rm -rf ~/Library/Developer/Xcode/DerivedData/*
echo "   ✅ DerivedData temizlendi."

# ── 4. Xcode build cache ──
echo ""
echo "🔹 [4/7] Xcode build cache temizleniyor..."
rm -rf ios/build
rm -rf build/

# ── 5. Flutter pub get ──
echo ""
echo "🔹 [5/7] Flutter pub get..."
flutter pub get

# ── 6. Pod install ──
echo ""
echo "🔹 [6/7] Pod install (repo-update ile)..."
cd ios
pod install --repo-update
cd ..

# ── 7. Sonuç ──
echo ""
echo "✅ ═══════════════════════════════════════════"
echo "   Temizlik tamamlandı!"
echo ""
echo "   Sonraki adımlar:"
echo "   1. Xcode'u tamamen kapat ve tekrar aç"
echo "   2. Fiziksel cihazı seç"
echo "   3. Product → Clean Build Folder (⌘+Shift+K)"
echo "   4. flutter run veya Xcode'dan Run (⌘+R)"
echo ""
echo "   Terminal loglarında şunu görmelisin:"
echo "   ✅ [APNs] Device token alındı ve Firebase'e iletildi."
echo "   ✅ [FCM] APNs token alındı (deneme X/5)"
echo "   ✅ [FCM] Token Supabase'e başarıyla kaydedildi."
echo "═══════════════════════════════════════════════"
