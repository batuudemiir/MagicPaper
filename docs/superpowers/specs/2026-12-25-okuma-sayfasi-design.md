# Okuma sayfası: patika, nefes, sakinlik

Karar: 25 Aralık 2026, Batuhan ("onaylıyorum"), on önerinin hepsi.
Araştırma: https://claude.ai/artifact/CTpzNVxbkzGsooimcCbvdH
Oynanabilir taslak: https://claude.ai/artifact/7QvjMZVh9ujh42sRBuAiTT

## Neden

Okumayı bilmeyen çocuğun yolu olan İleri düğmesi 4,5 saniyede kayboluyordu, kaydırıcıyla
gezen eski sayfasına dönemiyordu, resimsiz sayfaların altı boş kalıyordu.

## Kurallar

- Sayfa sakin kalır: hareket yalnızca çocuğun dokunuşundan sonra ve bir kez oynar.
- Ragi okuyucuda yok. Aynı arkadaş bir sayfada iki kez görünmez.
- Çocuğa süre, yüzde ya da "bir masal daha" gösterilmez.
- Uyku masalında ses ve zıplama yok. Hareketi Azalt'ta son kare, kısa solma.
- Son sayfadan masal sonuna geçiş bugünkü gibi (`takesOverPage`).

## On parça

1. **Patika.** Altta bir tepe, sayfa başına bir taş. Masalın arkadaşı bulunduğu taşta durur,
   sayfa çevrilince sıradakine zıplar. Beş arkadaştan biri olmayan masalda fener durur.
2. **Dönüş bayrağı.** Arkadaşı sürüklemek ya da taşa dokunmak sayfaya götürür; ayrılınan taşa
   bayrak dikilir, dokununca geri dönülür. Oraya varınca ya da iki sayfa okununca kalkar.
   Sürüklerken sayfa numarası, ilk sözcükler ve varsa resim görünür.
3. **Hep duran İleri.** Nefes düzeninde (3-6) kontroller çekilince İleri küçülüp solar, kaybolmaz.
   7-10'da tepe de çekilir; metin, sayfa numarası ve Kapat kalır.
4. **Kalkan resim.** Nokta resim sayfadan alt kenarından kalkar. Resimde masalın arkadaşı varsa
   arkadaş taştan resme atlar, taşta yaprağı kalır. Gece atlamaz: ikisi de solar.
5. **Resimsiz sayfa.** Metin boşluğun %40'ı kadar aşağıda (7-10'da %12). Uzak ağaçlar metnin
   altındaki boşlukla büyür, metnin üstüne çıkmaz.
6. **Cümleye basılı tut.** 0,38 sn: yalnızca o cümle okunur, altı çizilir. Cihaz anlatıcısı
   kapalıysa yok.
7. **Dinlerken çevrilen sayfa.** Okuma bitince 1,1 sn sonra (akşam 1,6). Son sayfada durur.
8. **Küçük Aa paneli.** Canlı sayfanın üstünde: boyut, beş kâğıt, kendi çevrilsin anahtarı.
   Yeni kâğıt dokunulan yerden yayılır. Satır aralığı ve kâğıt dokusu "Büyükler için > Okuma"ya
   geçti; kolay okuma, uyku saati ve sesler zaten oradaydı.
9. **Gece patikası.** Uyku masalında ya da uyku saatinde taşlar yıldız, ay sayfa sayfa yükselir,
   Gece kâğıdı Akşam renginden Gece'ye iner, arkadaşın uykusu gelir.
10. **Soru balonu.** "Konuşalım" düğmesinin yerine arkadaşın yanında "?"; kart balondan büyür.

Kalp okuyucunun çubuğundan kalktı: kapakta ve Kitaplık'ta.

## Yapı

- `ReaderPath.swift`: taş, tepe ve dokunma ölçüleri; bayrak kuralı; yürüyüş, atlayış, ay ve ağaç
  hesapları. Saf ve testli (`ReaderPathTests`).
- `ReaderHill.swift`: tepe, taşlar, bayrak, arkadaş, sürükleme.
- `ReaderChrome.swift`: Kapat, Aa, Dinle, İleri, tepe, önizleme.
- `ReaderAaPanel.swift`, `ReaderPaperSpread.swift`.
- `ReaderPageRoom`: sayfanın çizilen ölçüleri (metnin altı, resmin yeri, cümlelerin yeri).
  Sayfa yazar, tepe ve panel okur.
- `StoryReaderModel`: `flag`, `turnRequest`, `headingLeaf`, `heldSentence`.

## Yaklaşım seçimi

Tepeyi sayfanın içine çizmek yerine kontrol katmanında tuttuk: sayfa kıvrılırken tepe ve arkadaş
yerinde kalır, kıvrımı da ağırlaştırmaz. Cümlenin yerini TextKit'te ikinci bir dizgiyle ölçmek
yerine bloğun çerçevesi ve satır oranından bulduk: iki dizgi sürüm sürüm ayrışırdı, hata payı ise
cümle sınırında birkaç harf.

## Yapılmayanlar

Kalan süre ya da yüzde, resimde dokunma noktaları, masal ortasında oyun, parmağın altında kabaran
sayfa, dikey kaydırma.
