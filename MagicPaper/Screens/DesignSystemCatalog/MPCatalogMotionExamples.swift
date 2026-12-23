#if DEBUG
import SwiftUI

/// Hareket setinin canlı sayfası (`docs/HAREKET_SETI.md`): gerçek bileşenler,
/// tekrar oynatılabilir. Ses ve titreşim cihazın ayarına uyar.
struct MPCatalogMotionExamples: View {
    let onAction: (String) -> Void

    @State private var paper: PaperKind = .adventure
    @State private var paperRun = 0
    @State private var showsSeal = false
    @State private var rareMoment: RareMoment?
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
            rare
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
        MPCatalogSample(title: "Sırayla geliş", note: "Yükselen karolar ve basılan damgalar (`mpArrival`).") {
            VStack(spacing: MP.S.x4) {
                HStack(spacing: MP.S.x3) {
                    ForEach(0..<4, id: \.self) { index in
                        MPIconTile(systemImage: "book", tone: .lav, size: MPSize.iconTile).mpArrival(index)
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
        MPCatalogSample(title: "Rozet anı", note: "Masal sonunda tepeye inen rozet. Oynarken dokunmak sona atlar.") {
            MPButton(title: "Oynat", fullWidth: true) { showsSeal = true }
                .fullScreenCover(isPresented: $showsSeal) {
                    EndingBigMomentSample(moment: .awards(badges: Array(MPBadgeCatalog.all.prefix(1)), level: nil),
                                          cast: Self.cast) {
                        showsSeal = false
                        onAction("Rozet anı bitti")
                    }
                }
        }
    }

    private var rare: some View {
        MPCatalogSample(title: "Nadir büyük anlar", note: "Ellinci masal, biten seri ve yıldız katı; en çok 4,7 sn.") {
            VStack(spacing: MP.S.x3) {
                MPButton(title: "Ellinci masal", kind: .secondary, fullWidth: true) { rareMoment = .fifty }
                MPButton(title: "Beş kitap tek cilt", kind: .secondary, fullWidth: true) { rareMoment = .series }
                MPButton(title: "Yıldız katı", kind: .secondary, fullWidth: true) { rareMoment = .level }
            }
            .fullScreenCover(item: $rareMoment) { moment in
                switch moment {
                case .fifty:
                    EndingBigMomentSample(moment: .milestone(.fiftieth(covers: Self.covers)), cast: Self.cast) { rareMoment = nil }
                case .series:
                    EndingBigMomentSample(moment: .milestone(.series(title: "Kayıp Fener", covers: Self.covers)),
                                          cast: Self.cast) { rareMoment = nil }
                case .level:
                    EndingBigMomentSample(moment: .awards(badges: [], level: MPStarLevel.all.first), cast: Self.cast) { rareMoment = nil }
                }
            }
        }
    }

    private static let cast = EndingCast(hero: .friend(.kestane), mode: .adventure, childName: "Ela")

    private static let covers: [MPBookCover.Art] = [MPWorldTone.peach, .sky, .mint, .lav, .yellow].map {
        .title("Kayıp Fener", tone: $0, modeSymbol: nil, worldSymbol: "book")
    }
}

private enum RareMoment: String, Identifiable {
    case fifty, series, level
    var id: String { rawValue }
}
#endif
