# Onay metni taslağı: Kendi sesin (FAZ 18)

Durum: **taslak, avukat onayı bekliyor.** Özellik Release'te kapalı (`FamilyFeatureAccess`, yalnızca
DEBUG'da geliştirici ayarıyla açılır). Bayrak açılmadan önce bu belge, `PRIVACY_POLICY.md` 2.2 ve
`privacy_policy.html` bir KVKK avukatına onaylatılmalı.

## Kod bugün ne yapıyor (1 Aralık 2026'da okundu)

| Konu | Kod | Davranış |
|---|---|---|
| Kim kaydeder | `VoiceRecordingView`, `MPVoiceRecorder` | Ebeveyn alanından, ebeveyn kapısının arkasından. Kaydeden yetişkin. Çocuktan ses istenmez, ama ortamdaki sesler kayda girebilir. |
| Biçim | `MPVoiceRecorder.settings` | AAC (m4a), tek kanal, 22 kHz, 48 kbps; sayfa başına en çok 180 sn (`VoiceRecordingStore.maxPageSeconds`). Yazıya dökme, ses tanıma, ses izi yok. |
| Cihazda | `VoiceRecordingStore` | `Application Support/Voice/{storyID}/{page}.m4a`, klasör cihaz yedeğinden hariç (`isExcludedFromBackup`). |
| Sunucuda | `FirebaseVoiceRemote`, `storage.rules` | Firebase Storage `families/{fid}/voice/{storyID}/{page}.m4a`. Okuma: ailenin kurucusu ve üyeleri. Yazma: kurucu ve `parent` rolü, sunucuda rıza kaydı varsa, `audio/mp4` ve 4 MB altı. İndirme URL'si üretilmez. |
| Üst veri | `VoiceRecordingSet`, aile eşitlemesi | Firestore'da masal başına: kaydedilen sayfalar → saniye, sayfa → kaydeden uid. |
| Rıza | `VoiceConsent` | Ayrı rıza, kaydeden her yetişkinden bir kez. `families/{fid}/voiceConsents/{uid}`: `version` (`voice-2026-10`), `acceptedAt`, `clientAcceptedAt`. Yazılmazsa kayıt başlamaz. |
| Mikrofon izni | `Info.plist` | "Kendi sesin: masalı senin sesinle kaydetmek için. Kayıt yalnızca ebeveyn alanından başlar ve aile hesabında saklanır." |
| Paylaşım | `FirebaseShareRemote` | Sesli bağlantıda seçilen sayfaların kopyası `shares/{token}/...`; süre bitene kadar bağlantıyı bilen herkese açık. Cloud Function her gün 04:00'te süresi dolanları siler (en geç 31 gün). |
| Silme | `VoiceRecordingStore.deletePages/deleteAll`, `AccountService.leaveFamily`, `FirestoreFamilyRemote.deleteEverything` | Masal başına silme; rızayı geri çekme, aileden ayrılma ve üye hesabını silme o yetişkinin kayıtlarını siler; kurucunun hesap silmesi bütün ses klasörünü, rıza kayıtlarını ve paylaşım kopyalarını siler. |

Uygulanan seçenek: **B (kayıtlar hesapta), ayrı ses rızasıyla.** Aşağıdaki A seçeneği yalnızca kayıt
için duruyor.

## Hâlâ çelişen metinler (avukat onayından sonra düzeltilmeli)

1. **Genel onay metni** `ParentConsentText` (sürüm `2026-10-07`), "Saklanmayanlar": "Ses kaydı yapılmaz."
   Özellik açılınca bu cümle yanlış olur. Önerilen:
   > Çocuğunuzdan ses kaydı istenmez. Kendi sesinizle masal okumayı seçerseniz bunun için ayrıca onayınız istenir.

   Metin değişince `version` artar ve her ebeveyn bir kez yeniden onaylar. Bu yüzden bu PR'de
   değiştirilmedi; karar ve sürüm avukat onayıyla birlikte.
2. **Onay ekranı özeti** `ParentConsentView.summary`: "Fotoğraf, konum ya da ses kaydı istemiyoruz."
   Önerilen: "Fotoğraf ya da konum istemiyoruz. Çocuğundan ses kaydı istemiyoruz."
3. `PRIVACY_POLICY.md` ve `privacy_policy.html` bu PR'de 2.2'ye çekildi.

## Ne değişir

Bu metin uygulanınca sürüm yükselir (ör. `2026-10-xx`) ve her ebeveyn bir kez yeniden onaylar
(`AppGate.consent`). Hesap iki kaydı da tutar.

### "Saklanmayanlar" bölümünden çıkacak cümle

> Ses kaydı yapılmaz.

### Yeni bölüm: "Ses kayıtları"

**Seçenek A, kayıtlar yalnızca cihazda (bugünkü kod):**

> Kendi sesin özelliğini kullanırsan masal sayfalarını okuyan kendi sesin bu cihazda saklanır.
> Kayıt hiçbir yere gönderilmez, cihaz yedeğine de girmez. Çocuğunun sesi kaydedilmez. Kaydı,
> masalı ya da bütün verileri Ayarlar > Gizlilik ve veri'den istediğin an silebilirsin.

**Seçenek B, kayıtlar hesapta (FAZ 18 planı, Firebase Storage):**

> Kendi sesin özelliğini kullanırsan masal sayfalarını okuyan kendi sesin, ailenin diğer
> cihazlarında da çalsın diye hesabında saklanır ve yalnızca bu hesaptan açılabilir. Çocuğunun
> sesi kaydedilmez. Kayıtlar Google Firebase sunucularında, yurt dışında olabilir; bu onay
> aktarımı da kapsar. Hesabı silince kayıtlar da kalıcı olarak silinir.

### Mikrofon izni metni (iOS, uygulandı)

Eski: "Masalı kendi sesinle okuyup kaydetmek için. Kayıt yalnızca bu cihazda kalır."
Bugünkü (`Info.plist`, B seçeneğine göre güncellendi):

> Kendi sesin: masalı senin sesinle kaydetmek için. Kayıt yalnızca ebeveyn alanından başlar ve aile hesabında saklanır.

## Açık sorular (hukuk)

1. Ebeveynin kendi sesi "kişisel veri" olarak açık rızada ayrıca anılmalı mı, yoksa genel onay yeter mi?
2. Seçenek B'de yurt dışı aktarım cümlesi bugünkü "Nerede" bölümüyle birleşebilir mi?
3. Kids kategorisinde mikrofon izni için ek açıklama gerekiyor mu (App Review 1.3, 5.1.4)?
4. Ebeveynin sesi tek başına "biyometrik veri" (KVKK m.6, özel nitelikli) sayılır mı? Kod sesten kimlik
   çıkarmıyor; yine de metinde bunun söylenmesi yeterli mi?
5. Kayıtta ortamdan çocuğun sesi duyulabilir. Bunu metinde anmak yeter mi, yoksa ek bir uyarı mı gerekir?
6. Sesli paylaşım bağlantısı bağlantıyı bilen herkese açık: bu, üçüncü kişilere aktarım sayılır mı ve
   rıza metninde ayrıca anılmalı mı?
7. Aileden ayrılan yetişkinin sesi, daha önce oluşturulmuş ve süresi dolmamış paylaşım kopyalarında
   bağlantı süresi bitene kadar kalır (en geç 31 gün). Bu kabul edilebilir mi?
