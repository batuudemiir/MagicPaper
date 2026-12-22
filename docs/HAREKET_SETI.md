# Hareket seti

Karar: 23 Aralık 2026, Batuhan ("hepsini çok beğendim, bu animasyon şeklini uygulamanın diğer ekranlarına da yaymalıyız"). Oynatılabilir örnekler: https://claude.ai/artifact/8s8KnkdbHKRVKmUojBaVFh. Uygulamada: Debug kataloğu, "Hareket" (`docs/DESIGN_SYSTEM_CATALOG.md`).

## Dil

Her büyük an aynı cümleyi kurar:

1. **Hazırlık.** Çömelir ya da geri çekilir (0,14 sn). Gücün nereden geldiği görünür.
2. **Vuruş.** Hızlanarak gelir. Ses ve tek titreşim tam burada.
3. **Donma.** Her şey 0,07 sn durur, sahne biraz sarsılır. Ağırlık buradan gelir.
4. **Takip.** Gövde durur; kulak, kuyruk, harf ve kâğıt geç kalıp sönerek oturur.

Küçük an yalnızca 1 ve 4'ü kullanır.

## Parçalar

| Parça | Kod |
|---|---|
| Jöle eğrisi | `MP.M.jelly`; zamandan okunan hâli `MPCurve.jelly` |
| Ragi'nin eklemleri ve tepkileri | `RagiMotion`, `RagiFollow`, `MascotTouch` (`docs/RAGI.md`) |
| Mühür | `SealMotion`, süreler `MP.M.SealBeat` |
| Renk yayılması | `ScallopCircle` |
| Harf harf başlık | `MPPopText` (iOS 17'de bütün olarak belirir) |
| Moda göre kâğıt | `PaperBurst(kind:)`, `PaperKind` |
| Kalem | `MPPenWriting`; kelime altı `mpPenUnderline` |
| Küçük anlar: damga, zıplama, uzama, zil, oturma, dönüş | `MPMoment`, `mpPose(on:)`, `mpStamp`, `mpSpin` |
| Sırayla geliş: satır, kitap, damga | `mpArrival(_:_:once:active:)`, süreler `MP.M.ArrivalBeat` |
| Basınca geçen karo | `MPStampButton`: eylem ve titreşim vuruş anında (0,18 sn) |
| Giyinen kahraman | `HeroDressingView`, `HeroDressMotion` |

## Kurallar

- Günlük kutlama en çok 2,5 sn, nadir büyük an (ellinci masal, seri bitişi, yeni yıldız katı) en çok 3,5 sn. Dokununca sona atlar.
- Aynı anda tek kahraman hareket. Aynı an iki kez kutlanmaz: rozet anı oynadıysa masal sonu sesi ve titreşimi tekrar vermez.
- Sevinç yalnızca biten bir şeye verilir. Kaybetme korkusu, geri sayım, rastgele ödül yok.
- Hareketi Azalt: son kare kısa bir solmayla gelir. Hiçbir bilgi yalnızca harekette değildir.
- Süreler `MP.M`'de, hesap saf fonksiyonda (`MotionSetTests`), çizim ekranda.
- Metin satırı, liste kaydırması ve sürüklenen şey jöle eğrisi taşımaz.

## Ekran haritası

Aşama 1 ve 2 yazıldı. 3 sıradaki gönderim.

| Ekran | Hareket | Aşama |
|---|---|---|
| Bütün birincil düğmeler ve kartlar | Basınca kâğıt gibi ezilir, bırakınca bir kez salınır | 1 |
| Ragi'nin göründüğü ekranlar | Kulak, kuyruk ve kollar gövdeye geç uyar | 1 |
| Ana sayfa | Ragi jöle eğrisiyle gelir, dokununca tepki verir; gece uyanmaz | 1 |
| Ana sayfa, akşam kartı | Dokununca kitabın kapağı aralanır, oradan okuyucuya geçer | 3 |
| Ana sayfa, Yenilikler | İlk kez görülen satırlar sırayla gelir, zil bir kez sallanır (gece susar) | 2 |
| Alt çubuk | Dokununca seçim yastığı uzayarak kayar, seçilen simge zıplar; sürüklerken yalnızca kayar | 2 |
| Kitaplık | Kitaplar rafa sırayla dizilir (açılışta bir kez); Ragi dokununca tepki verir | 2 (Ragi 1) |
| Kitaplık, masal aksiyonları | Favori: kumaş ayraç kitabın üstünden iner | 2 |
| Masallar | Öne çıkan kitap kartı parmak bırakılıp durunca sıkışıp oturur (iOS 18+) | 2 |
| Kategoriler, raf, arama | Karolar açılış başına bir kez sırayla gelir; boş sonuçta Ragi dokununca tepki verir | 2 (Ragi 1) |
| Klasik detay, masal detayı | Kapak kitap gibi açılıp okuyucuya geçer | 3 |
| Profil | Ragi tepki verir; bugün kazanılan taze rozet yerine bir kez mühürlenir | 1, 2 |
| Rozetlerim | Kazanılmış rozetin ayrıntısında arma açılınca ve her dokunuşta bir tur döner; kilitli rozet kıpırdamaz | 2 |
| Yıldız katları | Yeni kata çıkınca basamak yükselir, yıldız tepeye konar | 3 |
| Çıkartma albümü | Yeni çıkartma sayfaya yapışır, kenarı geç oturur | 3 |
| Masal haritası | Yeni yerin iğnesi düşüp saplanır, yol noktaları kalemle çizilir | 3 |
| Dolap (kahraman) | Giyilen parça yukarıdan iner, kahraman sevinir | 2 |
| Okuma yolculuğum | Ragi tepki verir; okunan günlerin damgası sırayla basılır | 1, 2 |
| Yeni kelimelerim | Karta ya da hoparlöre dokununca kelime okunur, altı kalemle çizilir | 2 |
| Masal ailem | Eklenen kişinin kartı yerine yapışır | 2 |
| Masal yaz, seçim adımları | Seçilen karo mühür gibi basılır; arkadaş seçiminde diğerleri geri çekilir | 2 |
| Masal yazılıyor | Hazır olunca kapak kapanır, mühür vurur, kitap okura döner | 3 |
| Okuyucu, sayfa çevirme | Sayfanın ucu geç kalır, gölgesi parmağı izler | 3 |
| Okuyucu, yeni kelime | Sayfadaki kelimenin noktalı çizgisi dolar, kart açılır, kalem karttaki kelimenin altını çizer | 2 |
| Masal sonu, gündüz | Moda göre kâğıt, dokunulan Ragi, kazanılanlar jöleyle oturur | 1 |
| Rozet anı | Mühür | 1 |
| Seri bitişi | Beş kitap tek ciltte toplanır | 3 |
| Ellinci masal | Bütün kitaplar geçit yapar | 3 |
| Boş durumlar (`MPStateView`) ve konuşan Ragi (`MascotSays`) | Ragi dokununca tepki verir | 1 |
| İlk açılış ve açılış perdesi | Kendi dili var; Ragi'nin yeni eklemlerini kendiliğinden alır | 1 |

### Bilerek sakin kalanlar

| Ekran | Neden |
|---|---|
| Okunan sayfa | Masalın kendisi kahraman; hareket yalnızca çocuk dokununca |
| Gece masal sonu, Uyku modu, okuma vakti doldu | Uykuya geçiş; yalnızca yavaş nefes ve solma |
| Büyükler için ve bütün ebeveyn sayfaları | İş yapılan yer; yalnızca düğme hissi |
| Paywall, abonelik bitti | Satın alma kararı hareketle itilmez |
| Ebeveyn kapısı, giriş, onay, silme | Güven anı |
| Hata | Yalnızca Ragi ve söz; sarsma, kırmızı parlama yok |
