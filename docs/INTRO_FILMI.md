# Intro filmi: "Zil kaçtı"

Uygulamayı ilk kez açan, sorulardan önce 66 saniyelik bir çizgi film izler. Simit'in zili
kaçar; orman (Tarçın), deniz (Yıldız), karlı dağ (Kestane) ve aydan geçip Böğürtlen'in
ninnisiyle kitaba döner. Kapakta bir ad boş kalır: "O kahraman sensin." Ragi filmde yoktur
(beş arkadaşla aynı karede durmaz); film bitince tepe yükselir ve o karşılar.

## Ne zaman oynar

- Yalnız yeni kurulumda, bir kez (`MPWelcome.introSeenKey`). Film yarıda kapanırsa sonraki
  açılışta baştan oynar; "Geç" de görülmüş sayar.
- Hareketi Azalt açıkken oynamaz, sakin karşılama gelir.
- Dosya yoksa ya da açılamazsa yazı ve düşen yıldızlı eski açılış gelir.
- Ayarlar > "Onboarding dene" filmi de oynatır.
- Karşılama film oynarken altında kurulur, sonda yalnız açılır (`IntroFilmStage`). Sonda
  kurulursa film donuyor ve kısa bir beyaz ekran geliyordu.
- Tepe biçiminde kesilen filmdir; karşılama kesilmez ve düğmeleri film bitmeden kurulmaz.
  Aksi hâlde ekran okuyucu filmin altındaki düğmeyi görüyor, "Geç"ten sonra da düğme
  dokunulamaz sayılabiliyordu (`testIntroFilmCanBeSkippedIntoTheGreeting`).
- Ses: sessize alma anahtarına uyar; altyazı filmin içindedir.

## Dosyalar

- `Screens/Intro/mp_intro_film.mp4`: HEVC, 886x1920, 60 kare/sn, AAC 128 kb/sn, 65,95 sn.
- `Screens/Intro/IntroFilmView.swift`: oynatıcı, "Geç", yükselen tepe geçişi.
- `Screens/Intro/FirstRunWelcomeView.swift`: film, sonra karşılama (`IntroFilmStage`).

Filmin sahneleri, metni ve sesleri proje klasöründe: `intro-filmi/kaynak/`. Uzun ana kayıt
Ragi'nin karşılamasını da içerir (71,6 sn); uygulamadaki dosya ondan önce, 65,95'te kesilir.

    ffmpeg -i zil-kacti-intro.mp4 -t 65.95 -vf scale=886:1920:flags=lanczos \
      -c:v libx265 -preset medium -crf 27 -tag:v hvc1 -pix_fmt yuv420p \
      -af afade=t=out:st=65.68:d=0.27 -c:a aac -b:a 128k -movflags +faststart mp_intro_film.mp4

## UI testleri

`-mpOnboardingStill YES` filmi atlar; `-mpIntroFilm YES` eklenirse film yine oynar.
