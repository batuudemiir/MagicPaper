# Ritüel kapıları ve tekrarın onurlandırılması: tasarım

Durum: Batuhan "tamam yapılacaklar" dedi (15 Aralık 2026). Kaynak rapor:
[MagicPaper'a Bernays gözüyle bakmak](https://claude.ai/artifact/Ny499Uz7Q1Trwm81hE6kwN) (10 Aralık 2026),
"En iyi 5 hamle" 3 ve 4.

## Neden

- **Ritüel kapıları (Winnicott, geçiş alanı):** akşam masalı çocuğun her gece yaptığı küçük
  ayrılık provası. Masala sabit bir cümleyle girilir, sabit bir cümleyle çıkılır. Bugün
  "Bir varmış bir yokmuş" ve "Gökten üç elma" yalnızca klasiklerin metninde var; çocuğa
  yazılan masallar doğrudan olayla açılıyor.
- **Tekrar (Freud, fort-da):** aynı masalı yeniden istemek bir eksiklik değil, ustalık.
  Tekrar okumada yıldız verilmiyor ve bu doğru; ama tekrar hiçbir yerde görünmüyor.

## Hedefler

1. Çocuğa yazılmış her masalın ithaf yaprağında, ithafın üstünde "Bir varmış, bir yokmuş…".
2. Aynı masalların kapanış yaprağında, künyenin üstünde
   "Gökten üç elma düştü: biri anlatana, biri dinleyene, biri de <ad>'a."
3. Çocuğun en çok okunan masalı kitaplıkta kapağın altında "En çok okunan" diye anılır.
4. "Büyükler için" sayfasında tek cümle: "En çok okunan masal: “<başlık>”, <n> kez."

## Hedef olmayanlar

- Masal metnine (motor, P56 paketi, hash'ler) dokunmak. Kapılar okuyucunun yapraklarında durur.
- Yıldız, rozet, sayaç ya da ödül. Tekrar okumada yıldız sözü verilmez kuralı aynen kalır.
- "Bu akşam kısa olsun" (motor desteği ister, ayrı tasarım), onboarding'deki anlatıcı sorusu
  (Batuhan onboarding'i kendisi yeniden yapıyor), mağaza testleri ve kampanyalar.

## Anti-hedefler

- Çocuğa sayı göstermek ("4 kez okudun"). Çocuk tarafında yalnızca "En çok okunan".
- Ebeveyne gelişim iddiası ("tekrar zekâyı geliştirir"). Olanı söyle: başlık ve sayı.
- Klasiklerde ya da zaten "Bir varmış" ile açılan masalda formülü iki kez söylemek.

## Kararlar (Claude'un çağrısı, Batuhan düzeltebilir)

- Açılış yalnızca ithaf yaprağı olan masallarda (`StoryColophon.hasDedication`): başlangıç
  kitapları ve klasikler hariç kalır.
- İlk sayfası "Bir varmış" ile başlayan masalda açılış yok (motorda en az bir şablon,
  `space_discovery_002`, böyle başlıyor). Herhangi bir sayfasında "Gökten üç elma" geçen
  masalda kapanış yok.
- İngilizce masal: açılış "Once upon a time…", kapanış yok (karşılığı bir gelenek değil).
- Kapanış hem gündüz hem gece sütununda, künyenin hemen üstünde, künye ile aynı küçük yazıda.
  İrem'in gündüz tasarımının geri kalanı değişmez.
- "En çok okunan": çocuğun masalları içinde en az **3** tamamlanmış okuması olan, en çok
  okunan masal. Eşitlikte en son okunan kazanır. Eşiğin altında hiçbir masal anılmaz.
  Sayı `StoryUsageStore.Stats.completions`'tan gelir; yeni bir şey saklanmaz.
- Kitaplıkta kapak rozeti değişmez (tek rozet yeri kuralı); işaret alt satırdadır:
  "En çok okunan · Dün".
</content>
</invoke>
