# Gizlilik Politikası - MagicPaper

**Son Güncelleme**: 1 Aralık 2026
**Versiyon**: 2.2 (taslak)

> Hukuki gözden geçirme bekliyor. Bu sürüm, uygulamanın Ekim 2026'daki gerçek davranışını anlatmak için
> FAZ 16'da yeniden yazıldı (ebeveyn hesabı, senkron, anonim okuma bilgisi, uzaktan içerik). Yayından önce
> KVKK danışmanı tarafından onaylanmalı; Firestore bölgesi ve yurt dışı aktarım bölümü buna bağlı.
>
> 2.1 taslağı FAZ 18'in aile özelliklerini ekler (Kendi sesin, Aile üyeleri, Aileyle paylaş, Haftalık özet).
> Bu özellikler yayında bayrakla kapalıdır; bayrak açılmadan önce bu sürüm onaylanmış olmalıdır.
>
> 2.2 taslağı (1 Aralık 2026) "Kendi sesin" bölümünü kodun bugünkü davranışına göre ayrıntılandırır
> (ne kaydedilir, nerede durur, kim açar, ne zaman silinir) ve web adresinin henüz yayında olmadığını not eder.
> Ses kaydı kişisel veri olarak açık rızayla işlenir; metin avukat onayı olmadan yayınlanmamalıdır.

## Giriş

MagicPaper ("biz", "uygulama"), çocuklar için kişiselleştirilmiş masallar yazan bir uygulamadır. Uygulamayı
ebeveyn kurar ve yönetir; hesap ebeveynindir, çocuk giriş yapmaz. Bu politika hangi bilgilerin nerede
saklandığını, neden saklandığını ve nasıl silineceğini anlatır.

Masal metinleri cihazda, internet bağlantısı olmadan yazılır. Masal yazmak için çocuğa ait hiçbir bilgi bir
yapay zekâ servisine gönderilmez.

## Toplanan Bilgiler

### 1. Ebeveyn hesabı

Uygulama, ebeveynin Apple ile Giriş Yap ya da Google ile giriş yapmasını ister.

- **Saklanan**: Firebase Authentication'ın verdiği hesap kimliği ve giriş yöntemi (Apple ya da Google).
- **E-posta**: Apple ile girişte ad istenmez, e-posta istenir (Apple gizli aktarma adresi de verebilir);
  Google ile girişte e-posta Google'dan gelir. E-posta giriş hizmetinde (Firebase Authentication) durur.
  MagicPaper onu yalnızca ebeveyn Haftalık özeti açarsa kullanır (aşağıda, 5. madde).
- Ad saklanmaz.

### 2. Ebeveynin girdiği çocuk bilgileri

- Çocuğun adı ve yaşı
- Sevdiği şeyler (ilgi alanları, hazır bir listeden)
- Kitap karakteri seçimleri (hazır parçalardan; fotoğraf değil)
- Masal ailem: ebeveynin eklediği karakter adları ve ilişki türü (kardeş, arkadaş, hayvan, hayali varlık)

**Toplanmayanlar**: Çocuk fotoğrafı hiçbir yere gönderilmez. Cinsiyet sorulmaz. Uygulama çocuktan ses
kaydı istemez; mikrofon yalnızca ebeveynin başlattığı "Kendi sesin" kaydında açılır (aşağıda, 5. madde).

### 3. Uygulamanın ürettiği bilgiler

- Yazılan masallar (metin, başlık, hangi içerikten yazıldığı)
- Seriler ve hangi bölümün açıldığı
- Okuma ilerlemesi (bir masalın hangi sayfasında kalındığı, en son ne zaman okunduğu)

### 4. Anonim okuma bilgisi (isteğe bağlı)

Ebeveyn "Okuma bilgisini paylaş" seçeneğini açık bırakırsa, her okumadan sonra şu bilgi gönderilir:
masalın modu, hangi hazır içerikten yazıldığı (içerik kimlikleri), yol arkadaşının türü, Masal ailem
karakterinin yalnızca ilişki türü, yaş bandı (örn. "5-6"), ulaşılan sayfa ve sayfa sayısı, bitirilip
bitirilmediği, tekrar okunup okunmadığı ve gün (saat yok).

- **İçinde olmayanlar**: Çocuğun adı, tam yaşı, Masal ailem adları, hesap kimliği, cihaz kimliği, masal
  metni, masalın kendi kimliği, okuma saati.
