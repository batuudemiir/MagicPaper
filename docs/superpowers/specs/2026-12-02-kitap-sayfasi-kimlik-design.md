# Kitap sayfası kimliği · tasarım

2 Aralık 2026 · Batuhan'ın seçimi: "Kitap sayfası, Ragi rehber".

## Niyet

Uygulama tek bir elden çıkmış gibi görünsün. Bugün renkler ve düğmeler büyük
ölçüde tutarlı; dağınıklık çizimlerden geliyor. Beş ayrı çizim dili (Ragi,
Patikadaşlar, Originals, Klasikler, ana sayfa manzarası) ve düz vektör mod
karoları yan yana duruyor, her biri sayfaya farklı biçimde oturuyor.

Seçilen yön: arayüz bir kitabın sayfasıdır (beyaz kâğıt, mor mürekkep, sert
alt kenar). Çizimler o sayfaya **levha** olarak, çerçeveli ve kenarlı girer;
farklı üsluplar bir kitaptaki farklı levhalar gibi bir arada durur. Ragi
okuru gezdiren rehberdir; beşli yalnızca masalların içindedir (25 Kasım kararı).

## Hedefler

1. **Levha kuralı:** kapak, Originals sayfası, klasik görseli, mod resmi ve
   arkadaş portresi arayüzde yalnızca levha bileşeniyle görünür: kâğıt
   paspartu, `MPRadius.card`, sert alt kenar (`mpEdge`). Tam genişlikte boyalı
   zemin yalnızca iki yerde: ana sayfa başlığı ve okuyucunun sayfası.
2. **Ana sayfa manzarası Fısıldayan Orman olur.** Yel değirmenli Avrupa köyü
   yerine dünyanın kendisi: orman kıyısı, patika, kovuklar. Yeni çizim için
   brief yazılır; çizimi Batuhan üretir (önceki sahneler gibi). Gelene kadar
   bugünkü manzara kalır.
3. **Ragi rehber:** ekranda en fazla bir Ragi, yalnızca `Brand/mascot*`
   pozlarından. Boş durumlarda Ragi + bir cümle + tek eylem.
4. **Tek kalıp:** boş durum her yerde `MPEmptyState` (bugün hiç kullanılmıyor);
   bölüm başlığı `MPSectionHeader`; çocuk alt sayfası `MPTopBar` ya da
   `MPSkyPage` (düz kâğıt tepe); ebeveyn tarafı `MPParentHeader`.
5. **Krem/bej yok:** 17 Kasım kararına rağmen kalan bej yüzeyler (ör. rozet
   "Yollar" kartları) lila nötrlere döner.
6. Kurallar `AGENTS.md` Design law'a ve `docs/MARKA.md`'ye yazılır; mümkün
   olanlar `Scripts/design_law_check.sh`'a grep olarak eklenir.

## Hedef dışı

- Ragi'yi ya da beşliyi yeniden çizmek, üslupları birleştirmek.
- Renk paletini, fontları, düğme türlerini değiştirmek.
- Okuyucunun sayfa düzeni ve masal sonu ekranları.

## Başarısızlık sayılır

- Her ekran aynı görünsün diye sıcaklığın kaybolması (çocuk kitabı değil,
  ayarlar uygulaması gibi durması).
- Levha çerçevesinin küçük kapaklarda kalabalık durması.

## Yaklaşımlar

- **Kitap sayfası, Ragi rehber** (seçilen): az yeni çizimle en çok bütünlük,
  25 Kasım kararıyla uyumlu.
- Her yer Fısıldayan Orman: en güçlü kimlik, ama Ragi dahil çok sayıda yeni
  çizim ister.
- Yalnız ekran tutarlılığı: ucuz, ama çizim karmaşası yerinde kalır.

## Yapanın kararına kalan

- Levha bileşeninin adı ve tam ölçüleri (paspartu kalınlığı, küçük boyutta
  paspartusuz çeşit).
- Hangi ekranın hangi sırayla taşınacağı.
- Mod karolarının levhaya mı yoksa ikon satırına mı döneceği: güncel ekran
  görüntüleri gelince bakılır.

## Doğrulama

Güncel ekran görüntüleri (`ekran-goruntuleri.yml`, Batuhan'ın elle
başlatması gerekiyor) önce ve sonra karşılaştırılır.
