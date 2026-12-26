import SwiftUI

// MARK: - MPSheet

/// Sistem sheet'inin içerik düzeni: başlık ve Kapat, kayan içerik, alt düğme
/// (karar: 7 Kasım 2026). Sunumu, tutamağı ve karartmayı sistem yapar (`mpSheet`);
/// kendi katmanımız yok. `onClose` verilmezse zorunlu seçim içerir, aşağı çekilmez.
struct MPSheet<Content: View, Footer: View>: View {
    var title: String? = nil
    var onClose: (() -> Void)? = nil
    /// Ebeveyn alanında açılan pencere ebeveyn zeminini alır (`mpSheet(area:)`).
    var area: MPArea = .kid
    /// Boy; verilmezse çocuk alanında yarım, ebeveyn alanında tam.
    var height: MPSheetHeight? = nil
    /// Pencere başlık, içerik ve düğmelerin toplam boyu kadar açılır; `height`
    /// yerine geçer. Ekrana sığmazsa içerik kayar.
    var fitsContent = false
    @ViewBuilder var content: () -> Content
    @ViewBuilder var footer: () -> Footer

    @State private var headerHeight: CGFloat = 0
    @State private var contentHeight: CGFloat = 0
    @State private var footerHeight: CGFloat = 0

    /// Bir parça ölçülmeden 0 (yarım sayfa): pencere iki kez boy değiştirmesin.
    private var fittedHeight: CGFloat {
        guard headerHeight > 0, contentHeight > 0, footerHeight > 0 else { return 0 }
        return headerHeight + contentHeight + footerHeight
    }

    private var resolvedHeight: MPSheetHeight {
        if fitsContent { return .fitted(fittedHeight) }
        return height ?? (area == .parent ? .full : .half)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: MP.S.x3) {
                if let title {
                    Text(title).font(MP.F.displaySM()).foregroundStyle(MP.C.textTitle)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: 0)
                if let onClose {
                    MPCircleButton(systemImage: "xmark", accessibilityLabel: "Kapat", action: onClose)
                }
            }
            .padding(.top, MP.S.x5)
            .padding(.horizontal, MP.S.screenGutter)
            .padding(.bottom, MP.S.x2)
            .mpMeasureHeight($headerHeight)

            ScrollView {
                content()
                    .padding(.horizontal, MP.S.screenGutter)
                    .padding(.bottom, MP.S.x5)
                    .padding(.top, MP.S.x1)
                    .mpMeasureHeight($contentHeight)
            }

            footer()
                .padding(.horizontal, MP.S.screenGutter)
                .padding(.bottom, MP.S.x3)
                .fixedSize(horizontal: false, vertical: true)
                .mpMeasureHeight($footerHeight)
        }
        .interactiveDismissDisabled(onClose == nil)
        .mpSheet(resolvedHeight, area: area)
    }
}

extension MPSheet where Footer == EmptyView {
    init(title: String? = nil, onClose: (() -> Void)? = nil, area: MPArea = .kid,
         height: MPSheetHeight? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.init(title: title, onClose: onClose, area: area, height: height, content: content) { EmptyView() }
    }
}
