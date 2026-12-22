#if DEBUG
import SwiftUI

/// Hareket setinin canlı sayfası (`docs/HAREKET_SETI.md`): gerçek bileşenler,
/// tekrar oynatılabilir. Ses ve titreşim cihazın ayarına uyar.
struct MPCatalogMotionExamples: View {
    let onAction: (String) -> Void

    @State private var paper: PaperKind = .adventure
    @State private var paperRun = 0
    @State private var showsSeal = false

    var body: some View {
        VStack(alignment: .leading, spacing: MP.S.x6) {
            touch
            papers
            seal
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
