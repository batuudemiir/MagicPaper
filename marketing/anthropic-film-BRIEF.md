# MagicPaper · Dünya bir masalla açılır

22 Kasım 2026. Kullanıcı onayı: içerik ve kurgu referansa yakın; bilim, doğa, uzay ve insan görüntüleri korunacak. 40–45 saniyelik çocuk/kitap ağırlıklı alternatif reddedildi.

## Referans incelemesi

Kaynaklar: https://x.com/AnthropicAI/status/2123431689934291083 ve https://www.instagram.com/p/Df7T5qjuW4g/

İki dosya da indirildi ve süreleri 72 saniye olarak ölçüldü. Görsel inceleme: Instagram sürümünde saniyelik, X sürümünde altı saniyelik kare örnekleri; ses transkripsiyonu yapılmadı. X sürümü esas alınır. Instagram sürümünde bazı planlar farklıdır.

- 0–5 sn: açık zeminde tipografik logo kuruluşu.
- 5–36 sn: bilim, insan, teknoloji, doğa görüntüleri. Sorular görüntüler arasında kelime kelime sürer. Beyaz, ortalanmış serif tipografi; bazı kelimelerde büyüme ve harflerin ayrılması. Planların çoğu yaklaşık 0,5–2 sn.
- 36–40 sn: yıldız alanı ve küçük Dünya; görsel yoğunluktan sonra nefes.
- 40–61 sn: hızlanan, birbirinden çok farklı kullanım örnekleri. Küçük teknik etiketler; renk ve ölçek karşıtlıkları.
- 61–67 sn: açık zeminde ortak geleceğe bağlanan kısa cümle.
- 67–72 sn: logo dönüşü.

“Endüstri 5.0” izleyici yorumudur; videonun doğruladığı teknik bir sınıflandırma değildir. Etkiyi yaratan, mikrodan gezegene ölçek değişimi, farklı alanların aynı ritimde birleşmesi ve art arda açılan olasılıklardır. Hangi yazılımla yapıldığı görüntüden saptanamaz. Benzer sonuç stok görüntü kurgu, renk düzenleme, hareketli tipografi, hız/zoom ve ses tasarımıyla yapılabilir.

## Uyarlama

72 sn, 1920×1080, 30 fps ana master; referansın yatay kompozisyonu korunur. Ayrı 1080×1920 sosyal sürüm aynı zaman çizelgesini yeniden yerleştirir. Gerçek internet videoları kullanılır; Anthropic logosu, filmi ve müziği çıktı içinde kullanılmaz.

0–5 logo. 5–36 sorular: “Bir soru / dünyayı / değiştirebilir mi?” → laboratuvar ve insan; “Bir damlada / bir okyanus?” → pipet ve sualtı; “Bir tohumda / koca bir orman?” → çiçek ve orman; “Ya yıldızlara / başka bir gözle / baksak?” → gökyüzü ve Dünya; “Bütün bu dünya / bir çocuğun / masalına / sığar mı?” → doğa, bilim, okuma. 36–40 küçük Dünya ve sessiz görsel duraklama. 40–61 hızlanan bilim/doğa/uzay görüntüleri, masal çağrışımlı kısa etiketler. 61–67 kapanış: “Dünya sorularla büyür. / Masallar da çocuklarla.” 67–72 MagicPaper; “Her çocuğun kendine ait bir masal dünyası.”

Tipografi: ana marka Baloo 2 / Nunito; soru katmanında referansa yakın editoryal serif. Kapanış beyaz, mor #6A47B8, mürekkep #2E1E3E. Lisanslı stok görüntüler ürünün tıp veya araştırma yaptığı iddiası olarak sunulmaz. Yeni ses tasarımı: nabız, piyano benzeri tonlar, atmosfer, yükseliş ve nefes aralığı; kaynak müzik kopyalanmaz.

## Uygulama planı

- [x] `marketing/anthropic-style-film/`: ayrı Remotion projesi, React, TypeScript, yerel medya.
- [x] `public/footage/` ve `SOURCES.json`: Pexels kaynak kimliği, sayfa, medya URL'si, üretici, lisans ve indirme kaydı. İndirilen videoların karelerini incele, kullanılabilir sürelerini doğrula.
- [x] `src/timeline.ts`: bütün planlar, soru kelimeleri, konumlar ve süreler. React bileşenleri logo, soru montajı, Dünya durağı, hızlı montaj ve kapanış olarak ayrılır. Bütün hareketler kare tabanlıdır.
- [x] `scripts/`: kaynak alma, klip hazırlama ve özgün ses üretme. Dosyalar yerel olduğu için render sırasında internet gerekmez.
- [x] Plan sonunda TypeScript, medya/zaman çizelgesi doğrulaması; iki en boy oranından örnek kare incelemesi; MP4 render; çıktı süre ve codec kontrolü.
- [x] README, inceleme/kaynak notları ve DEMO_CHANGELOG kaydı. Uygulama kodu değiştirilmez.

## Teslim doğrulaması

22 Kasım 2026: `npm run verify` geçti. Her iki MP4 baştan sona çözüldü: 72,00 sn, 2160 kare, 30 fps, H.264/AAC. Yatay 1920×1080 (45.728.554 bayt), dikey 1080×1920 (42.218.936 bayt). Ses tepe −3,3 dB, ortalama −18,9 dB. 12 kaynak karesi, iki formatta 6 ayrı kompozisyon karesi ve final dosyalardan 12’şer kare incelendi. Kaynak adresleri ve Dünya kırpması inceleme bulguları düzeltildi. Ayrıntılı sonuç `marketing/anthropic-style-film/out/verification.json` içinde. Uygulama testi/simülatör çalıştırılmadı.
