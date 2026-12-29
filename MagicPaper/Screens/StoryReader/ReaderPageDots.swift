import SwiftUI

/// Tam sayfa resmin altındaki sayfa noktaları (karar: 27 Aralık 2026, Batuhan).
///
/// Tepe resmin üçte birini örterdi; burada yalnızca kitabın neresinde olunduğu kalır.
/// Yerler tepenin taşlarıyla aynıdır (`ReaderPath`): noktaya dokunmak götürür, sürüklemek
/// önizleme açar, VoiceOver'da yukarı ve aşağı kaydırma sayfa değiştirir.
struct ReaderPageDots: View {
    let theme: MP.ReadTheme
    let path: ReaderPath
    let page: Int
    /// Noktalardan başka sayfaya gidilince ayrılınan yer.
    let flagPage: Int?
    let pageLabel: String
    @Binding var drag: ReaderDrag?
    let onSeek: (Int) -> Void
    let onDragging: (Bool) -> Void

    private var shown: Int { drag?.page ?? page }
    private var width: CGFloat { path.x(path.count - 1) - path.x(0) + MP.S.x7 }

    var body: some View {
        let colors = MP.C.Trail.of(theme)
        ZStack {
            Capsule().fill(colors.faceEdge).offset(y: MP.E.width)
            Capsule().fill(colors.face)
            ForEach(0..<path.count, id: \.self) { index in
                Circle()
                    .fill(color(index))
                    .frame(width: diameter(index), height: diameter(index))
                    .offset(x: path.x(index) - path.size.width / 2)
            }
        }
        .frame(width: width, height: MP.S.x6)
        .animation(MP.M.gated(MP.M.spring), value: shown)
        .frame(width: width + MP.S.x4, height: MP.S.tapMin)
        .contentShape(Rectangle())
        .onTapGesture(coordinateSpace: .named(ReaderHill.space)) { point in
            let target = path.page(at: point.x)
            guard target != page else { return }
            MPHaptics.selection()
            onSeek(target)
        }
        .mpGesture(dragGesture) {
            guard let drag, !drag.released else { return }
            self.drag = nil
            onDragging(false)
        }
        .accessibilityElement()
        .accessibilityIdentifier("reader.path")
        .accessibilityLabel("Sayfa")
        .accessibilityValue(pageLabel)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if page + 1 < path.count { onSeek(page + 1) }
            case .decrement: if page > 0 { onSeek(page - 1) }
            @unknown default: break
            }
        }
        .position(x: path.size.width / 2, y: path.nextButton.y)
        .frame(width: path.size.width, height: path.size.height, alignment: .topLeading)
        .coordinateSpace(.named(ReaderHill.space))
        .onChange(of: page) { drag = nil }
    }

    private func color(_ index: Int) -> Color {
        if index == flagPage { return MP.C.Trail.flag }
        return index == shown ? theme.highlight : theme.muted.opacity(index < shown ? 0.8 : 0.4)
    }

    private func diameter(_ index: Int) -> CGFloat {
        let full = min(12, max(4, path.spacing * 0.6))
        return index == shown ? full : full * 0.6
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .named(ReaderHill.space))
            .onChanged { value in
                if drag == nil || drag?.released == true { onDragging(true) }
                let x = path.onPath(value.location.x)
                let over = path.page(at: x)
                if let drag, drag.page != over { MPHaptics.selection() }
                drag = ReaderDrag(x: x, page: over)
            }
            .onEnded { _ in
                guard let last = drag else { return }
                if last.page == page {
                    drag = nil
                } else {
                    drag?.released = true
                    onSeek(last.page)
                }
                onDragging(false)
            }
    }
}