- Bu bilgi ebeveyn hesabına bağlanmaz; sunucuda hesap kimliği olmadan, okunamaz biçimde saklanır.
- Yalnızca ebeveyn onay metnini gördükten sonraki okumalar gönderilir. Onaydan önce cihazda biriken
  okumalar silinir, gönderilmez.
- Ayarlar > Gizlilik ve veri'den istenildiği an kapatılabilir; kapatınca gönderilmeyi bekleyenler silinir.
- Amaç: hangi masal yapılarının bitirildiğini ve tekrar okunduğunu görerek masalları iyileştirmek.

### 5. Aile özellikleri (ebeveyn açarsa)

- **Kendi sesin (ses kaydı)**: Ebeveyn, ebeveyn alanından masal sayfalarını kendi sesiyle okuyup
  kaydedebilir; okuyucu o masalı bu sesle okur. Bu özellik ebeveyn açıp kayıt yapmadıkça hiçbir ses
  kaydetmez.
  - **Ne kaydedilir**: Kaydeden yetişkinin sesi, sayfa başına bir dosya (AAC, tek kanal, sayfa başına en
    çok 3 dakika). Kayıt sırasında ortamdaki başka sesler (örneğin yanındaki çocuğun sesi) de kayda
    girebilir; uygulama bunları ayıklamaz. Kayıt yazıya dökülmez, ses tanıma ya da sesten kimlik
    çıkarma yapılmaz.
  - **Ses dosyasıyla birlikte saklananlar**: hangi masalın hangi sayfasının kaydedildiği, kaydın
    süresi ve sayfayı kaydeden yetişkinin hesap kimliği (rızasını geri çeken yetişkinin kayıtlarını
    bulmak için).
  - **Rıza**: İlk kayıttan önce ayrı bir açık rıza istenir; kaydeden her yetişkin bir kez onaylar. Rıza
    metninin sürümü ve onay tarihi ailenin hesabında saklanır; sunucuda rıza kaydı yoksa yükleme
    kurallar gereği reddedilir. iOS mikrofon izni ayrıca sorulur.
  - **Nerede**: Önce cihazda (uygulama klasöründe, iCloud/iTunes cihaz yedeğine girmez), sonra ailenin
    hesabında Firebase Storage'da. Ailenin diğer cihazları kaydı okunacağı an indirir.
  - **Kim açar**: Yalnızca ailenin hesabıyla giriş yapmış yetişkinler (kurucu ve davetle katılan üyeler).
    Kaydetme ve silme yalnızca kurucu ve ebeveyn rolündekilere açıktır. Kalıcı indirme bağlantısı
    üretilmez; her okuma güvenlik kurallarından geçer.
  - **Paylaşım**: Ebeveyn "Aileyle paylaş"ta sesli bağlantı seçerse, seçilen masalların kayıtlarının
    birer kopyası bağlantının süresi boyunca bağlantıyı bilen herkese açılır (aşağıda).
  - **Ne için kullanılmaz**: Reklam, analiz, profil çıkarma ya da yapay zekâ eğitimi. Ses başka bir
    servise gönderilmez.
  - **Silme**: Ebeveyn bir masalın kayıtlarını Ayarlar > Kendi sesin'den silebilir. Rızayı geri çekmek o
    yetişkinin bütün kayıtlarını cihazdan ve sunucudan siler. Aileden ayrılan ya da hesabını silen
    üyenin kayıtları da silinir. Kurucu hesabı silerse ailenin bütün ses kayıtları, rıza kayıtları ve
    sesli paylaşım kopyaları silinir.
- **Aile üyeleri**: Ailenin kurucusu başka yetişkinleri bir davet koduyla ekleyebilir. Her üyenin hesap
  kimliği, rolü (ebeveyn ya da sadece okuma) ve kendi yazdığı görünen adı ailenin hesabında saklanır.
  Üyeler ailenin masallarını ve okuma ilerlemesini görür; sadece okuma rolündekiler hiçbir şeyi değiştiremez.
- **Aileyle paylaş**: Ebeveyn seçtiği masallar için süreli (1, 7 ya da 30 gün), salt okuma bir bağlantı
  oluşturabilir. Bağlantıyı bilen herkes süre bitene kadar çocuğun **yalnızca adını ve masal metnini**
  (sesli paylaşımda ebeveynin ses kayıtlarını da) görür; yaş, profil, hesap ya da başka masal görünmez.
  Bağlantının kime gönderildiği yalnızca ailenin kendi listesinde durur. Süre dolunca bağlantı kapanır ve
  kopyalar silinir; ebeveyn istediği an kapatabilir.
