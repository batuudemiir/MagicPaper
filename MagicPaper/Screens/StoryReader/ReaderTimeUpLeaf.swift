import SwiftUI

/// Bugünün okuma vakti dolduğunda gelen yaprak.
///
/// Kapanış yaprağının (`StoryEndingLeaf`) kardeşi ve kasıtlı olarak ona
/// benziyor: aynı tepe, aynı kitap, daha sessiz. Ama iki şeyi
/// söylemek zorunda ve kapanış yaprağı bunları söylemez — masal **bitmedi**,
/// ve kalınan yer kayıtlı.
///
/// §16'nın tersi burada da geçerli: bir çocuğa "süren doldu" demek bir ceza
/// gibi okunabilir, bu yüzden metin kaybedilen bir şeyden değil yarın devam
/// edecek bir şeyden bahsediyor. Suçlayan bir dil ("çok okudun") ya da bir
/// sayaç ("30/30 dk") yok: sayı ebeveynin bilgisi, çocuğun değil.
///
/// 23 Aralık 2026 (Batuhan, tepe dünyası): okunan sayfa kitaba çekilir, araya kumaş
/// bir ayraç iner, kitap üstüne kapanır; ayracın ucu dışarıda kalır. Kutlama yok:
/// tek ses sayfanınki, titreşim yok.
struct ReaderTimeUpLeaf: View {

    let theme: MP.ReadTheme
    let cast: EndingCast
    /// Okunan sayfa; kapakta ya da ithafta dolduysa yok.
    var page: StoryPageView?
    var readerSafeTop: CGFloat = 0
    /// Ebeveyn kapısının arkasında "15 dakika daha" (24 Aralık 2026).
    let onMoreTime: () -> Void
    let onClose: () -> Void

    @StateObject private var player = EndingPlayer(.timeUp)
    @Environment(\.locale) private var interfaceLocale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    var body: some View {
        // İki düğme var: tepe biraz yukarıda, cümle düğmenin üstünde kesilmesin.
        EndingShow(player: player, cast: cast, page: page, theme: theme, readerSafeTop: readerSafeTop, top: 0.56) { geometry, safe in
            EndingPanel(top: geometry.highTop, safe: safe) {
                EndingTitle(text: MPAppLanguage.interfaceText("Bugünlük bu kadar", locale: interfaceLocale),
                            shown: player.step >= 1)
                Text("Masal kaldığı yerde bekliyor. Yarın devam ederiz.")
                    .mpText(.body)
                    .foregroundStyle(MP.ReadTheme.cream.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(player.step >= 2 ? 1 : 0)
            } action: {
                VStack(spacing: MPSpacing.xs) {
                    MPButton(title: "Tamam", size: .hero, fullWidth: true, action: onClose)
                    MPButton(title: "Büyükler için: \(MPExtraTime.step) dakika daha", kind: .ghost, fullWidth: true,
                             action: onMoreTime)
                }
                .opacity(player.step >= 3 ? 1 : 0)
                .disabled(player.step < 3)
            }
        }
        // Arkadaki sayfa hâlâ ekranda duruyor; dokunuşun oraya geçmemesi
        // gerekiyor, yoksa kapanmış bir okuma sayfa çevirmeye devam eder.
        .contentShape(Rectangle())
        .onTapGesture { player.skip() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Bugünün okuma vakti doldu")
        .task { play() }
        .onDisappear { player.stop() }
    }

    private func play() {
        let beat = MP.M.EndingTimeUpBeat.self
        player.play(.timeUp, rolls: false, animated: !reduceMotion && !holdsStill, cues: [
            .init(at: beat.pull) { [player] in player.pull = Date(); MPSound.play(.page) },
            .init(at: beat.title, step: 1), .init(at: beat.detail, step: 2), .init(at: beat.button, step: 3)
        ])
    }
}
