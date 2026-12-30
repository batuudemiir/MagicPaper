import SwiftUI

/// Masal arama (karar: 30 Aralık 2026, Batuhan: "make simple"): yaz, bul. Harf yazdıkça bulunan
/// kapaklar gelir; masal çıkmazsa Ragi söyler ve bütün masallara götürür.
struct ClassicSearchView: View {
    @Binding var path: [GunlukRoute]

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var library = ClassicsLibrary.shared
    @State private var query = ""
    @FocusState private var isFocused: Bool

    private var isEmpty: Bool { query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        let found = isEmpty ? [] : library.catalog.search(query)
        KidPlainPage(title: "Masal ara", bottomPadding: GunlukLayout.bottomClearance,
                     column: PageWidth.shelfColumn, onBack: close) {
            SearchField(query: $query, isFocused: $isFocused)
                .frame(maxWidth: PageWidth.textColumn)
            if !found.isEmpty {
                BookGrid(items: found)
            } else if !isEmpty {
                VStack(spacing: MPSpacing.md) {
                    MascotTouch(mascot: .surprised, width: 150)
                    HillWords(title: "Bu adla masal yok") {
                        HillMainButton(title: "Bütün masallara bak") {
                            app.router.searchReturnsHome = false
                            path = [.shelf(nil)]
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .transition(.opacity)
            }
        }
        .animation(MP.M.gated(MP.M.Hill.settle), value: found.map(\.id))
        .scrollDismissesKeyboard(.immediately)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            guard query.isEmpty else { return }
            Task { @MainActor in isFocused = true }
        }
    }

    private func close() {
        if app.router.searchReturnsHome {
            app.router.searchReturnsHome = false
            path.removeAll()
            app.router.tab = .home
        } else if !path.isEmpty {
            path.removeLast()
        }
    }
}

private struct SearchField: View {
    @Binding var query: String
    var isFocused: FocusState<Bool>.Binding
    private let ink = HomeInk.day

    var body: some View {
        HStack(spacing: MPSpacing.md) {
            MPIcon("magnifyingglass", size: MP.G.md, weight: .semibold).foregroundStyle(ink.action)
                .accessibilityHidden(true)
            TextField("Masal ara", text: $query, prompt: Text("Bir masal adı yaz").foregroundStyle(ink.muted))
                .mpText(.cardTitle)
                .foregroundStyle(ink.title)
                .tint(ink.action)
                .focused(isFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .accessibilityLabel("Masal ara")
            if !query.isEmpty {
                Button { query = "" } label: {
                    MPIcon("xmark", size: MP.G.sm, weight: .bold).foregroundStyle(ink.muted)
                        .frame(width: MP.S.tapMin, height: MP.S.tapMin)
                        .contentShape(Rectangle())
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel("Aramayı temizle")
            }
        }
        .padding(.leading, MPSpacing.lg)
        .padding(.trailing, MPSpacing.xs)
        .frame(minHeight: MPSize.inputHeight)
        .mpKidSurface(ink.card, edge: ink.cardEdge, radius: MPRadius.input)
    }
}
