#if DEBUG
import SwiftUI

/// Hareket setinin canlı sayfası (`docs/HAREKET_SETI.md`): gerçek bileşenler,
/// tekrar oynatılabilir. Ses ve titreşim cihazın ayarına uyar.
struct MPCatalogMotionExamples: View {
    let onAction: (String) -> Void

    @State private var paper: PaperKind = .adventure
    @State private var paperRun = 0
    @State private var showsSeal = false
    @State private var tab: KidTab = .home
    @State private var stamps = 0
    @State private var turns = 0
    @State private var rings = 0
    @State private var shelfRun = 0
    @State private var underlined = false

    var body: some View {
        VStack(alignment: .leading, spacing: MP.S.x6) {
            touch
            papers
            seal
            moments
            shelf
        }
    }

    private var moments: some View {
        MPCatalogSample(title: "Küçük anlar", note: "Damga, dönen arma, zil, kalem ve alt çubuk (`MPMoment`).") {
            VStack(spacing: MP.S.x6) {
                HStack(spacing: MP.S.x6) {
                    MPBadgeArt(badge: MPBadgeCatalog.all[0], unlocked: true, size: 80).mpSpin(on: turns)
                    MPCircleButton(systemImage: "bell", accessibilityLabel: "Zil") { rings += 1 }
                        .mpPose(on: rings, seconds: MP.M.bellRing, pose: MPMoment.bell(at:))
                    MPIconTile(systemImage: "book", tone: .sky, size: MPSize.minTouchHero).mpStamp(on: stamps)
                    Text("müjde").mpText(.section).foregroundStyle(MPColor.textPrimary)
                        .mpPenUnderline(underlined, color: MPWorldTone.lav.deep)
                }
                MPButton(title: "Oynat", kind: .secondary, fullWidth: true) {
                    stamps += 1
                    turns += 1
                    rings += 1
                    underlined.toggle()
                    onAction("Küçük anlar")
                }
                KidTabBar(selection: $tab, onCreate: { onAction("Masal yaz") })
            }
        }
    }

    private var shelf: some View {
        MPCatalogSample(title: "Sırayla geliş", note: "Rafa dizilen kitaplar ve basılan damgalar (`mpArrival`).") {
            VStack(spacing: MP.S.x4) {
                HStack(spacing: MP.S.x3) {
                    ForEach(0..<4, id: \.self) { index in
                        MPIconTile(systemImage: "book", tone: .lav, size: MPSize.iconTile).mpArrival(index, .shelf)
                    }
                }
                HStack(spacing: MP.S.x3) {
                    ForEach(0..<4, id: \.self) { index in
                        MPIconTile(systemImage: "checkmark", tone: .mint, size: MPSize.iconTile).mpArrival(index, .stamp)
                    }
                }
            }
            .id(shelfRun)
            MPButton(title: "Yeniden diz", kind: .secondary, fullWidth: true) { shelfRun += 1 }
        }
    }

    private var touch: some View {
        MPCatalogSample(title: "Ragi'ye dokun", note: "Sıra: sıçrama, takla, gıdıklanma. Uyuyan Ragi uyanmaz.") {
            HStack(alignment: .bottom, spacing: MP.S.x6) {
                MascotTouch(mascot: .cheer, width: 150)
                MascotTouch(mascot: .sleeping, width: 110)
            }
            .padding(.top, MP.S.x10)
            .frame(maxWidth: .infinity)
        }
    }

    private var papers: some View {
        MPCatalogSample(title: "Moda göre kâğıt", note: "Macera / öğrenme / uyku / modsuz") {
            VStack(spacing: MP.S.x3) {
                ZStack {
                    if paperRun > 0 { PaperBurst(kind: paper).id(paperRun) }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 320)
                .clipped()
                ForEach(PaperKind.allCases, id: \.self) { kind in
                    MPButton(title: kind.rawValue, kind: .secondary, fullWidth: true) {
                        paper = kind
                        paperRun += 1
                        onAction("Kâğıt: \(kind.rawValue)")
                    }
                }
            }
        }
    }

    private var seal: some View {
        MPCatalogSample(title: "Rozet mührü", note: "Masal sonundaki tam ekran an. Oynarken dokunmak sona atlar.") {
            MPButton(title: "Oynat", fullWidth: true) { showsSeal = true }
                .fullScreenCover(isPresented: $showsSeal) {
                    MPAwardMoment(badges: Array(MPBadgeCatalog.all.prefix(1)), levels: [], theme: .cream,
                                  isCurrent: true) {
                        showsSeal = false
                        onAction("Rozet anı bitti")
                    }
                }
        }
    }
}
#endif
