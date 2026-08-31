-- ─────────────────────────────────────────────────────
-- Just One+ — Featured Contents: content + image_url
-- Makale HTML gövdesi ve kapak görseli kolonları.
-- Idempotent: IF NOT EXISTS kullanır.
-- ─────────────────────────────────────────────────────

-- ── content kolonu — HTML makale gövdesi ──
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'featured_contents' AND column_name = 'content'
  ) THEN
    ALTER TABLE featured_contents
      ADD COLUMN content TEXT NULL;
    COMMENT ON COLUMN featured_contents.content
      IS 'Rich Text Editor çıktısı — HTML string. Sadece article türü için kullanılır.';
  END IF;
END
$$;

-- ── image_url kolonu — Makale kapak görseli (full-size) ──
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'featured_contents' AND column_name = 'image_url'
  ) THEN
    ALTER TABLE featured_contents
      ADD COLUMN image_url TEXT NULL;
    COMMENT ON COLUMN featured_contents.image_url
      IS 'Makale kapak görseli URL — thumbnail_url''dan bağımsız, detay ekranında kullanılır.';
  END IF;
END
$$;

-- ── Seed data güncelle — Mevcut makalelere örnek HTML content ekle ──
UPDATE featured_contents
SET content = '<h2>Protein Efsaneleri</h2>
<p>Günlük protein ihtiyacınız düşündüğünüzden farklı olabilir. Araştırmalar, <strong>kilogram başına 1.6-2.2 gram</strong> protein alımının kas gelişimi için yeterli olduğunu gösteriyor.</p>
<blockquote>Fazla protein tüketimi böbreklere zarar verir mi? Sağlıklı bireylerde yapılan çalışmalar bu iddiayı desteklemiyor.</blockquote>
<h3>Doğru Zamanlama</h3>
<p>Protein alım zamanlaması, toplam günlük alımdan <em>çok daha az</em> önemlidir. Antrenman sonrası &ldquo;anabolik pencere&rdquo; miti büyük ölçüde abartılmıştır.</p>
<ul>
<li>Günlük proteini <strong>3-4 öğüne</strong> eşit dağıtın</li>
<li>Uyku öncesi kazein tercih edin</li>
<li>Bitkisel protein kaynaklarını çeşitlendirin</li>
</ul>
<p>Sonuç olarak, beslenmede en önemli faktör <strong>tutarlılık</strong> ve <strong>toplam kalori dengesidir</strong>.</p>',
    image_url = 'https://images.unsplash.com/photo-1490645935967-10de6ba17061?w=1200'
WHERE id = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890';

UPDATE featured_contents
SET content = '<h2>Neden Uyku Bu Kadar Önemli?</h2>
<p>Kaliteli uyku, fiziksel performansın ve zihinsel sağlığın temel taşıdır. <strong>7-9 saat</strong> uyku, kas onarımı ve hormon dengesini optimize eder.</p>
<h3>7 Altın Kural</h3>
<ol>
<li><strong>Düzenli uyku saati</strong> belirleyin — hafta sonları da dahil</li>
<li>Yatak odasını <em>serin, karanlık ve sessiz</em> tutun</li>
<li>Uyumadan 2 saat önce ekran kullanımını azaltın</li>
<li>Kafein tüketimini öğleden sonra kesin</li>
<li>Akşam egzersizini yoğun değil, <strong>hafif</strong> tutun</li>
<li>Magnezyum ve çinko takviyesi değerlendirin</li>
<li>Uyku öncesi <strong>nefes egzersizleri</strong> yapın</li>
</ol>
<blockquote>Araştırmalara göre düzenli uyku, antrenman performansını %20 artırabilir.</blockquote>
<p>Küçük değişikliklerle uyku kalitenizi dramatik şekilde iyileştirebilirsiniz.</p>',
    image_url = 'https://images.unsplash.com/photo-1541781774459-bb2af2f05b55?w=1200'
WHERE id = 'c3d4e5f6-a7b8-9012-cdef-123456789012';

-- ── Migration tamamlandı ──
COMMENT ON TABLE featured_contents IS 'Just One+ Öne Çıkanlar: Ana sayfadaki yatay kaydırılabilir içerik kartları. content ve image_url kolonları makale HTML gövdesi ve kapak görseli için eklendi.';
