import SwiftUI

/// "Kim okuyor?"da seçilen yüz ana sayfadaki yerine uçar (hareket seti, 4. aşama).
///
/// Seçim ekranı ve ana sayfa aynı anda ekranda değil; yüz ikisinin üstünde,
/// `MainContentView`'da taşınır. Hareketi Azalt'ta uçuş yok, ekranlar solar.
@MainActor
final class ProfileFlight: ObservableObject {
    static let shared = ProfileFlight()

    struct Flight: Identifiable {
        let id = UUID()
        let name: String
        let color: Color
        let avatarID: String?
        let from: CGRect
    }

    @Published fileprivate(set) var flight: Flight?
    /// Ana sayfadaki profil resminin yeri; ana sayfa bildirir. Yayımlanmaz:
    /// kaydırırken hiçbir ekran bunun için yeniden çizilmez.
    var home: CGRect = .zero
    /// Profil sekmesindeki kimlik kartının resmi: "Profilini düzenle"de seçilen
    /// resim buraya uçar. O da yayımlanmaz.
    var card: CGRect = .zero

    func start(_ profile: UserProfile, from: CGRect) {
        home = .zero
        flight = Flight(name: profile.name, color: profile.mpColor,
                        avatarID: HeroLookStore().look(for: profile.id)?.avatar, from: from)
    }

    fileprivate func finish(_ id: UUID) {
        if flight?.id == id { flight = nil }
    }
}

struct ProfileFlightLayer: View {
    @ObservedObject private var flights = ProfileFlight.shared

    var body: some View {
        if let flight = flights.flight {
            FlyingFace(flight: flight).id(flight.id)
        }
    }
}

private struct FlyingFace: View {
    let flight: ProfileFlight.Flight

    @State private var target: CGRect?
    @State private var gone = false

    var body: some View {
        let frame = target ?? flight.from
        // Yüz büyük çizilir, küçülerek gider: yolda bulanıklaşmaz.
        GeometryReader { _ in
            ZStack {
                MPAvatar(name: flight.name, color: flight.color, size: flight.from.width)
                    .opacity(target == nil ? 1 : 0)
                ProfilePhoto(avatarID: flight.avatarID, size: flight.from.width)
                    .opacity(target == nil ? 0 : 1)
            }
            .scaleEffect(frame.width / max(flight.from.width, 1))
            .position(x: frame.midX, y: frame.midY)
            .opacity(gone ? 0 : 1)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task { await fly() }
    }

    private func fly() async {
        // Ana sayfa yerini bildirene kadar kısa bir süre beklenir.
        for _ in 0..<20 where ProfileFlight.shared.home == .zero {
            try? await Task.sleep(for: .milliseconds(30))
        }
        let home = ProfileFlight.shared.home
        if home != .zero {
            withAnimation(MP.M.spring) { target = home }
            try? await Task.sleep(for: .seconds(MP.M.faceFlight))
        }
        withAnimation(MP.M.easeOut) { gone = true }
        try? await Task.sleep(for: .seconds(0.3))
        ProfileFlight.shared.finish(flight.id)
    }
}

extension View {
    /// Görünümün ekrandaki yerini bildirir; yerleşimi değiştirmez.
    func mpGlobalFrame(_ report: @escaping (CGRect) -> Void) -> some View {
        background {
            GeometryReader { geo in
                Color.clear
                    .onAppear { report(geo.frame(in: .global)) }
                    .onChange(of: geo.frame(in: .global)) { _, frame in report(frame) }
            }
        }
    }
}
