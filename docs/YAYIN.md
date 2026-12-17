# Yayın ve ölçüm (Faz 6)

Yol haritası: `docs/STARTUP_PLANI.md`. Marka: `docs/MARKA.md`. Bu belge yayına kadar kalan işi ve kimde olduğunu söyler.

## Durum (8 Kasım 2026)

| İş | Durum | Kimde |
|---|---|---|
| Onaylı anonim huni | Kod ve Firestore kuralı hazır; gönderim kapalı (`funnelUpload` bayrağı) | Batuhan: politika ve onay metni, kural deploy, bayrak |
| Uzaktan bayrak | Hazır: imzalı içerik akışındaki `flags` | Batuhan: akışı imzalayıp yayınlamak |
| Web ve yasal sayfalar | **Yayına engel (1 Aralık).** `magicpaper.app` bizim değil: başka bir ürünün (fatura/sözleşme OCR) sitesi, gizlilik sayfası İngilizce ve ses kaydından söz etmiyor. Uygulamadaki Gizlilik/Koşullar bağlantıları oraya gidiyor. `magicpaperkids.com` hâlâ yanıt vermiyor. Erişilebilirlik sayfası repoda yazıldı (`accessibility.html`), hiçbir alan adında yayında değil | Batuhan: alan adı kararı, sayfaları yayınlamak, sonra uygulama bağlantıları (aşağıda) |
| App Store görselleri | Testlerle birlikte, tüm fazlar bitince | Biz |
| TestFlight 5-10 aile | Bekliyor; aileler dış test grubuna eklenir | Batuhan: App Store Connect, aileler |
| Kids Category | Karar (2 Aralık 2026): ilk sürüm kategori dışında, Kitaplar (ikincil Eğitim) | |
| String Catalog | Bilerek ertelendi | |
| iPad | İlk sürüm yalnız iPhone (2 Aralık 2026) | |

## Huni

Kod `StoryEngineBridge/MPFunnel.swift`, kural `firebase/firestore.rules` (`validFunnel`), testler `FunnelAndFlagsTests` ve `firebase/tests/rules.test.mjs`.

Kurulum başına birer kez: `firstOpen`, `firstStory`, `firstFinish`, `account`, `parentRoom`, `firstWeek`. Giden yalnızca adım, kurulumdan beri gün ve kaba değer. İlk masal ve ilk bitişte değer saniye kovası, ilk haftada okunan gün sayısı. Ad, yaş, kimlik, cihaz, tarih ve masal gitmez.

Planın başarı ölçütleriyle eşleşme:

| Ölçüt | Adım |
|---|---|
| İlk masala süre | `firstStory.value` |
| İlk masalı bitirme | `firstFinish` / `firstOpen` |
| Hesap dönüşümü | `account` / `firstOpen` |
| 7 günde okunan gün | `firstWeek.value` |
| "Büyükler için"i bulma | `parentRoom` / `firstOpen` |

İlk masala dokunuş sayısı ölçülmüyor: UI testi zaten 3 dokunuşu sabitliyor.

**Neden kapalı:** gizlilik politikası ve uygulama içi onay metni bugün anonim veri olarak yalnızca okuma bilgisini sayıyor. Huni yeni bir tür. Açmadan önce:

1. Gizlilik politikasına "Anonim kullanım adımları" maddesi eklenir: liste yukarıda.
2. Onay metni güncellenir; gerekiyorsa sürümü artar (`ConsentRecord.version`).
3. `firebase deploy --only firestore:rules`.
4. İçerik akışına `"flags": {"funnelUpload": true}` eklenip imzalanır.

O zamana kadar olaylar cihazda bekler. Ebeveyn paylaşımı kapatırsa bekleyenler silinir.

**Ses kaydı (1 Aralık):** `PRIVACY_POLICY.md` ve `privacy_policy.html` 2.2 taslağına çekildi: "Kendi sesin" ne kaydeder, nerede durur, kim açar, ne zaman silinir. Uygulamadaki genel onay metni ("Ses kaydı yapılmaz") ve onay ekranı özeti hâlâ eski; önerilen cümleler ve avukata sorular `docs/KVKK_Onay_Taslagi_Ses_Kaydi.md`'de. Özellik Release'te kapalı; avukat onayı olmadan açılmaz.

## Yasal bağlantılar (1 Aralık)

Uygulamada `https://magicpaper.app/privacy` ve `/terms` geçen yerler: `Views/SettingsView.swift`, `Screens/PaywallView.swift` (iki yer), `Screens/Account/AccountCopy.swift`. `TERMS_OF_SERVICE.md`'deki `destek@` ve `legal@magicpaper.app` adresleri de o alan adında. Önerilen yol:

1. `magicpaperkids.com`'u Firebase Hosting'e bağlamak (e-posta zaten bu alan adında).
2. `privacy_policy.html`, `terms_of_service.html`, `accessibility.html`'i oraya `/gizlilik`, `/kosullar`, `/erisilebilirlik` olarak koymak.
3. Uygulamadaki dört bağlantıyı ve koşullardaki e-postaları yeni adrese çevirmek; App Store Connect'teki gizlilik URL'sini de.

**18 Aralık 2026, ara çözüm:** Ana sayfa (`hosting/site-home/index.html`) ve gizlilik politikası (`hosting/public/privacy/index.html`, `legal/privacy_policy.html`'in kopyası) `https://magicpaper-393a7-f2d31.web.app` ve `/privacy` adresinde yayında. Yayın, canlıdaki dosyaları (masallar, içerik akışı, yazı tipi) aynen koruyan küçük bir kümeyle yapıldı; `hosting/public`'teki tanıtım sayfası, `s/`, `i/`, `masal-assets/` yayınlanmadı. Uygulamadaki gizlilik bağlantıları bu adrese çevrildi. Koşullar da yeniden yazılıp (sürüm 2.0, 18 Aralık; hizmeti sunan Batuhan Demir, Sakarya) `/terms` adresinde yayınlandı (`hosting/public/terms/index.html`); uygulamadaki koşul bağlantıları da bu adrese çevrildi. İki metnin başında hâlâ "taslak, hukuki onay bekliyor" yazıyor; avukat onayından sonra kalkar. `magicpaperkids.com` bağlanınca adresler oraya taşınır.

Repodaki `privacy.html` artık `magicpaper.app`'e değil yanındaki `privacy_policy.html`'e yönlendiriyor; iki yasal sayfanın "Web:" satırı kaldırıldı.

## Uzaktan bayrak

`ContentFeed.flags` (isteğe bağlı) → `MPRemoteFlags`. Yalnızca `MPRemoteFlags.Flag` içindeki adlar okunur, imzasız akış hiç okunmaz. Bayrak yoksa koddaki varsayılan geçerli.

| Bayrak | Varsayılan | Ne açar |
|---|---|---|
| `sleepMode` | kapalı | Uyku modu v2 (`docs/UYKU_MODU_V2_PLANI.md`'deki açıklar kapanmadan açılmaz) |
| `funnelUpload` | kapalı | Huni gönderimi (yukarıdaki dört adım) |

## Kids Category önerisi

**Öneri: ilk sürüm Kids Category dışında, "Kitaplar" ya da "Eğitim" kategorisinde, 4+ yaş derecesiyle.**

Gerekçe ([App Store yönergeleri 1.3 ve 5.1.4](https://developer.apple.com/app-store/review/guidelines/)):

- Kids Category'de üçüncü taraf analitik ve reklam yok. Bizde ikisi de yok; ama Firebase SDK'ları ve Google ile giriş inceleme sırasında ayrıca sorgulanabilir.
- Uygulama dışına bağlantı ve satın alma ebeveyn kapısı ister. Bizde kapı var (`EbeveynKapisi`), ama her yolun cihazda denetlenmesi gerekir.
- Kids Category'ye girilince çıkmak zor, her güncelleme bu kurallarla incelenir. Önce dışarıda yayınlayıp TestFlight ve ilk sürümle doğrulamak daha az risk.

Kategori dışında da aynı kurallara uyuyoruz: üçüncü taraf analitik yok, satın alma ve dış bağlantı kapının arkasında.

## TestFlight (5-10 aile)

1. App Store Connect'te **dış test (External Testing)** grubu: aileler ekibin üyesi olmadığı için iç test grubuna eklenemez; ilk dış derleme Apple'ın beta incelemesinden geçer (genellikle 1 gün). Ailelerin e-postaları Batuhan'da.
2. Derleme: `ci_scripts` ve Xcode Cloud, ya da `ExportOptions.plist` ile arşiv.
3. Ailelerden istenen: bir hafta, akşam okuması. Ebeveyne üç soru: ilk masala nasıl vardınız, masal sonu çocukta ne yaptı, "Büyükler için"i buldunuz mu?
4. Huni açıksa sayılar; değilse gözlem notları.

## Bilerek ertelenenler

- **String Catalog:** uygulama yalnızca Türkçe. Taşıma bütün ekranlara dokunur, bugün kullanıcıya bir şey kazandırmaz. İkinci dil kararıyla yapılır.
- **iPad (`sidebarAdaptable`):** ilk sürüm yalnız iPhone (`TARGETED_DEVICE_FAMILY = 1`, 2 Aralık 2026). Yayınlanmış bir uygulamanın iPad desteği sonradan kaldırılamaz; iPad sonradan eklenebilir. Kenar çubuğu "Masal yaz" dairesinin rolünü değiştirir; iPad simülatöründe ayrı tasarım turu ister.