- **Haftalık özet e-postası**: Varsayılan kapalıdır. Kurucu açarsa hesabının doğrulanmış e-postasına
  Pazar sabahları kısa bir özet gider: çocuğun adı ve o hafta okunan, yazılan masal ve kazanılan rozet
  sayısı. Masal metni gönderilmez; o hafta okuma olmadıysa e-posta gönderilmez. Her e-postada tek tıkla
  kapatma bağlantısı vardır.

### 6. Otomatik bilgiler

- Uygulama Firebase Analytics, reklam kimliği (IDFA) ya da çökme raporlama (Crashlytics) **kullanmaz**.
- Uygulama, günün masalını ve içerik paketlerini Firebase Hosting'den indirir. Bu isteklerde hesap ya da
  çocuk bilgisi yoktur; isteğin geldiği IP adresi barındırma hizmetini veren Google'a görünür.

## Bilgilerin Kullanımı

- Masalları çocuğa göre yazmak (ad, yaş bandı, sevdiği şeyler, Masal ailem)
- Kütüphaneyi, serileri ve okuma ilerlemesini saklamak; telefon değişse de kaybolmamasını sağlamak
- Sıradaki masalı seçerken çocuğun kendi okuma geçmişini kullanmak (bu kayıt cihazdan çıkmaz)
- Anonim okuma bilgisiyle masal içeriğini iyileştirmek (yalnızca açıksa)
- Ebeveynin seçtiği aile özellikleri: kendi sesiyle okuma, aile üyeleriyle ve paylaşım bağlantısıyla
  okuma, haftalık özet (yalnızca açıksa)

Bilgiler reklam, profil çıkarma ya da pazarlama için kullanılmaz ve satılmaz.

## Veri Saklama

### Cihazda
Profiller, masallar, seriler, okuma ilerlemesi ve tercihler cihazda, iOS dosya korumasıyla saklanır.
Çocuğun okuma geçmişinden öğrenilen tercihler yalnızca cihazdadır.

### Ebeveyn hesabında (Google Firebase Firestore)
Çocuk profilleri (fotoğrafsız), kitap karakteri seçimleri, Masal ailem, masallar, seriler, okuma ilerlemesi
ve ebeveyn onayı kaydı (onay metninin sürümü ve tarihi). Bu belgeler yalnızca o ebeveynin hesabıyla
okunup yazılabilir; güvenlik kuralları başka hiçbir hesabın erişimine izin vermez.

Aile özellikleri açıksa ayrıca: aile üyeleri ve rolleri, davet kodları (7 gün), ses kaydı rızaları
(sürüm ve tarih), hangi sayfaların sesle kaydedildiği (süre ve kaydeden yetişkinin hesap kimliği),
paylaşım bağlantılarının listesi ve haftalık özet ayarı (e-posta adresiyle). Ses dosyaları ve sesli
paylaşım kopyaları Firebase Storage'da. Paylaşım bağlantısı belgesi (çocuğun adı ve masal metni) süre
bitene kadar bağlantıyı bilen herkese açıktır.

Silinen bir masal ya da profil sunucuda içeriği olmayan bir iz olarak kalır (diğer cihazların da silmesi
için); izde ad ya da metin bulunmaz.

### Saklama süresi
- Ebeveyn hesabındaki bilgiler, ebeveyn hesabı silinene kadar saklanır.
- Ses kayıtları, ebeveyn onları silene, kaydeden yetişkin rızasını geri çekene ya da aileden ayrılana
  veya hesap silinene kadar saklanır.
- Paylaşım bağlantıları ve sesli paylaşım kopyaları süre dolunca (en geç 31 gün) silinir.
- Kullanılmayan davet kodları 7 günde geçersiz olur.
- Anonim okuma bilgisi kimseye bağlanmadığı için tek tek silinemez. Saklama süresi yayından önce
  belirlenecek *(karar bekliyor; Firestore TTL ile uygulanabilir)*.

## Hesabı ve Verileri Silme

