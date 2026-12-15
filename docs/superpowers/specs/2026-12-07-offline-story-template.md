# Offline Story Engine şablon sözleşmesi

7 Aralık 2026 tarihinde onaylanan bu sözleşme, katalog yazarının masal iskeletine, sayfa şablonuna ve metin seçeneğine hangi bilgiyi yazacağını tanımlar.

| Alan | Veri kaynağı ve kabul ölçütü |
|---|---|
| Yaş aralığı | `AgeBandResolver` profil yaşını 3–4, 5–6, 7–8 veya 9–10 bandına eşler. Her `CatalogBlueprint` bir `ageRange` taşır. Sayfa şablonu tek banda özgüyse `CatalogTemplate.ageBand` doldurulur. |
| Mod | İstek `bedtime`, `learning` veya `adventure` taşır. İskeletin anlatı ailesi ve olay akışı moda uygun olmalıdır. “Bana sürpriz yap” seçim stratejisidir. |
| Ana karakter | Çocuğun adı profilden, görsel özellikleri Character Bible’dan gelir. Yazar çocuğun eylemini ve bu eylemin sonucunu kurar. Bir hareket belirli bir eşlikçi yeteneği gerektiriyorsa metin seçeneğinde `capabilityRequire` ile belirtilir. |
| Kişiselleştirme | Metin seçeneği ihtiyaç duyduğu değerleri `requiredSlots` içinde bildirir. Örneğin `{{child.name}}` için `child.name` gerekir. Değer eksikse yalnızca eldeki verilerle tamamlanabilen uygun bir seçenek kullanılabilir. Okura ulaşan metinde boş yer tutucu kalamaz. |
| Güvenli dil | İskelet ve metin seçeneği hassas konuları `topics` ile bildirir. Seçim, ailenin kaçındığı konuları ve izin verdiği heyecan düzeyini gözetir. Editör, çocuğu utandıran ifadeleri eler ve uyku modunda son sahnenin gerilimi yatıştırdığını okuma sırasında doğrular. |
| Sonuç metni | Sonuç, sayfa planının son sayfasında okunan metindir. Çocuğun önceki eyleminin görülebilen veya duyulabilen bir sonucunu anlatır. Son metin, sayfanın bağlamına uygun seçeneğin `text` alanından kişiselleştirilir. |

## Örnek kapanış

5–6 yaş için bir uyku masalında çocuk kayıp zili bulup yerine asar. Son sayfa için yazar “{{child.name}} yorganını çekti. Pencereden hafif bir çın duyuldu.” metnini ve `child.name` gereksinimini bildirir. Profil adı İrem olduğunda ilk cümle “İrem yorganını çekti.” olarak okunur. Editör, zilin önceki sahnede yerine asıldığını ve son sesin yeni bir tehlike başlatmadığını kontrol eder.

## Model kaynakları

- [Yaş bandı çözümleyicisi](../../../StoryEngine/Sources/StoryEngine/Content/AgeBandResolver.swift)
- [Masal iskeleti ve sayfa planı](../../../StoryEngine/Sources/StoryEngine/Content/CatalogBlueprint.swift)
- [Sayfa şablonu ve metin seçenekleri](../../../StoryEngine/Sources/StoryEngine/Content/CatalogTemplate.swift)
- [Güvenlik konuları ve aile tercihleri](../../../StoryEngine/Sources/StoryEngine/Content/SafetyVocabulary.swift)
