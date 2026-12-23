# Hareket seti

Karar: 23 Aralık 2026, Batuhan ("hepsini çok beğendim, bu animasyon şeklini uygulamanın diğer ekranlarına da yaymalıyız"). Oynatılabilir örnekler: https://claude.ai/artifact/8s8KnkdbHKRVKmUojBaVFh. Uygulamada: Debug kataloğu, "Hareket" (`docs/DESIGN_SYSTEM_CATALOG.md`).

İkinci karar, aynı gün: Batuhan 44 hareketi galeride tek tek gördü, 40'ına "olsun" dedi. Olmayacaklar: Kitaplar rafa dizilir (koddan çıkarıldı), Kalem yazar, İyi geceler, Sayfalar parmağın altında kabarır. Bunlar yeniden önerilmez.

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
| Sırayla geliş: satır, damga | `mpArrival(_:_:once:active:)`, süreler `MP.M.ArrivalBeat` |
| Basınca geçen karo | `MPStampButton`: eylem ve titreşim vuruş anında (0,18 sn) |
| Çok parçalı an | `MPClock(run:seconds:waits:)`: geçen süreyi verir; `mpHeld` hesaplanan duruşu uygular |
| Diğer ekranların anları (4. aşama) | `MPScenes.swift`: `PaintMotion`, `LockMotion`, `RibbonMotion`, `LandingMotion`, `mpIconMove`, `mpSearchGrow` |
| Büyük anlar (3. aşama) | `MPBigMotion.swift`: `BigMotion`, `StickMotion`, `PinMotion`, `CoverOpenMotion`; sahne `MPMomentStage` |
| Tepe dünyası: tepe, arkadaş kuklası, kitap, balon | `DesignSystem/World` |
| Masal oluşturma ve Masal yazılıyor | `Screens/StoryCreation/World`: `CreationMotion.swift` (saf hesap, `CreationMotionTests`), `CreationWorldView`; süreler `MP.M.CreateLeapBeat`, `CreationBeat`, `WritingBeat`, `StoryReadyBeat` |
| Uçan yüz | `ProfileFlight` |
| Giyinen kahraman | `HeroDressingView`, `HeroDressMotion` |

## Kurallar

- Günlük kutlama en çok 2,5 sn, nadir büyük an (ellinci masal, seri bitişi, yeni yıldız katı) en çok 3,5 sn. Dokununca sona atlar. İstisna Masal hazır (4,3 sn): masalın ilk sayfasına geçişin kendisidir, dokunulacak bir şeyi yoktur.
- Masal sonunda en çok bir tam ekran an: biten seri, sonra ellinci masal, sonra yıldız katı ya da rozet. Kalanlar kazanılanlar sırasında durur.
- Aynı anda tek kahraman hareket. Aynı an iki kez kutlanmaz: rozet anı oynadıysa masal sonu sesi ve titreşimi tekrar vermez.
- Sevinç yalnızca biten bir şeye verilir. Kaybetme korkusu, geri sayım, rastgele ödül yok.
- Hareketi Azalt: son kare kısa bir solmayla gelir. Hiçbir bilgi yalnızca harekette değildir.
- Süreler `MP.M`'de, hesap saf fonksiyonda (`MotionSetTests`), çizim ekranda.
- Metin satırı, liste kaydırması ve sürüklenen şey jöle eğrisi taşımaz.

## Ekran haritası

Dört aşama da yazıldı (3. aşama nadir büyük anlar, 4. aşama diğer ekranlar).