Ayarlar > Gizlilik ve veri > **Hesabı sil**:
1. Ebeveynden bir kez daha giriş yapması istenir (Apple ile girişte Apple bağlantısı da iptal edilir).
2. Hesaptaki bütün belgeler (profiller, masallar, seriler, ilerleme, onay kaydı), ses kayıtları,
   paylaşım bağlantıları, aile üyelikleri, davetler ve haftalık özet ayarı sunucudan silinir. Aileye
   davetle katılan üyelerin erişimi kapanır.
3. Giriş hesabı silinir.
4. Cihazdaki bütün aile verisi silinir.

Aileye davetle katılmış bir üye hesabını silerse yalnızca kendi üyeliği ve ses kaydı rızası silinir;
ailenin masalları kurucunun hesabında kalır.

**Çıkış yap** ise yalnızca bu cihazdaki verileri kaldırır; hesaptaki bilgiler kalır ve tekrar giriş
yapınca geri gelir.

## Çocukların Gizliliği

- Uygulama Apple'ın Çocuklar kategorisi kurallarına göre tasarlanmıştır: reklam yok, üçüncü taraf analitik
  yok, uygulama dışına bağlantılar ve satın alma ebeveyn kapısının arkasında.
- Çocuk verileri ebeveynin açık rızasıyla işlenir (KVKK). Rıza, uygulama içinde onay metniyle alınır ve
  sürümü ile tarihi hesaba kaydedilir. Metin değişirse rıza yeniden istenir.
- Ebeveyn rızasını istediği zaman hesabı silerek geri alabilir.

## Üçüncü Taraf Servisleri

| Servis | Ne için | Ne gider |
|---|---|---|
| Firebase Authentication (Google) | Ebeveyn girişi | Apple/Google giriş belirteci |
| Cloud Firestore (Google) | Ebeveyn hesabındaki veriler, anonim okuma bilgisi, paylaşım bağlantıları | Yukarıda "Ebeveyn hesabında" ve "Anonim okuma bilgisi" |
| Firebase Storage (Google) | Ebeveynin ses kayıtları (açıksa) | Ses dosyaları |
| Firebase Hosting (Google) | Günün masalı, içerik paketleri, paylaşım bağlantısının web okuyucusu | Kişisel bilgi yok (IP adresi); okuyucu bağlantıdaki adı ve metni gösterir |
| Cloud Functions (Google) | Haftalık özetin hazırlanması, süresi dolan bağlantıların silinmesi | Ailenin kayıtları Google içinde işlenir |
| Resend | Haftalık özet e-postasının gönderimi (açıksa) | E-posta adresi, çocuğun adı ve haftanın sayıları |
| Apple ile Giriş Yap / Google ile giriş | Kimlik doğrulama | Apple/Google'ın kendi giriş akışı |
| Apple App Store / RevenueCat | Abonelik | Ödeme bilgilerini görmeyiz |

Görselli masal (bulut illüstrasyon) özelliği bu sürümde kapalıdır; açıldığında bu politika önceden
güncellenecektir.

## Uluslararası Veri Aktarımı

Firebase sunucuları Türkiye dışında olabilir. Ebeveyn onay metni bu aktarımı açıkça belirtir. Aktarım
TLS ile şifrelidir; Google ile standart sözleşme maddeleri uygulanır.
*(Hukuki not: Firestore bölgesine göre KVKK m.9 kapsamında standart sözleşme ve Kurul bildirimi
gerekebilir — yayından önce netleştirilecek.)*

## Kullanıcı Hakları (KVKK m.11, GDPR)

Bilgilerinize erişme, düzeltme, silinmesini isteme, işlemeye itiraz etme ve rızayı geri alma haklarınız
vardır. Profil bilgileri uygulama içinden düzenlenebilir; hesap uygulama içinden silinebilir. Diğer
talepler için aşağıdaki adrese yazabilirsiniz; talepler en geç 30 gün içinde yanıtlanır.

## Gizlilik Politikası Değişiklikleri

Önemli değişikliklerde uygulama içi onay metni de güncellenir ve ebeveynden yeniden onay istenir.
"Son Güncelleme" tarihi her zaman günceldir.

## İletişim

**E-posta**: support@magicpaperkids.com
**Web**: https://www.magicpaperkids.com/gizlilik *(henüz yayında değil, bkz. `docs/YAYIN.md`)*

**Veri Sorumlusu**: MagicPaper, İstanbul, Türkiye — [adres bilgisi eklenecek]

---

**Son Güncelleme**: 1 Aralık 2026
**Versiyon**: 2.2 (taslak)
