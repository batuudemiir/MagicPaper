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
| Renk yayılması | `ScallopCircle` |
| Harf harf başlık | `MPPopText` (iOS 17'de bütün olarak belirir) |
| Moda göre kâğıt | `PaperBurst(kind:)`, `PaperKind` |
| Kalem | `MPPenWriting`; kelime altı `mpPenUnderline` |
| Küçük anlar: damga, zıplama, uzama, zil, oturma, dönüş | `MPMoment`, `mpPose(on:)`, `mpStamp`, `mpSpin` |
| Sırayla geliş: satır, damga | `mpArrival(_:_:once:active:)`, süreler `MP.M.ArrivalBeat` |
| Basınca geçen karo | `MPStampButton`: eylem ve titreşim vuruş anında (0,18 sn) |
| Çok parçalı an | `MPClock(run:seconds:waits:)`: geçen süreyi verir; `mpHeld` hesaplanan duruşu uygular |
| Diğer ekranların anları (4. aşama) | `MPScenes.swift`: `PaintMotion`, `LockMotion`, `RibbonMotion`, `LandingMotion`, `mpIconMove`, `mpSearchGrow` |
| Büyük anlar (3. aşama) | `MPBigMotion.swift`: `StickMotion`, `PinMotion`, `CoverOpenMotion` |
| Masal sonu | `Screens/StoryReader/Ending`: `EndingMotion.swift` ve `PagePull.swift` (saf hesap, `EndingMotionTests`), `EndingStage` (sahne), `EndingShow` ve `EndingPlayer` (sıra, yazılar), `PulledPage` (çekilen sayfa), `EndingFlightView` (Kitaplık'a uçuş); süreler `MP.M.Ending*Beat` |
| Masal oyunları | `Screens/StoryReader/Ending/Games`: kurallar çizimsiz (`SignGame`, `DropGame`, `PaperStageGame`, `NightGame`, `StoryGameRulesTests`), sahneler `*Stage` ve `NightGameLayer`, ortak çerçeve `StoryGameView` ve `StoryGameHost`; süreler `MP.M.StoryGameBeat` |
| Tepe dünyası: tepe, arkadaş kuklası, kitap, balon | `DesignSystem/World` |
| Kaydırılan tepe sayfası (gök, sahne, kâğıt) | `HillPaperPage`; ebeveynde `ParentWorldPage` |
| Masal oluşturma ve Masal yazılıyor | `Screens/StoryCreation/World`: `CreationMotion.swift` (saf hesap, `CreationMotionTests`), `CreationWorldView`; süreler `MP.M.CreateLeapBeat`, `CreationBeat`, `WritingBeat`, `StoryReadyBeat` |
| Uçan yüz | `ProfileFlight` |
| Giyinen kahraman | `HeroDressingView`, `HeroDressMotion` |

## Kurallar

- Günlük kutlama en çok 2,5 sn, nadir büyük an en çok 3,5 sn. Dokununca sona atlar. İstisna masal sonu (karar: 23 Aralık 2026, Batuhan, oynatılabilir örnek üzerinden): kitabın kapanışı 4,4 sn, ellinci masal, seri ve yıldız katı 4,3-4,7 sn; vuruş en geç 2,95. saniyede, dokununca hepsi sona atlar. İstisna Masal hazır (4,3 sn): masalın ilk sayfasına geçişin kendisidir, dokunulacak bir şeyi yoktur.
- Masal sonunda en çok bir tam ekran an: biten seri, sonra ellinci masal, sonra yıldız katı ya da rozet. Kalanlar kazanılanlar sırasında durur.
- Aynı anda tek kahraman hareket. Aynı an iki kez kutlanmaz: büyük anı oynayan ödül kazanılanlarda bir daha çıkmaz. Masal sonunda kitabın kapanışı ve büyük anın vuruşu iki ayrı olaydır, her biri kendi sesini bir kez verir.
- Sevinç yalnızca biten bir şeye verilir. Kaybetme korkusu, geri sayım, rastgele ödül yok.
- Hareketi Azalt: son kare kısa bir solmayla gelir. Hiçbir bilgi yalnızca harekette değildir.
- Süreler `MP.M`'de, hesap saf fonksiyonda (`MotionSetTests`), çizim ekranda.
- Metin satırı, liste kaydırması ve sürüklenen şey jöle eğrisi taşımaz.

## Masal sonu kuralları

Karar: 23 Aralık 2026, Batuhan (oynatılabilir örnek: https://claude.ai/artifact/Qqx893fz9JefbG3qUuHzFF).

- Kahraman masalın kaydından gelir (`Story.origin.companionID`): beşliden biriyse o, değilse Ragi. Son sayfanın resminden ya da etiketinden seçilmez.
- Hareket sayfada kimin olduğuna bağlı değildir: sayfada yalnızca yazı, bir nesne ya da bir arkadaş olabilir. Kahraman sayfadan kopmaz, kitabın içinden çıkar.
- Sayfa hiçbir karede küçülen bir dikdörtgen gibi görünmez.
- iOS 17'de kelimeler ayrı ayrı uçmaz, metin solar.
- Oyun (25 Aralık 2026, Batuhan): bekleyen çocukta 8. saniyede sıradaki parça sallanır, 16.'da arkadaş söyler, 24.'de iş kendiliğinden olur (Damla ve Kâğıt sahnede olmaz; gecede yalnızca yorgan, fener hep çocuğun). Gece yorganın köşesi hafif kalkık durur ve çocuk çeker; oyun kapalıysa yorgan eskisi gibi kendiliğinden örtülür.

## Ekran haritası

Dört aşama da yazıldı (3. aşama nadir büyük anlar, 4. aşama diğer ekranlar).

| Ekran | Hareket | Aşama |
|---|---|---|
| Bütün birincil düğmeler ve kartlar | Basınca kâğıt gibi ezilir, bırakınca bir kez salınır | 1 |
| Ragi'nin göründüğü ekranlar | Kulak, kuyruk ve kollar gövdeye geç uyar | 1 |
| Ana sayfa, çayır | Tepe dünyası: kitap düşer, ezilir, oturur; Ragi ve günün konuğu dokununca tepki verir; bulut, güneş, yıldız ağır ağır kayar. Gece uyurlar, kaydırıp geçince ya da Hareketi Azalt açıkken her şey durur | 4 |
| Ana sayfa, çayırdaki kitap | Kapak büyür ve açılır; akşam daha yavaş, sıcak ışıkla ve sessiz | 3 |
| Ana sayfa, masal türü karoları | Dokununca resmin içi yakınlaşır, ışığı yanar; sayfa karodan büyür | 4 |
| Kim okuyor? | Seçilen yüz zıplar, ana sayfadaki yerine uçar | 4 |
| Menü | Satırlar sırayla gelir, her simge kendi hareketiyle bir kez kıpırdar (gece durur) | 4 |
| Ana sayfa, Yenilikler | İlk kez görülen satırlar sırayla gelir, zil bir kez sallanır (gece susar) | 2 |
| Alt çubuk | Dokununca seçim yastığı uzayarak kayar, seçilen simge zıplar; sürüklerken yalnızca kayar | 2 |
| Kitaplık | Ragi tepede kitabının başında; dokununca tepki verir. Yanındaki kitap dokununca açılır; okuyucudan dönünce ayracı iner | Tepe dünyası |
| Kitaplık, ilk kitap | Boş kitaplığa konan ilk kitap döner, basılır; Ragi sıçrar (çocuk başına bir kez) | 4 |
| Kitaplık, süzgeç ve arama | Seçim yastığı çipten çipe kayar, kitaplar yer değiştirir; büyüteç arama kutusuna uzar | 4 |
| Kitaplık, yarım kalanlar | Okuyucudan dönünce ayraç kapağa iner, ilerleme çizgisi uzar | 4 |
| Kitaplık, masal aksiyonları | Favori: kumaş ayraç kitabın üstünden iner | 2 |
| Masallar | Öne çıkan üç kitap tepede; parmakla ya da dokununca yanındaki öne gelir, durunca sıkışıp oturur. Kendi kendine dönmez | Tepe dünyası |
| Masallar, raf kartları | Karta dokununca rafın işareti kendi hareketini yapar (kapı aydınlanır, yelken döner, saat çalar), raf ardından açılır | Tepe dünyası |
| Raf | "Bana bir masal seç": işaret yana çekilir, içinden bir kitap çıkıp yanına konar. Çipte seçim yastığı kayar | Tepe dünyası |
| Raftan masala, seriye | Dokunulan kitap yerinden kalkar, yay çizip açılan sayfanın tepesine konar; gece daha ağır ve sessiz | Tepe dünyası |
| Masal sayfası | Listeye eklenince kitaba yeşil onay konar, kitap zıplar. Okuyucu bu kitaptan büyür | Tepe dünyası |
| Masal serisi | Bölümler tepede dizilir; dokunulan ya da kaydırılan ortaya gelip büyür | Tepe dünyası |
| Arama | Ragi yana çekilir, bulunan ilk iki kitap yanına gelir; masal yoksa Ragi şaşırır ve söyler | Tepe dünyası |
| Profil | Çocuk değişince şövaledeki tuval döner, resme dokununca zıplar; bugün kazanılan taze rozet yerine bir kez mühürlenir | Tepe dünyası |
| Rozetlerim | Beş tepede on beş yer, kaydırınca gündüzden geceye; yere basınca tepe parmakla döner, yer rozetle büyüyüp küçülür. Rozet avuçta döner, arkası çevrilir; kilitlide sarı yıldız dikişin çevresinde döner. Yıldız katları takımyıldız | Tepe dünyası |
| Yıldız katları | Yıldızlar tek tek yanar, bir çizgiyle bağlanır, birleşip tek büyük yıldız olur | 3 |
| Çıkartma albümü | Yeni çıkartma tepedeki albüme uçar, sayfa yaylanır; çıkartmaya dokununca zıplar, adını söyler. Masal sonunda kâğıdından soyulur | Tepe dünyası |
| Masal haritası | Yeni yerin tabelasına iğne saplanır; Tarçın yoldadır, dokunulan tabela yerini söyler | Tepe dünyası |
| Kitaplık renklerim | Çocuğun son üç kitabı tepede, Ragi sorar. Seçilen kovanın rengi göğe yayılır; alınca yıldız kovaya düşer, kova kitapların üstünden boya dökerek geçer, Ragi sıçrar | Tepe dünyası |
| Profil resmi seçimi | Yeni yüz çerçeveye zıplar, adı harf harf gelir | 4 |
| Çocuk profili oluşturma | Boya madalyonun dibinden yayılır, baş harf düşer (ebeveyn düzenlemesi sakin) | 4 |
| Neleri sever | Seçilen karo basılır, çerçevesini kalem çizer (ebeveyn düzenlemesi sakin) | 4 |
| Seri | Yeni bölümün kilidi düşer, yerine düğme gelir (bölüm başına bir kez) | 4 |
| Dolap (kahraman) | Giyilen parça yukarıdan iner, kahraman sevinir | 2 |
| Okuma yolculuğum | Haftanın yedi evi; masal okununca bugünün penceresi yanar. Eve dokununca o akşamın masalını söyler | Tepe dünyası |
| Yeni kelimelerim | Ağaca dokununca yapraklar sallanır; yaprağa ya da hoparlöre dokununca kelime okunur, altı kalemle çizilir | Tepe dünyası |
| Masal ailem | Yeni gelen tepeye atlayarak katılır; dokunulan kukla kendi hareketini yapar | Tepe dünyası |
| Alt çubuk, Masal yaz | Daire ezilir, sıçrar, düştüğü yerden mor bütün ekrana yayılır | Tepe dünyası |
| Kim gelsin? (beş arkadaşla yazılabilen okul öncesi) | Tepe tekerlek gibi döner, arkadaşlar sırayla öne gelip kendi hareketini yapar; "gelsin" deyince ötekiler tepenin ardına iner | Tepe dünyası |
| Ne yapalım? | Seçilen resim kitabın kapağına uçar, gök değişir: gece ay doğar, öğrenmede filiz uzar, macerada çadır kurulur | Tepe dünyası |
| Konu | Simge kitaba çıkartma gibi yapışır | Tepe dünyası |
| Masal yaz, diğer yaşların ve ebeveynin seçim adımları | Seçilen karo mühür gibi basılır | 2 |
| Masal yazılıyor | Arkadaş kitaba atlar, tepeden kopan harfler sayfalara toplanır (gece yıldızlar, yavaş) | Tepe dünyası |
| Masal hazır | Kitap üç kez titrer, sıçrar, tepeye çarpar, açılır; arkadaş içinden fırlar, sayfa büyüyüp ilk sayfa olur (gece yavaş ve sessiz) | Tepe dünyası |
| Okuyucu, sayfa çevirme | Kenara dokununca da sayfa kıvrılır; ucu geç kalır, gölgesi sayfayla genişler | 3 |
| Okuyucu, ithaf | Satırları markanın kalemi yazar (okuma başına bir kez) | 4 |
| Okuyucu, patika | Sayfa çevrilince masalın arkadaşı taştan taşa seker; sürüklenince parmağı izler; ayrıldığı taşa bayrak dikilir (25 Aralık 2026) | 4 |
| Okuyucu, resim | Sayfa inince alt kenarından kalkar; arkadaş resimdeyse taştan içine atlar. Uyku masalında ikisi de solar | 4 |
| Okuyucu, uzak ağaçlar | Resimsiz sayfada metnin altındaki boşlukla büyür | 4 |
| Okuyucu, yeni kâğıt | Aa panelinde dokunulan yerden sayfaya yayılır | 3 |
| Okuyucu, Konuşalım | Arkadaşın yanında "?" balonu belirir, kart balondan büyür | 4 |
| Akşam sırası | Adımlar doldukça pencerede gökyüzü koyulaşır, sonunda ay doğar; ses ve zıplama yok | 4 |
| Kısa bildirim | Kâğıt şerit alttan çıkar, simgesi bir kez zıplar | 4 |
| Okuyucu, yeni kelime | Sayfadaki kelimenin noktalı çizgisi dolar, kart açılır, kalem karttaki kelimenin altını çizer | 2 |
| Masal sonu, gündüz | Son sayfa kumaş gibi kitaba çekilir, kelimeler tek tek, çizim kâğıttan kopup taklayla dalar; kitap kapanır, kahraman üstüne fırlar | Tepe dünyası |
| Kazanılanlar | Tepe döner; çıkartma, yıldız ve kelimeler kitaptan çıkıp karolarına konar, kahraman soruyu balonla sorar | Tepe dünyası |
| Rozet anı | Sarı yıldız rozetin kenarını diker, kumaş ve resim çıkar, gök yerin rengine döner; "Kuleye koy"da rozet yerine uçar, yer büyür | Tepe dünyası |
| Seri bitişi | Beş bölüm sırayla tepeye konar, tek ciltte birleşir (gündüz, ilk bitişte) | Tepe dünyası |
| Ellinci masal | Tepe altında döner, kahraman kitapların üstünden atlar, sayı 50'ye yuvarlanır (gündüz, bir kez) | Tepe dünyası |
| Yeni yıldız katı | Yıldızlar yanar, çizgiyle bağlanır, birleşen yıldızı kahraman yakalar | Tepe dünyası |
| Ana sayfaya dön | Kahraman kitaba atlar, kitap Kitaplık simgesine uçar, dünya peşinden kapanır | Tepe dünyası |
| Masal oyunu, gündüz | Tepe döner, oyun gelir. Yol işareti: tahtalar yuvasına oturur, ok döner, tepe dönüp arkadaş okun yanına koşar. Damla: yaprağın ucunda büyür, toprakta filiz açar. Kâğıt sahne: parçalar zıplar, tepsi iner, perde kapanır | Tepe dünyası |
| Masal sonu, gece | Sayfa ağır ağır kitaba süzülür, kahraman içinde uyur, sayfa yorgan olur (ses ve titreşim yok) | Tepe dünyası |
| Okuma vakti doldu | Sayfa kitaba çekilir, araya kumaş ayraç iner, kitap sakince kapanır | Tepe dünyası |
| Profil, Büyükler için kapısı | Tepedeki küçük kapı; dokununca sallanır, büyüyüp tam ekran kapı olur. Oda kapanınca yerine küçülür | Tepe dünyası |
| Büyükler için kapısı | Kilit gevşeyip düşer, kapı döner, ışığa girilir; yanlış şifrede kapı sallanır, fenerler söner. "Çocuk modu"nda kapı kapanıp karta küçülür | Tepe dünyası |
| Büyükler için | Haftanın sokağı: okunan gün ev olup yükselir, pencereleri tek tek yanar; okunmayan gün ağaç. Dokununca o günün süresi | Tepe dünyası |
| Okuma ve uyku | Ay sürüklenir, gök kararır, evin ışıkları söner; süre bir mumdur, uzar kısalır | Tepe dünyası |
| Ayarlar | Her çocuk tepede bir ev, sırayla yükselir | Tepe dünyası |
| Alt ayarlar | Tepe döner, ortadaki şekil işini bir kez yapar (dokununca yine); bölümler sırayla gelir, satır simgeleri bir kez kıpırdar | Tepe dünyası |
| Profilini düzenle (çocuk) | Arkadaş seçince tepe döner, gök onun rengini alır, arkadaş kendi hareketini yapar; resim seçince şövaledeki tuval çevrilir. Kaydedince resim Profil'deki yerine uçar | Tepe dünyası |
| Profili düzenle (ebeveyn) | Boya evin çatısından aşağı akar, yaş büyüdükçe eve pencere eklenir, ad tabelaya harf harf yazılır. Kaydedince ev zıplar | Tepe dünyası |
| Boş durumlar (`MPStateView`) ve konuşan Ragi (`MascotSays`) | Ragi dokununca tepki verir | 1 |
| İlk açılış ve açılış perdesi | Kendi dili var; Ragi'nin yeni eklemlerini kendiliğinden alır | 1 |

### Bilerek sakin kalanlar

| Ekran | Neden |
|---|---|
| Okunan sayfa | Masalın kendisi kahraman; hareket yalnızca çocuk dokununca, bir kez. Dinlerken kendi çevrilen sayfa da aynı hareketi oynar |
| Uyku modu | Uykuya geçiş; yalnızca yavaş nefes ve solma |
| Paywall, abonelik bitti | Satın alma kararı hareketle itilmez |
| Giriş, onay, silme | Güven anı |
| Hata | Yalnızca Ragi ve söz; sarsma, kırmızı parlama yok |
