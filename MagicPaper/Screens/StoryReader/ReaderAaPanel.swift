import SwiftUI

/// Küçük Aa paneli (25 Aralık 2026): yazı boyutu, beş kâğıt ve dinlerken kendi
/// çevrilen sayfa. Canlı sayfanın üstünde durur, önizleme gerekmez. Satır aralığı,
/// kâğıt dokusu, kolay okuma ve sesler "Büyükler için"dedir.
struct ReaderAaPanel: View {
    let theme: MP.ReadTheme
    /// Bu masal sesli okunabiliyor: "kendi çevrilsin" satırı ancak o zaman.
    var listens: Bool = true
    /// Seçilen kâğıt ve parmağın ekrandaki yeri.
    let onPaper: (MP.ReadTheme, CGPoint) -> Void
    let onClose: () -> Void

    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore
    @Environment(\.locale) private var interfaceLocale
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var contentHeight: CGFloat = 0

    private let sizes = MP.ReadSize.allCases
    private var colors: MP.C.Trail { .of(theme) }

    var body: some View {
        ScrollView(.vertical) {
            content.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        // Yükseklik içerik kadar; en büyük yazıda ya da yatayda kaydırılır.
        .frame(maxHeight: contentHeight > 0 ? contentHeight : nil)
        .frame(maxWidth: 560)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: MPRadius.hero, topTrailingRadius: MPRadius.hero, style: .continuous)
                .fill(colors.face)
                .background {
                    UnevenRoundedRectangle(topLeadingRadius: MPRadius.hero, topTrailingRadius: MPRadius.hero, style: .continuous)
                        .fill(colors.faceEdge).offset(y: -MP.E.width)
                }
                .ignoresSafeArea(edges: .bottom)
        }
        .environment(\.colorScheme, theme.isDark ? .dark : .light)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onClose)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: MPSpacing.lg) {
            HStack {
                Text("Okuma ayarları").mpText(.cardTitle).foregroundStyle(theme.foreground)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: MP.S.x2)
                Button(action: onClose) {
                    MPIcon("checkmark", size: MP.G.md, weight: .heavy)
                        .foregroundStyle(theme.highlight)
                        .frame(width: MP.S.tapMin, height: MP.S.tapMin)
                        .contentShape(Rectangle())
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel("Kapat")
            }
            sizeRow
            papers
            if settings.autoNight && MPBedtime.isBedtime(settings: settings) {
                Text("Şu an uyku saati: kâğıt Gece.")
                    .mpText(.footnote).foregroundStyle(theme.muted)
            }
            if listens {
                Toggle(isOn: $settings.autoTurn) {
                    Text("Dinlerken sayfa kendi çevrilsin").mpText(.supporting).fontWeight(.heavy)
                        .foregroundStyle(theme.foreground)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .toggleStyle(MPSwitchStyle())
                .frame(minHeight: MP.S.tapMin)
            }
        }
        .padding(.horizontal, MPSpacing.screenH)
        .padding(.top, MPSpacing.md)
        .padding(.bottom, MPSpacing.lg)
    }

    // MARK: - Boyut

    /// Dört duraklı sürgü: iki ucunda küçük ve büyük "A".
    private var sizeRow: some View {
        HStack(spacing: MPSpacing.md) {
            Text(verbatim: "A").font(MP.F.labelMD(.heavy)).foregroundStyle(theme.foreground).accessibilityHidden(true)
            Slider(value: Binding(
                get: { Double(sizes.firstIndex(of: app.readSize) ?? 1) },
                set: { value in
                    let size = sizes[min(sizes.count - 1, max(0, Int(value.rounded())))]
                    guard size != app.readSize else { return }
                    MPHaptics.selection()
                    app.readSize = size
                    settings.readSize = size
                    settings.readSizeChosen = true
                }), in: 0...Double(sizes.count - 1), step: 1)
                .tint(theme.highlight)
                .accessibilityLabel("Yazı boyutu")
                .accessibilityValue(LocalizedStringKey(app.readSize.rawValue))
            Text(verbatim: "A").font(MP.F.displayHeavy(26)).foregroundStyle(theme.foreground).accessibilityHidden(true)
        }
        .frame(minHeight: MP.S.tapMin)
    }

    // MARK: - Kâğıt

    /// Beş kâğıt. Seçili olan çerçeveli, işaretli ve adı kalın: seçim yalnızca
    /// renkle verilmez.
    private var papers: some View {
        LazyVGrid(columns: typeSize.isAccessibilitySize
                  ? [GridItem(.adaptive(minimum: MP.S.x10 * 2), spacing: MP.S.x2)]
                  : Array(repeating: GridItem(.flexible(), spacing: MP.S.x2), count: 5),
                  spacing: MPSpacing.sm) {
            ForEach(MP.ReadTheme.allCases) { paper in
                swatch(paper)
            }
        }
    }

    private func swatch(_ paper: MP.ReadTheme) -> some View {
        let on = app.readTheme == paper
        return GeometryReader { geo in
            Button {
                let frame = geo.frame(in: .global)
                onPaper(paper, CGPoint(x: frame.midX, y: frame.minY + 26))
            } label: {
                VStack(spacing: MPSpacing.xxs) {
                    Circle().fill(paper.paper)
                        .overlay(Circle().strokeBorder(on ? theme.highlight : theme.muted.opacity(0.4), lineWidth: on ? 3 : 1))
                        .overlay {
                            if on {
                                MPIcon("checkmark", size: MP.G.sm, weight: .heavy).foregroundStyle(paper.highlight)
                            } else {
                                Text(verbatim: "Aa").font(MP.F.labelMD()).foregroundStyle(paper.foreground)
                                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                            }
                        }
                        .frame(width: 52, height: 52)
                    Text(LocalizedStringKey(paper.label))
                        .font(MP.F.caption(on ? .heavy : .semibold))
                        .foregroundStyle(on ? theme.foreground : theme.muted)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle())
            .accessibilityLabel(Text(verbatim: MPAppLanguage.interfaceFormat("%@ kâğıt", locale: interfaceLocale,
                                                                             MPAppLanguage.interfaceText(paper.label, locale: interfaceLocale))))
            .accessibilityAddTraits(on ? .isSelected : [])
        }
        .frame(height: typeSize.isAccessibilitySize ? 104 : 78)
    }
}

/// Panel metni örtüyorsa sayfa gerektiği kadar kalkar.
struct ReaderAaLift: ViewModifier {
    @ObservedObject var room: ReaderPageRoom
    /// Panel açıkken görünen sayfa.
    let page: Int?
    let panelTop: CGFloat
    let safeTop: CGFloat

    func body(content: Content) -> some View {
        content.offset(y: -lift)
            .animation(MP.M.gated(MP.M.base), value: lift)
    }

    private var lift: CGFloat {
        guard panelTop > 0, let page, let text = room.text[page] else { return 0 }
        return ReaderPath.lift(textTop: text.top, textBottom: text.bottom, panelTop: panelTop,
                               topLimit: safeTop + ReaderPageLayout.topChromeClearance)
    }
}
