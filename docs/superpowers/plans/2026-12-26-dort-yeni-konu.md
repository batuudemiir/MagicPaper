# Dört Yeni Konu: Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. İşler sırayla yapılır, sonunda bütün dal denetlenir.

**Goal:** Dinozorlar, Korsanlar, Arabalar ve Prensesler dört yaşta da seçilebilen, sayfalarında gerçekten hissedilen konular olur.

**Architecture:** Yeni kayıt türü ve ekran yok. Konu başına 3 mekân, 2 arkadaş, 3 nesne, 1 `storyTopics` kaydı ve o dünyanın satırları (`settingTags`) eklenir. Mevcut olay örgüleri kullanılır.

**Spec:** `docs/superpowers/specs/2026-12-24-masal-havuzu-design.md`, "Aşama 2"

## Global Constraints

- Mevcut kayıtların kimliği, metni ve sırası değişmez; yeni kayıt dizinin sonuna eklenir.
- Çalışma anında LLM yok. Bütün ölçüm `.mostProtective` ile.
- Metin `anthropic-skills:magicpaper-humanize` ile yazılır; Batuhan okur.
- Korsanlar: silah, kaçırma, hırsızlık, fırtına yok; gemi hep iskelede. Prensesler: kurtarılma ve güzellik övgüsü yok. Arabalar: yarış, hız övgüsü, gerçek yol ve arabaya binme yok. Dinozorlar: yırtıcı, kovalama, yok oluş yok.
- Her dünyada, `notice_anomaly`, `meet_companion`, `obstacle_raises`, `commit`, `first_attempt`, `succeed`, `warm_close` için yaş × uzunluk başına 3 satır.
- Yeni görsel yalnızca ChatGPT paketiyle istenir.

## Review Focus

1. Eski genel satır yeni arkadaşa uymaz (arabanın patisi, papağanın kulağı). Beklenen: örnek kitaplarda böyle satır yok.
2. Bir dünyanın satırı başka dünyada çıkar (güverte, sarayda). Beklenen: asla; etiket başına mekân testi.
3. Konu seçmeyen çocuk yeni dünyaya düşer. Beklenen: masal temiz kurulur, eski sabit masallar değişince yalnızca belgelenmiş sabitler yenilenir.
4. İlk sayfadaki nesnenin resmi yok. Beklenen: satır için karar yazılır, eski nesnelerin resim oranı düşmez.
5. Kapak yanlış dünyayı gösterir (dinozor masalında çiftlik). Beklenen: `MP.World.from(settingTags:)` yeni etiketleri tanır.

## İşler

- [ ] **1. Kayıtlar.** `pilot_library_v1.json`: 12 mekân, 8 arkadaş, 12 nesne, 4 konu. Kabul: `TopicDepthTests` tablosunda 16 yeni hücre açık, en az 5 mekanizma, 0 hata. (Deneme: 5-7 mekanizma, tekrar %41-60.)
- [ ] **2. Dinozor satırları** (etiket `dinosaur`), dört yaş. Kabul: `WorldLineTests` `finishedWorlds` listesinde, `worldPages` en az 5.
- [ ] **3. Korsan satırları** (`pirate`). Aynı kabul.
- [ ] **4. Araba satırları** (`car`). Aynı kabul.
- [ ] **5. Prenses satırları** (`palace`). Aynı kabul.
- [ ] **6. Örnek kitapları oku.** Konu × yaş başına 4 kitap; uymayan eski satıra kapı konur, metni değişmez.
- [ ] **7. Tavanlar ve sayımlar.** `TopicDepthTests`: yeni hücreler ölçülen + 0,05, en çok 0,60 (3-4) ya da 0,55. Eski konunun tavanı ancak neden yazılarak oynar.
- [ ] **8. Uygulama.** `MP.World.from(settingTags:)`: `dinosaur`, `pirate`, `palace`, `car`; ilk sayfa resim kararları (dalga 5); konu listesi testleri; sabit kitaplar.
- [ ] **9. ChatGPT paketi.** 12 yeni nesne, 8 arkadaş, 12 mekân ile önceki aşamanın resimsiz nesneleri. `/mnt/project-files/masal-havuzu/cizim-paketi/`.
- [ ] **10. Bütün motor testleri, bağımsız olmayan son denetim, `HAVUZ_RAPORU.md` ve değişiklik günlüğü, PR.**
