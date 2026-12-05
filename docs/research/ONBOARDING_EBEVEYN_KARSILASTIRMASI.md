# İlk masal onboarding karşılaştırması

## Kurulum

Aynı Debug derlemesini iki temiz test kurulumunda aç. Birini hesapla, diğerini masalla başlat. Daha önce profil açılmış cihazı kullanma. Test profili ve gerekli test hesabı önceden hazır olsun.

```sh
xcrun simctl launch <cihaz-A> com.batu.magicpaper.v1 -mpStudyStoryFirst NO
xcrun simctl launch <cihaz-B> com.batu.magicpaper.v1 -mpStudyStoryFirst YES
```

Üretim sırası mevcut imzalı bayrağa bağlıdır. Çalıştırma argümanı yalnızca Debug derlemelerinde geçerlidir.

## Görev

“Bu akşam 5–6 yaşında bir çocukla okuyacağın ilk masalı aç. Birkaç sayfa oku, çık, aynı masalı kaldığın yerden tekrar aç ve bitir.” Profili hayalî bir adla oluştur. Yol tarifini ancak katılımcı açıkça yardım isterse ver.

İlk turda her sıraya 3–4 farklı ebeveyn ata. Her iki gruba aynı cihaz boyutunu, yönergeyi ve test verisini ver. Önce süre ve davranışı gözle, sonrasında ebeveyne masalı nerede bulmayı beklediğini ve hesabın neden istendiğini sor.

| Ölçüm | Kayıt |
|---|---|
| İlk kapağa ulaşma | İlk dokunuştan kapak görünene kadar geçen süre |
| İlk okuma | İlk metin sayfasına ulaştı mı ve kaç saniyede? |
| Yardım ve geri dönüş | Hangi ekranda yardım istedi, geri döndü veya durdu? |
| Devam etme | Masalı yardım almadan buldu mu, doğru sayfa açıldı mı? |
| İlk masalı bitirme | Son sayfaya ulaştı mı, varsa giriş isteği hangi anda göründü? |

Katılımcıyı bir sıra numarasıyla kaydet. Ölçümleri süre ortalamasıyla birlikte medyan, tamamlayan kişi sayısı ve tekrar eden takılma noktalarıyla incele. Bu küçük turdaki gözlemler hangi akışın daha iyi çalıştığına dair ilk işareti verir.

Durum: Akış karşılaştırması hazır. Katılımcı oturumları henüz yapılmadı.
