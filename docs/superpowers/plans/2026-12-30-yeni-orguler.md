# Yeni olay örgüleri

**Amaç:** Az örgüyle dönen konulara yeni olaylar vermek. Ölçüm: `docs/HAVUZ_RAPORU.md`, 30 Aralık 2026.

**Yöntem:** Her örgü bir blueprint ve yalnızca onun okuduğu satır dosyalarıdır (`templates/plots/beat_plot_*.json`, `onlyBlueprints`). Eski kimlikler, metinler ve sıra aynı kalır; yeniler sona eklenir.

- [x] Konu ve yaş başına örgü sayısını ölç.
- [x] Sahibini beklemek (IV-7), dört yaş. İz olan nesneler dışarıda (`isTrace`).
- [x] Önce alıştırma (II-4), dört yaş. Tehlikeli mekân yasak.
- [x] Yarım kalanı tamamlamak (I-5j), dört yaş. Yalnızca `isMendable` nesneler.
- [x] İki bakış (V-2j) 3-4, 7-8, 9-10; (V-2) 7-8.
- [x] İş bölüşmek (III-1j) 5-6; onun adına konuşmak (III-2) 7-8.
- [x] Kurulan masalları oku, düzelt, yeniden ölç.
- [x] `PlotLinesTests`: kelime sınırı, satırların kendi örgüsünde kalması, her örgünün okunması.

**Yeni bir örgü eklerken:** beat dosyası şablon başına bir `lengthClass` taşır; 5-6'da orta sayfalara dünya satırı da yazılır, yoksa `testAFinishedWorldFillsFivePages` düşer. `notice_anomaly` satırı eklemek ayrıca resim kararı ister.
