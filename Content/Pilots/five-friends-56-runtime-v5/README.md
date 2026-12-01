# five-friends-56-runtime-v5

Yayın kapısı, 1 Aralık 2026 (Batuhan: önce TestFlight, altı madde kapanınca herkese).

v5, v4'ün 90 kitabının **yayın adı**. Baytlar v4 ile aynı; yalnız iki satır farklı:

- `"packageVersion": "five-friends-56-runtime-v5"`
- `"productionEnabled": true`

`artApproved` false kalır: çizimi yalnız `P56StoryArtPolicy` (p56-story-art-v4.json)
yetkilendirir. v5 kaynağı `P56PinnedSource.contentBase` ile v4 içeriğine eşlenir, bu
yüzden v4 için incelenen çizim kuralları v5 masallarına da bağlanır.

- Üret / doğrula: `python3 -I build_release_package.py` / `--check`
- Yükleyici: `P56V4PackageLoader.Release.production`. v1-v4 `productionEnabled: true`
  taşırsa hâlâ reddedilir; v5 adı `false` ile reddedilir.
- Uygulamada: `MagicPaper/StoryEngineBridge/Pilots/P56/five-friends-56-runtime-v5.p56payload.json`
  (Release'e girer). Release'de yalnız TestFlight kurulumunda açılır:
  `StoryRuntimeFlags.releaseStage = .testFlightOnly`.
- Release kapısı denetimi: `Scripts/p56_release_check.py` (CI: design-law.yml).
