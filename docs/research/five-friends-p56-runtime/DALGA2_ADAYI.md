# Dalga 2 metin adayı · 270 kitap

1 Aralık 2026. İkinci dalganın 90 kitabı v4 ve Dalga 1'in yanına ayrı bir genişleme paketi olarak eklendi. Her karakter-mod eşleşmesinde artık 6 v4, 6 Dalga 1 ve 6 Dalga 2 kitabı var (toplam 18). v4 ve Dalga 1 baytları değişmedi. `productionEnabled` ve `artApproved` kapalı kalıyor.

```sh
python3 Content/Pilots/five-friends-56-wave2-revisions/build_candidate.py \
  > MagicPaper/StoryEngineBridge/Pilots/P56/p56-wave2-text-candidate-v1.p56payload.json
swift test --package-path StoryEngine --filter P56Wave2CandidateTests
```

Aday SHA-256: `81e7c72d3f8bc649d3fb8b816e3cf65c0f8b1201da56babea472a0f3dc033bb9`.

## Paket sözleşmesi

- `P56Wave1Candidate(base:expansions:)` v4'ü bir veya daha çok genişleme paketiyle açar. Her paket kendi sürümü (`p56-wave2-text-candidate-v1`), davranış kimliği (`offline-p56-wave2-candidate-v1`) ve SHA-256'sıyla doğrulanır. Aynı paket iki kez, kitap kimliği, kurgu kimliği veya sayfa kaynağı paketler arasında tekrar ederse yükleme reddedilir.
- Dalga 2 kitabının sayfa izleri `p56_wave2_runtime_` önekini ve kendi paketindeki konumunu taşır. Kitaplığa kaydedilen kitap Dalga 2 kaynağına bağlanır; arşivden `P56SnapshotStore.loadExpansions` ile iki paket birlikte açılır.
- Üretici her sayfayı yazar kaynağına, causal kanıt alıntısına ve C3 güvenlik incelemesine hash ile bağlar. Karar sayfaları (L7-L9'da 2 ve 6, diğerlerinde 4 ve 6) çocuğa atfedilmiş olmalı ve alıntı sayfa metninde bulunmalı.
- Seçim kodu değişmedi: 270 kitap aynı okunmamış, göz atılmış, kurgu çeşitliliği ve Sürpriz ağırlıkları yolundan geçer.

## Süreklilik düzeltmeleri

İkinci dalga incelemesindeki yedi not ve çocuk güvenliği okumasının sekiz L8 dere kenarı notu tek sayfalık düzeltmeyle kapatıldı (`continuity.json`, kitap kimliği `_v2`). Her yeni sayfanın ayrı güvenlik kaydı `safety-revisions.json` içinde.

| Kitap | Sayfa | Düzeltme |
|---|---|---|
| a9 hedgehog e3 | 4 | Kestane uyurken yaprak getirmiyor; 5. sayfada uyanınca koyuyor |
| u7 hedgehog v1 | 4 | Tavşan dikenlerde kalırken yalnız kuzu ve ayı yerleşiyor |
| a7 hedgehog e3 | 4 | Deniz ipi Kestane'nin dikenlerinden çözüyor |
| a9 fox v1 | 3 | Hapşırık uğur böceğini düşürmüyor (canlıya dokunmama) |
| a8 cat v1 | 4 | "Sepet küçüldü" yerine "Sepetteki yük azaldı" |
| a8 bear e3 | 6 | "Sen ağırları" yerine "Sen kutuları" (yük hantal, ağır değil) |
| a8 fox e2 | 6 | Su şişesini Deniz taşıyor |
| l8 bear/cat/fox/hedgehog e3 | 6 | Deniz "kıyıdaki büyük taşa vardı, suya girmeden durdu" (çocuk güvenliği okuması) |
| l8 bear/cat/fox/hedgehog e2 | 7 | "Kıyının kuru kumuna vardılar. Sudan geride, …" (çocuk güvenliği okuması) |

Metin denetimi (`bes-arkadas/p56_text_lint.py`): 90/90 geçti; v4 + Dalga 1 + Dalga 2 havuzunda başka kitapta birebir geçen sayfa %0, sık tekrar eden cümle 0. Motor bütçesi (sayfa 18-38 kelime, cümle en fazla 14) İrem ve Ali Can adlarıyla, uyku kapanışı CalmEnding kuralıyla Python'da yeniden ölçüldü; hata yok.

Bilerek dokunulmayanlar: u9 bear v1 hayal çalısı (kitabın konusu; yalnız hayalde tadılıyor), u7 cat v1 kuzu sırası (seçim eylemden önce geliyor, çizimde dikkat), u9 owl e2 gerçek kar ile hayaldeki kar.

## Debug bağlantısı

`-mpP56Wave2Preview YES` ile Debug açıldığında Masal yaz isteği önce v4 + Dalga 1 + Dalga 2 adayını dener; `-mpP56Wave1Preview YES` eskisi gibi yalnız Dalga 1'i ekler. Aday yüklenemezse v4 yazıcısı çalışır. Release ayarı `*.p56payload.json` dosyalarını dışarıda bırakır.

## Açık kalanlar

- Dalga 1'deki A4 ve L4 gibi mekanizmaya özel durum geçişleri (ör. L7 gölge yönü, L9 denge, A9 yolun geçişten önce kurulması) Dalga 2 için henüz yazılmadı; Dalga 2 şimdilik kaynak, sıra, karar sayfası ve güvenlik denetimiyle sınırlı.
- Swift testleri bu ortamda koşturulamadı (Linux, Swift yok); macOS CI veya yerel Xcode koşusu gerekiyor.
- Simülatörde Masal yaz, kaydet, yeniden aç akışı ve 270 kitaplık paketin açılış süresi ölçülmedi.
