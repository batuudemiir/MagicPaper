# Dalga 1 metin adayı · 180 kitap

Etkin v4 kataloğu ve Dalga 1'in 90 kitabı, iç Swift doğrulama yolunda birlikte seçilebiliyor. Her karakter-mod eşleşmesinde altı v4 ve altı Dalga 1 kitabı var. v4 kitapları tarihsel paketin doğrulanmış motor yolundan geçiyor. Yeni kitaplar kendi kaynak kimliğini taşıyor, mevcut Türkçe ad çekimini kullanıyor ve aynı sayfa, cümle ve uyku kapanışı denetiminden geçiyor.

```sh
python3 Content/Pilots/five-friends-56-wave1-revisions/build_candidate.py > /tmp/p56-wave1-candidate.json
P56_WAVE1_CANDIDATE=/tmp/p56-wave1-candidate.json swift test --package-path StoryEngine --filter P56Wave1CandidateTests
```

Doğrulanan aday SHA-256 `a1e46c6de1e2b50e99395b92e5ba35af7b39a7585ddd1999d371782caa8df661`. Bu koşuda SwiftPM test hedefi derlendi ve aynı XCTest paketi macOS'ta doğrudan çalıştırıldı. Tüm 15 eşleşme ilk 12 seçimde 12 benzersiz kitap verdi. Aynı seed ve geçmiş yeniden aynı kitabı verdi. 90 yeni kitap yedi adla işlendi. İki A6 dördüncü sayfası Ali Can ile ilk koşuda cümle bütçesini aştı. Cümleler bölündükten sonra aynı test sıfır hatayla geçti.

## Uygulamaya geçiş durumu

- Aday aracı açık mod ve arkadaş istiyor. Sürpriz, aile bağlamı ve ebeveynin içerik süzgeciyle gelen istek bu iç yolda reddediliyor.
- Eski Dalga 1 güvenlik incelemesiyle güncel kaynak eşleşmesi 698/720. L5'te 19, A6'da iki ve U4'te bir değişen sayfa için güncel içerik incelemesi gerekiyor. 22 sayfa 12 kitaba yayılıyor.
- L5 ve U4'ün kaynaklı geçiş denetimleri ayrı testlerde çalışıyor. Diğer kurguların sahne ve olay sözleşmeleri ile tam paket entegrasyonu açık.
- Uygulama pini v4. 180 kitaplık aday için iOS kaydetme, eski kitap okuma, Sürpriz ve cihaz performansı henüz ölçülmedi. Dalga 2 ayrı bekliyor.