| Ekran | Hareket | Aşama |
|---|---|---|
| Bütün birincil düğmeler ve kartlar | Basınca kâğıt gibi ezilir, bırakınca bir kez salınır | 1 |
| Ragi'nin göründüğü ekranlar | Kulak, kuyruk ve kollar gövdeye geç uyar | 1 |
| Ana sayfa | Ragi jöle eğrisiyle gelir, dokununca tepki verir; gece uyanmaz | 1 |
| Ana sayfa, akşam kartı | Karttaki kapak büyür ve açılır; akşam daha yavaş, sıcak ışıkla ve sessiz | 3 |
| Ana sayfa, masal türü karoları | Dokununca resmin içi yakınlaşır, ışığı yanar; sayfa karodan büyür | 4 |
| Kim okuyor? | Seçilen yüz zıplar, ana sayfadaki yerine uçar | 4 |
| Menü | Satırlar sırayla gelir, her simge kendi hareketiyle bir kez kıpırdar (gece durur) | 4 |
| Ana sayfa, Yenilikler | İlk kez görülen satırlar sırayla gelir, zil bir kez sallanır (gece susar) | 2 |
| Alt çubuk | Dokununca seçim yastığı uzayarak kayar, seçilen simge zıplar; sürüklerken yalnızca kayar | 2 |
| Kitaplık | Ragi dokununca tepki verir | 1 |
| Kitaplık, ilk kitap | Boş kitaplığa konan ilk kitap döner, basılır; Ragi sıçrar (çocuk başına bir kez) | 4 |
| Kitaplık, süzgeç ve arama | Seçim yastığı çipten çipe kayar, kitaplar yer değiştirir; büyüteç arama kutusuna uzar (raf sayfasında da) | 4 |
| Kitaplık, yarım kalanlar | Okuyucudan dönünce ayraç kapağa iner, ilerleme çizgisi uzar | 4 |
| Kitaplık, masal aksiyonları | Favori: kumaş ayraç kitabın üstünden iner | 2 |
| Masallar | Öne çıkan kitap kartı parmak bırakılıp durunca sıkışıp oturur (iOS 18+) | 2 |
| Kategoriler, raf, arama | Karolar açılış başına bir kez sırayla gelir; boş sonuçta Ragi dokununca tepki verir | 2 (Ragi 1) |
| Klasik detay | Kapak büyür, sırtından açılır, altından sayfa çıkar | 3 |
| Profil | Ragi tepki verir; bugün kazanılan taze rozet yerine bir kez mühürlenir | 1, 2 |
| Rozetlerim | Kazanılmış rozetin ayrıntısında arma açılınca ve her dokunuşta bir tur döner; kilitli rozet kıpırdamaz | 2 |
| Yıldız katları | Yıldızlar tek tek yanar, bir çizgiyle bağlanır, birleşip tek büyük yıldız olur | 3 |
| Çıkartma albümü | Yeni çıkartma sayfaya yapışır, kenarı geç oturur, komşuları kıpırdar; masal sonunda kâğıdından soyulur | 3 |
| Masal haritası | Yeni yere yol noktaları çizilir, iğne saplanır, yer renklenir | 3 |
| Kitaplık renklerim | Alınan yıldız kitaba uçar, kitaplar soldan sağa boyanır | 4 |
| Profil resmi seçimi | Yeni yüz çerçeveye zıplar, adı harf harf gelir | 4 |
| Çocuk profili oluşturma | Boya madalyonun dibinden yayılır, baş harf düşer (ebeveyn düzenlemesi sakin) | 4 |
| Neleri sever | Seçilen karo basılır, çerçevesini kalem çizer (ebeveyn düzenlemesi sakin) | 4 |
| Seri | Yeni bölümün kilidi düşer, yerine düğme gelir (bölüm başına bir kez) | 4 |
| Dolap (kahraman) | Giyilen parça yukarıdan iner, kahraman sevinir | 2 |
| Okuma yolculuğum | Ragi tepki verir; okunan günlerin damgası sırayla basılır | 1, 2 |
| Yeni kelimelerim | Karta ya da hoparlöre dokununca kelime okunur, altı kalemle çizilir | 2 |
| Masal ailem | Eklenen kişinin kartı yerine yapışır | 2 |
| Alt çubuk, Masal yaz | Daire ezilir, sıçrar, düştüğü yerden mor bütün ekrana yayılır | Tepe dünyası |
| Kim gelsin? (beş arkadaşla yazılabilen okul öncesi) | Tepe tekerlek gibi döner, arkadaşlar sırayla öne gelip kendi hareketini yapar; "gelsin" deyince ötekiler tepenin ardına iner | Tepe dünyası |
| Ne yapalım? | Seçilen resim kitabın kapağına uçar, gök değişir: gece ay doğar, öğrenmede filiz uzar, macerada çadır kurulur | Tepe dünyası |
| Konu | Simge kitaba çıkartma gibi yapışır | Tepe dünyası |
| Masal yaz, diğer yaşların ve ebeveynin seçim adımları | Seçilen karo mühür gibi basılır | 2 |
| Masal yazılıyor | Arkadaş kitaba atlar, tepeden kopan harfler sayfalara toplanır (gece yıldızlar, yavaş) | Tepe dünyası |
| Masal hazır | Kitap üç kez titrer, sıçrar, tepeye çarpar, açılır; arkadaş içinden fırlar, sayfa büyüyüp ilk sayfa olur (gece yavaş ve sessiz) | Tepe dünyası |
| Okuyucu, sayfa çevirme | Kenara dokununca da sayfa kıvrılır; ucu geç kalır, gölgesi sayfayla genişler | 3 |
| Okuyucu, ithaf | Satırları markanın kalemi yazar (okuma başına bir kez) | 4 |
| Okuyucu, Konuşalım | Kart düğmenin köşesinden balon gibi büyür | 4 |
| Akşam sırası | Adımlar doldukça pencerede gökyüzü koyulaşır, sonunda ay doğar; ses ve zıplama yok | 4 |
| Kısa bildirim | Kâğıt şerit alttan çıkar, simgesi bir kez zıplar | 4 |
| Okuyucu, yeni kelime | Sayfadaki kelimenin noktalı çizgisi dolar, kart açılır, kalem karttaki kelimenin altını çizer | 2 |
| Masal sonu, gündüz | Moda göre kâğıt, dokunulan Ragi, kazanılanlar jöleyle oturur | 1 |
| Rozet anı | Mühür | 1 |
| Seri bitişi | Beş kitap halkada döner, tek ciltte birleşir (gündüz, ilk bitişte) | 3 |
| Ellinci masal | 49 sayısı 50'ye yuvarlanır, son beş kitap geçit yapar (gündüz, bir kez) | 3 |
| Profil, Büyükler için kartı | Tepedeki küçük kapı; dokununca büyüyüp tam ekran kapı olur | Tepe dünyası |
| Büyükler için kapısı | Kilit gevşeyip düşer, kapı döner, ışığa girilir; yanlış şifrede kapı sallanır, fenerler söner. "Çocuk modu"nda kapı kapanıp karta küçülür | Tepe dünyası |
| Büyükler için | Haftanın sokağı: okunan gün ev olup yükselir, pencereleri tek tek yanar; okunmayan gün ağaç. Dokununca o günün süresi | Tepe dünyası |
| Okuma ve uyku | Ay sürüklenir, gök kararır, evin ışıkları söner; süre bir mumdur, uzar kısalır | Tepe dünyası |
| Ayarlar | Her çocuk tepede bir ev, sırayla yükselir | Tepe dünyası |
| Alt ayarlar | Tepe döner, ortadaki şekil işini bir kez yapar (dokununca yine); bölümler sırayla gelir, satır simgeleri bir kez kıpırdar | Tepe dünyası |
| Boş durumlar (`MPStateView`) ve konuşan Ragi (`MascotSays`) | Ragi dokununca tepki verir | 1 |
| İlk açılış ve açılış perdesi | Kendi dili var; Ragi'nin yeni eklemlerini kendiliğinden alır | 1 |

### Bilerek sakin kalanlar

| Ekran | Neden |
|---|---|
| Okunan sayfa | Masalın kendisi kahraman; hareket yalnızca çocuk dokununca |
| Gece masal sonu, Uyku modu, okuma vakti doldu | Uykuya geçiş; yalnızca yavaş nefes ve solma |
| Paywall, abonelik bitti | Satın alma kararı hareketle itilmez |
| Giriş, onay, silme | Güven anı |
| Hata | Yalnızca Ragi ve söz; sarsma, kırmızı parlama yok |
