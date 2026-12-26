# Bağımsız klasiklerin metin kaynakları

Bu kayıt 5 Aralık 2026 tarihli 30 başlık seçkisini kapsar. Kaynak, Türkçe uyarlamanın dayanabileceği tarihî metni gösterir. Yazım kaydı, uygulamadaki sürümün geçmişini gösterir.

## Yeni Türkçe uyarlamalar

MagicPaper için 5 Aralık 2026'da yeniden yazıldı. Her masalın JSON künyesi dayanak derlemeyi belirtir.

| Masallar | Dayanak |
|---|---|
| Çizmeli Kedi | [Perrault, Gutenberg 29021](https://www.gutenberg.org/ebooks/29021) |
| Üç Küçük Domuz, Jack ve Sihirli Fasulye | [Joseph Jacobs, Gutenberg 7439](https://www.gutenberg.org/ebooks/7439) |
| Altın Saçlı Kız ve Üç Ayı | [Flora Annie Steel, 1918, Gutenberg 17034](https://www.gutenberg.org/ebooks/17034) |
| Parmak Kız, Bezelye Tanesi ve Prenses, Bülbül | [Andersen, Gutenberg 27200](https://www.gutenberg.org/ebooks/27200) |
| Aslan ile Fare, Şehir Faresi ile Tarla Faresi, Tilki ile Karga | [Ezop, Joseph Jacobs derlemesi, Gutenberg 28](https://www.gutenberg.org/ebooks/28) |

## Mevcut Türkçe uyarlamalar

| Masallar | Tarihî dayanak | Depodaki yazım kaydı |
|---|---|---|
| Rapunzel, Kırmızı Başlıklı Kız, Pamuk Prenses, Külkedisi, Hansel ile Gretel, Kurbağa Prens, Uyuyan Güzel, Altı Kuğu, Pamuk ile Gül, Rumpelstiltskin, Kaz Çobanı Kız | [Grimm 2591](https://www.gutenberg.org/ebooks/2591), [Grimm 11027](https://www.gutenberg.org/ebooks/11027) | İlk Türkçe metinler ve yazım brief'i aynı değişiklikte, `db050ce6`. Beş ikinci anlatım da bu değişiklikte. Masal başına fiilen kullanılan nüsha belgelenmemiş. |
| Ormandaki Ev | [Grimm, Margaret Hunt çevirisi](https://en.wikisource.org/wiki/Grimm%27s_Household_Tales%2C_Volume_2/The_Hut_in_the_Forest) | `db050ce6`. Fiilen kullanılan nüsha belgelenmemiş. |
| Tavşan ile Kaplumbağa | [Ezop, Gutenberg 28](https://www.gutenberg.org/ebooks/28) | `db050ce6`. Fiilen kullanılan nüsha belgelenmemiş. |
| Kadife Tavşan | [Margery Williams, 1922](https://digital.library.upenn.edu/women/williams/rabbit/rabbit.html) | `db050ce6`. Fiilen kullanılan nüsha belgelenmemiş. |
| Üç Turunçlar | [Kúnos, Bain çevirisi, 1901](https://www.gutenberg.org/ebooks/64807) | `db050ce6`. Fiilen kullanılan nüsha belgelenmemiş. |
| Billur Köşk | [19. yüzyıl anonim derleme geleneği](https://www.kulturportali.gov.tr/mrepo/eKitap/eb-SozluAnlatimlar/10/) | `db050ce6`. Masalda kullanılan eski nüsha ve modern yeniden yazımlardan bağımsızlığı için özel yazım kaydı bulunamadı. |
| Ayakkabıcı ile Cüceler, Bremen Mızıkacıları | [Grimm 2591](https://www.gutenberg.org/ebooks/2591) | `1d8c52c6` ve 12 Kasım değişiklik günlüğü yeniden yazıldığını kaydediyor. |
| Çirkin Ördek Yavrusu | [Andersen 27200](https://www.gutenberg.org/ebooks/27200) | `1d8c52c6` ve 12 Kasım değişiklik günlüğü yeniden yazıldığını kaydediyor. |
| Zümrüdüanka | [Eski Billur Köşk külliyatı ve Menzel 1923 kaydı](https://dergipark.org.tr/tr/download/article-file/512219) | `1d8c52c6` ve 12 Kasım değişiklik günlüğü yeniden yazıldığını kaydediyor. Fiilen kullanılan varyant belgelenmemiş. |

## Yayından çekilenler (18 Aralık 2026)

Telif ön incelemesinden sonra Batuhan'ın isteğiyle kataloğa alınmıyor. Kaynak dosyaları duruyor, liste `withheld.json`'da. Geri açmak için kaynağı belgeleyip satırı silin ve `build_classics_catalog.py`'yi çalıştırın. Ön inceleme: [Masallar telif analizi](https://claude.ai/artifact/Xu32EZDKQc77EWZjXWKNJm) (hukuki tavsiye değildir).

| Masal | Neden |
|---|---|
| Billur Köşk, Zümrüdüanka | Kullanılan nüsha kayıtlı değil. Korunan modern derlemelere (Eflatun Cem Güney, ö. 1981) benzeme riski. |
| Keloğlan serisi (6 bölüm) | Nüsha kayıtlı değil. Korunan derlemeler (Güney, Boratav) ve olası marka tescili. |
| Dede Korkut, Bamsı Beyrek serisi (4 bölüm) | Nüsha kayıtlı değil. Günümüz Türkçesi aktarımları (Gökyay, Ergin) korunuyor. |
| Kadife Tavşan | TR, AB ve ABD'de serbest. Ölüm sonrası 100 yıl koruyan ülkeler (Meksika) için avukat görüşü bekleniyor. |
| Nasreddin Hoca 2, 5, 8, 9, 11 (Göle Maya Çalmak, Parayı Veren Düdüğü Çalar, Sen de Haklısın, Çuval Kimin Sırtında?, İyi ki Üstünde Değilmişim) | Bakılan kamu malı kayıtlarda (Borrow 1884, Wesselski 1911'in okunabilen bölümleri) bulunamadı. Eski bir kayıt (ör. 1883 tarihli Letâif baskısı) bulununca geri açılır. Kalan bölümler katalogda 1'den yeniden numaralanır, id'ler değişmez. |

## Kaynak eşleştirmesi (18 Aralık 2026)

Yukarıda "nüsha belgelenmemiş" yazan ve hiç kaydı olmayan seri metinleri için yapıldı. Metinler Ekim 2026'da `WRITING_BRIEF.md`'ye göre yazıldı (Claude, `db050ce6`). Brief kamu malı kaynağı yeniden anlatmayı, telifli modern çevirilerden cümle almamayı ve Disney'e özgü öğeleri kullanmamayı şart koşuyor. Her metnin özeti ve olay örgüsü aşağıdaki kamu malı kayıtla karşılaştırıldı ve uyumlu bulundu. Cümle düzeyinde benzerlik taraması yapılmadı. Bu eşleştirme metnin hangi kitaptan yazıldığını geriye dönük kanıtlamaz, kamu malı bir dayanağın varlığını gösterir.

| Masal | Kamu malı kayıt |
|---|---|
| Kurbağa Prens (KHM 1), Rapunzel (KHM 12), Hansel ile Gretel (KHM 15), Külkedisi (KHM 21), Kırmızı Başlıklı Kız (KHM 26), Altı Kuğu (KHM 49), Uyuyan Güzel (KHM 50), Pamuk Prenses (KHM 53), Rumpelstiltskin (KHM 55), Kaz Çobanı Kız (KHM 89), Pamuk ile Gül (KHM 161), Ormandaki Ev (KHM 169) | Grimm, Kinder- und Hausmärchen 1812-1857; Margaret Hunt (ö. 1912) çevirisi, 1884, [Gutenberg 5314](https://www.gutenberg.org/ebooks/5314) |
| Tavşan ile Kaplumbağa | Joseph Jacobs (ö. 1916), The Fables of Aesop, 1894, [Gutenberg 28](https://www.gutenberg.org/ebooks/28) |
| Üç Turunçlar | "The three orange-peris", Kúnos derlemesi, Bain çevirisi, 1901, [Gutenberg 64807](https://www.gutenberg.org/ebooks/64807) |
| Nasreddin Hoca 1 (Ye Kürküm Ye), 3 (Kazan Doğurdu), 6 (Ay Kuyuya Düşmüş), 7 (Dünyanın Ortası), 12 (Ağaçtaki Pabuçlar) | George Borrow (ö. 1881), The Turkish Jester, 1884, [Gutenberg 16244](https://www.gutenberg.org/ebooks/16244) |
| Nasreddin Hoca 4 (Eşeğe Ters Binmek, Wesselski no. 80), 10 (İpe Un Sermek, no. 42) | Albert Wesselski (ö. 1939), Der Hodscha Nasreddin, 1911, [Gutenberg 54690](https://www.gutenberg.org/ebooks/54690). Ye Kürküm Ye burada da var (no. 55). |
| Kelile ve Dimne 1 (Kaplumbağa ile İki Ördek), 7 (Tilki ile Davul), 8 (Üç Balık), 10 (Karga ile Yılan) | Pançatantra I. kitap ([masal listesi](https://en.wikipedia.org/wiki/List_of_Panchatantra_stories)); 1 ve 8 ayrıca The Fables of Pilpay, 1818 İngilizce baskısından 1872 ABD baskısı ([LoC](https://data.labs.loc.gov/digitized-books/data/01008232.json)) |
| Kelile ve Dimne 2 (Halkalı Güvercin ile Fare), 3 (Dört Dost) | Pançatantra II. kitap çerçeve öyküsü |
| Kelile ve Dimne 4 (Tavşan ile Fillerin Gölü) | Pançatantra III.3, "The lake of the moon"; Pilpay 1872, "The Elephants and the Rabbits" |
| Kelile ve Dimne 5 (Maymun ile Kaplumbağa) | Pançatantra IV. kitap çerçeve öyküsü (Arapça Kelile'de timsah yerine kaplumbağa) |
| Kelile ve Dimne 6 (Kedi ile Fare) | Kelile ve Dimne, "Kedi ile Sıçan" bölümü ([FU Berlin edisyonu](https://kalila-and-dimna.fu-berlin.de/mceng)) |
| Kelile ve Dimne 9 (Ördek ile Yıldız) | Envâr-ı Süheylî (Kâşifî, 15. yy), Kelile'nin Farsça sürümü; Türkçesi Ali Çelebi'nin Hümâyûnnâme'si (16. yy). Kayıtta ördeğin gördüğü ayın yansıması, bizim metinde yıldız. [Ithra](https://ithraeyat.ithra.com/editions/legends/a-duck-pecks-at-the-moon) |
| Karagöz ile Hacivat 1-8 | Kamu malı bir oyundan aktarılmadı. Karakterler ve "yanlış anlama" kalıbı gelenekten, söz oyunları ve metin MagicPaper'ın özgün yazımı (`db050ce6`). Brief modern derlemelerden (ör. Cevdet Kudret) metin almayı yasaklıyor; cümle benzerliği taranmadı. |
| O Thabi Değil, Su Aygırı! | Book Dash, Jon Keevy, 2017, CC BY 4.0. Türkçeye uyarlandı ([kaynak](https://bookdash.org/books/thats-not-thabi-thats-a-hippopotamus)) |
