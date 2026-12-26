# Kitap oluşturma akışı: seslendirme transkripti

> Kaynak: `MagicPaper/Screens/StoryCreation/LittleCreationCopy.swift` (`allLines`). Bir cümle değişirse ikisi birlikte değişir; `LittleFriendFirstTests` karşılaştırır.

Okul öncesi "önce arkadaş" akışında sesle okunan her cümle. Yeni akış tek sayfa: **Kim gelsin? → {Arkadaş} ile ne yapalım? → Kitap oluştur**; seçim yapılınca sıradaki soru altta açılır ve sayfa oraya kayar. Konu adımı ("Nereye gidelim?" / "Neyi öğrenelim?") bu yoldan kalktığı için onun cümleleri ve "Hazırsan Başla'ya dokun." artık yok.

**Toplam 29 dosya.** Arkadaş tanıtımlarının metni 15 Aralık 2026'da güncellendi (kitaplardaki huylara göre); ses kayıtları 25 Aralık'ta eklendi (intro filmindeki seslerin aynısı).

## Dosyalar nasıl verilecek

- Dosya adı = tablodaki **Dosya adı** sütunu + `.m4a` (ya da `.mp3`). Örnek: `ses_olustur_kim_gelsin.m4a`.
- Klasör: repoda `MagicPaper/DesignSystem/Sounds/Voice/`. Dosyaları oraya bırakmak yeterli; Xcode klasörü kendisi pakete alıyor, kod değişmiyor.
- Bir dosya yoksa o cümle bugünkü cihaz sesiyle (yedek) okunur, akış bozulmaz. Yani tek tek de ekleyebilirsin.
- Öneri: mono, 44.1 kHz, cümle başı ve sonunda en fazla 0.2 sn sessizlik, ses seviyesi bütün dosyalarda eşit (ElevenLabs'ta aynı ses + aynı ayar).
- Ses kişileri: Ragi tek ses (soruları ve son cümleyi o söyler). Beş arkadaşın her biri kendi sesi; yalnızca kendi tanıtım cümlesini söyler.

## Ragi'nin soruları

| # | Dosya adı | Kim söyler | Cümle | Ne zaman |
|---|---|---|---|---|
| 1 | `ses_olustur_kim_gelsin` | Ragi | Kim gelsin? | sayfa açılınca |
| 2 | `ses_olustur_ne_yapalim` | Ragi | Ne yapalım? | 2. bölüm, Sürpriz seçildiyse |
| 3 | `ses_olustur_ne_yapalim_kestane` | Ragi | Kestane ile ne yapalım? | 2. bölüm |
| 4 | `ses_olustur_ne_yapalim_bogurtlen` | Ragi | Böğürtlen ile ne yapalım? | 2. bölüm |
| 5 | `ses_olustur_ne_yapalim_tarcin` | Ragi | Tarçın ile ne yapalım? | 2. bölüm |
| 6 | `ses_olustur_ne_yapalim_yildiz` | Ragi | Yıldız ile ne yapalım? | 2. bölüm |
| 7 | `ses_olustur_ne_yapalim_simit` | Ragi | Simit ile ne yapalım? | 2. bölüm |

## Arkadaş tanıtımları (karoya dokununca)

| # | Dosya adı | Kim söyler | Cümle | Durum |
|---|---|---|---|---|
| 8 | `ses_olustur_tanitim_kestane` | Kestane (kirpi) | Ben Kestane! Korkunca top olurum, sonra yine denerim. | kayıt eklendi (25 Aralık, ElevenLabs) |
| 9 | `ses_olustur_tanitim_bogurtlen` | Böğürtlen (ayı) | Ben Böğürtlen! Uykun gelince sana ninni söylerim. | kayıt eklendi (25 Aralık, ElevenLabs) |
| 10 | `ses_olustur_tanitim_tarcin` | Tarçın (tilki) | Ben Tarçın! Burnum her kokuyu bulur. | kayıt eklendi (25 Aralık, ElevenLabs) |
| 11 | `ses_olustur_tanitim_yildiz` | Yıldız (baykuş) | Ben Yıldız! Benim hep bir sorum var. | kayıt eklendi (25 Aralık, ElevenLabs) |
| 12 | `ses_olustur_tanitim_simit` | Simit (kedi) | Ben Simit! Zilimi duyarsan, ben geldim! | kayıt eklendi (25 Aralık, ElevenLabs) |
| 13 | `ses_olustur_tanitim_surpriz` | Ragi | Sürpriz! Kim gelecek, birlikte göreceğiz. | |

## Son bölüm (Kitap oluştur düğmesinin üstündeki cümle)

| # | Dosya adı | Kim söyler | Cümle |
|---|---|---|---|
| 14 | `ses_olustur_basla_kestane_uyku` | Ragi | Kestane ile uyku masalı geliyor! |
| 15 | `ses_olustur_basla_kestane_macera` | Ragi | Kestane ile maceraya çıkıyoruz! |
| 16 | `ses_olustur_basla_kestane_ogrenme` | Ragi | Kestane ile yeni şeyler öğreniyoruz! |
| 17 | `ses_olustur_basla_bogurtlen_uyku` | Ragi | Böğürtlen ile uyku masalı geliyor! |
| 18 | `ses_olustur_basla_bogurtlen_macera` | Ragi | Böğürtlen ile maceraya çıkıyoruz! |
| 19 | `ses_olustur_basla_bogurtlen_ogrenme` | Ragi | Böğürtlen ile yeni şeyler öğreniyoruz! |
| 20 | `ses_olustur_basla_tarcin_uyku` | Ragi | Tarçın ile uyku masalı geliyor! |
| 21 | `ses_olustur_basla_tarcin_macera` | Ragi | Tarçın ile maceraya çıkıyoruz! |
| 22 | `ses_olustur_basla_tarcin_ogrenme` | Ragi | Tarçın ile yeni şeyler öğreniyoruz! |
| 23 | `ses_olustur_basla_yildiz_uyku` | Ragi | Yıldız ile uyku masalı geliyor! |
| 24 | `ses_olustur_basla_yildiz_macera` | Ragi | Yıldız ile maceraya çıkıyoruz! |
| 25 | `ses_olustur_basla_yildiz_ogrenme` | Ragi | Yıldız ile yeni şeyler öğreniyoruz! |
| 26 | `ses_olustur_basla_simit_uyku` | Ragi | Simit ile uyku masalı geliyor! |
| 27 | `ses_olustur_basla_simit_macera` | Ragi | Simit ile maceraya çıkıyoruz! |
| 28 | `ses_olustur_basla_simit_ogrenme` | Ragi | Simit ile yeni şeyler öğreniyoruz! |
| 29 | `ses_olustur_basla_surpriz` | Ragi | Sürpriz bir arkadaş gelecek! |

Kayıt durumu (27 Kasım 2026): Ragi'nin 24 satırı (1-7, 13, 14-29) ElevenLabs "Çağlayan" sesiyle tek kayıttan kesildi ve klasörde. Beş arkadaş tanıtımı (8-12) kayıt bekliyor; o satırlar şimdilik cihaz sesiyle okunur.

Not: Bir arkadaş her modda yazamayabilir (o mod kartı ekranda çıkmaz); dosyanın fazla olması sorun değil.

## Masal oyunları (masal sonundaki "Sıra sende")

Kaydı olmayan satır cihazın sesiyle okunur. Uyku vaktinde ses yok. Kahraman masala göre değişir; bu yüzden satırları tek anlatıcı (Ragi'nin sesi) okur. Yalnız Böğürtlen sofrasını Böğürtlen anlatır.

| # | Dosya adı | Kim söyler | Cümle |
|---|---|---|---|
| 30 | `oyun_isaret_cizgili` | Ragi | Önce çizgili tahta. Soldaki yuvaya koy. |
| 31 | `oyun_isaret_ok` | Ragi | Şimdi ok uçlu tahta. |
| 32 | `oyun_isaret_cevir` | Ragi | Ok ters bakıyor. Dokun, çevir. |
| 33 | `oyun_isaret_bitti` | Ragi | Ok bu yanı gösteriyor! |
| 34 | `oyun_damla_basla` | Ragi | Parmağını taşın üstünde tut, damlayı bekleyelim. |
| 35 | `oyun_damla_goruldu` | Ragi | Bak, uçta bir damla var. |
| 36 | `oyun_damla_durdu` | Ragi | Damla bizi bekliyor. Taşa geri dönelim. |
| 37 | `oyun_damla_pit_1` | Ragi | Pıt! |
| 38 | `oyun_damla_pit_2` | Ragi | Pıt! Topraktan bir şey çıktı. |
| 39 | `oyun_damla_pit_3` | Ragi | Pıt! Çiçek açtı. |
| 40 | `oyun_sahne_nerede` | Ragi | Masal nerede geçsin? |
| 41 | `oyun_sahne_kim` | Ragi | Masalda kim var? |
| 42 | `oyun_sahne_once` | Ragi | Önce ne oldu? |
| 43 | `oyun_sahne_sonra` | Ragi | Sonra ne yaptılar? |
| 44 | `oyun_sahne_son` | Ragi | Masal nasıl bitti? |
| 45 | `oyun_sahne_bitti` | Ragi | Bu masalı sen kurdun. |
| 46 | `oyun_yan_basla` | Ragi | Dalın altında bir şey var. Çevir de bakalım. |
| 47 | `oyun_yan_ince` | Ragi | Buradan ince bir uç görünüyor. |
| 48 | `oyun_yan_kivrik` | Ragi | Buradan yuvarlak bir kıvrım görünüyor. |
| 49 | `oyun_yan_birlestir` | Ragi | İki resmi yan yana getirsek? |
| 50 | `oyun_yan_bitti` | Ragi | İkisi de aynı yaprakmış! |
| 51 | `oyun_adim_basla` | Ragi | İleride bir ağaç var. Hangi taşa basayım? |
| 52 | `oyun_adim_kucuk` | Ragi | Küçük adım. Bu da oldu. |
| 53 | `oyun_adim_orta` | Ragi | Orta adım. Sırada ne var? |
| 54 | `oyun_adim_uzun` | Ragi | Hoop! Uzun adım. |
| 55 | `oyun_adim_bitti_3` | Ragi | Üç adımda geldim. |
| 56 | `oyun_adim_bitti_4` | Ragi | Dört adımda geldim. |
| 57 | `oyun_adim_bitti_5` | Ragi | Beş adımda geldim. |
| 58 | `oyun_adim_bitti_6` | Ragi | Altı adımda geldim. |
| 59 | `oyun_adim_bitti_7` | Ragi | Yedi adımda geldim. |
| 60 | `oyun_yol_basla` | Ragi | Benimle yürür müsün? İlk işarete dokun. |
| 61 | `oyun_yol_kok` | Ragi | Çatallı bir kök. İki koluna bak. |
| 62 | `oyun_yol_tas` | Ragi | Yuvarlak bir taş. |
| 63 | `oyun_yol_yuva` | Ragi | Boş bir kuş yuvası. |
| 64 | `oyun_yol_mendil` | Ragi | Aa, mendilim yok! Yolda düşmüş olmalı. |
| 65 | `oyun_yol_ayrim` | Ragi | İki yol var. Gelirken hangisini gördük? |
| 66 | `oyun_yol_ayrim_2` | Ragi | Yine iki yol var. Hangisi tanıdık? |
| 67 | `oyun_yol_evet` | Ragi | Evet, buradan geçtik. |
| 68 | `oyun_yol_oteki` | Ragi | Burayı görmedik. Geri dönelim. |
| 69 | `oyun_yol_bitti` | Ragi | Mendilim burada! Yolu sen buldun. |
| 70 | `oyun_zil_dinle` | Ragi | Bu benim ezgim. Önce dinle. |
| 71 | `oyun_zil_sira` | Ragi | Sıra sende. |
| 72 | `oyun_zil_uc` | Ragi | Aynısı oldu! Şimdi üç ses var. |
| 73 | `oyun_zil_dort` | Ragi | Bu da oldu! Sıradaki biraz daha uzun. |
| 74 | `oyun_zil_tekrar` | Ragi | Bir daha çalayım, dinle. |
| 75 | `oyun_zil_kendi` | Ragi | Dört sesi de aklında tuttun. Şimdi sen uydur, ben dinleyeyim. |
| 76 | `oyun_zil_ben` | Ragi | Dur, bunu ben de çalayım! |
| 77 | `oyun_zil_bitti` | Ragi | Senin ezgin bu! Dilime takıldı. |
| 78 | `oyun_golge_buyut` | Ragi | Feneri yaklaştır, gölge çizgiyi doldursun. |
| 79 | `oyun_golge_kucult` | Ragi | Feneri uzaklaştır, gölge çizgiye sığsın. |
| 80 | `oyun_golge_buyudu` | Ragi | Kocaman oldu! Fener çok yakın. |
| 81 | `oyun_golge_kuculdu` | Ragi | Minicik oldu! Fener uzakta kaldı. |
| 82 | `oyun_golge_bitti` | Ragi | Fener yakınsa gölge kocaman, uzaksa minicik. |
| 83 | `oyun_kelebek_basla` | Ragi | Bir kanadı boya, öbürünü kâğıt yapsın. |
| 84 | `oyun_kelebek_ayni` | Ragi | İki kanat aynı oldu! |
| 85 | `oyun_kelebek_ucuyor` | Ragi | Uçuyor! |
| 86 | `oyun_kelebek_bitti` | Ragi | Başıma kondu! Hiç kıpırdamıyorum. |
| 87 | `oyun_sofra_basla` | Böğürtlen | Altı böğürtlen topladım. Hepimize eşit olsun. |
| 88 | `oyun_sayi_1` | Böğürtlen | Bir tane. |
| 89 | `oyun_sayi_2` | Böğürtlen | İki tane. |
| 90 | `oyun_sayi_3` | Böğürtlen | Üç tane. |
| 91 | `oyun_sayi_4` | Böğürtlen | Dört tane. |
| 92 | `oyun_sayi_5` | Böğürtlen | Beş tane. |
| 93 | `oyun_sayi_6` | Böğürtlen | Altı tane. |
| 94 | `oyun_sofra_esit_degil` | Böğürtlen | Eşit olmadı. En az kimde var? |
| 95 | `oyun_sofra_ikiser` | Böğürtlen | Herkese iki tane düştü. Afiyet olsun! |
| 96 | `oyun_sofra_misafir` | Böğürtlen | Bir arkadaş daha geldi! Dört böğürtlen kaldı. |
| 97 | `oyun_sofra_birer` | Böğürtlen | Herkese bir tane düştü. Afiyet olsun! |
| 98 | `oyun_sofra_bitti` | Böğürtlen | Kâsede hiç kalmadı! |
| 99 | `oyun_sira_basla` | Ragi | Resimler karışmış. Önce hangisi oldu? |
| 100 | `oyun_sira_sonra` | Ragi | Peki sonra? |
| 101 | `oyun_sira_son` | Ragi | Ya en sonunda? |
| 102 | `oyun_sira_karisti` | Ragi | Sıra karıştı. İnen resimleri yeniden as. |
| 103 | `oyun_sira_bitti` | Ragi | Masalı baştan sona dizdin. |
| 104 | `oyun_hece_basla` | Ragi | Heceleri sırayla suya koy, üstünden geçeyim. |
| 105 | `oyun_hece_oteki` | Ragi | Kelimeye bak. Sırada hangi hece var? |
| 106 | `oyun_hece_gec` | Ragi | Geçiyorum! |
| 107 | `oyun_hece_yeni` | Ragi | Bir su daha var. Bu kelimeyle geçelim. |
| 108 | `oyun_hece_bitti` | Ragi | Kelimenin üstünden yürüdüm! |
