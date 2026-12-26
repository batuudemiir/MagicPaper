import SwiftUI

/// Masal arkadaşlarının yüzlerinden seçilen profil resmi. Ragi marka maskotudur.
struct ProfileAvatar: Identifiable, Hashable {
    let id: String
    let name: String
    let character: Character
    let tone: MPWorldTone

    var asset: String { "Avatars/\(id)" }

    enum Character: String, CaseIterable, Identifiable {
        case tarcin, kestane, yildiz, simit, bogurtlen
        var id: String { rawValue }
        var title: String {
            switch self {
            case .tarcin: "Tarçın"
            case .kestane: "Kestane"
            case .yildiz: "Yıldız"
            case .simit: "Simit"
            case .bogurtlen: "Böğürtlen"
            }
        }
    }

    static let defaultAvatar = ProfileAvatar(id: "tarcin-portrait", name: "Tarçın portresi", character: .tarcin, tone: .mint)

    static let all: [ProfileAvatar] = [
        defaultAvatar,
        .init(id: "tarcin-standing", name: "Tarçın", character: .tarcin, tone: .mint),
        .init(id: "tarcin-sitting", name: "Meraklı Tarçın", character: .tarcin, tone: .sky),
        .init(id: "tarcin-resting", name: "Mutlu Tarçın", character: .tarcin, tone: .lav),
        .init(id: "kestane-portrait", name: "Kestane portresi", character: .kestane, tone: .yellow),
        .init(id: "kestane-neutral", name: "Kestane", character: .kestane, tone: .mint),
        .init(id: "kestane-looking", name: "Meraklı Kestane", character: .kestane, tone: .sky),
        .init(id: "kestane-waiting", name: "Mutlu Kestane", character: .kestane, tone: .lav),
        .init(id: "yildiz-portrait", name: "Yıldız portresi", character: .yildiz, tone: .lav),
        .init(id: "yildiz-standing", name: "Yıldız", character: .yildiz, tone: .mint),
        .init(id: "yildiz-sitting", name: "Meraklı Yıldız", character: .yildiz, tone: .sky),
        .init(id: "yildiz-resting", name: "Mutlu Yıldız", character: .yildiz, tone: .lav),
        .init(id: "simit-portrait", name: "Simit portresi", character: .simit, tone: .peach),
        .init(id: "simit-standing", name: "Simit", character: .simit, tone: .mint),
        .init(id: "simit-sitting", name: "Meraklı Simit", character: .simit, tone: .sky),
        .init(id: "simit-resting", name: "Mutlu Simit", character: .simit, tone: .lav),
        .init(id: "bogurtlen-portrait", name: "Böğürtlen portresi", character: .bogurtlen, tone: .pink),
        .init(id: "bogurtlen-standing", name: "Böğürtlen", character: .bogurtlen, tone: .mint),
        .init(id: "bogurtlen-sitting", name: "Meraklı Böğürtlen", character: .bogurtlen, tone: .sky),
        .init(id: "bogurtlen-resting", name: "Mutlu Böğürtlen", character: .bogurtlen, tone: .lav)
    ]

    static func named(_ id: String?) -> ProfileAvatar? {
        guard let id else { return nil }
        return all.first { $0.id == id }
    }

    static func of(_ character: Character) -> [ProfileAvatar] { all.filter { $0.character == character } }
}

/// Seçilmiş masal arkadaşı veya varsayılan Tarçın portresi.
struct ProfilePhoto: View {
    let avatarID: String?
    var size: CGFloat

    var body: some View {
        ProfileAvatarFace(avatar: ProfileAvatar.named(avatarID) ?? ProfileAvatar.defaultAvatar, circle: true)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Avatarın yüzü: renkli zeminde kırpılmış resim. Süs; etiketi çağırandan.
struct ProfileAvatarFace: View {
    let avatar: ProfileAvatar
    var circle: Bool = false

    var body: some View {
        Image(avatar.asset)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .background(avatar.tone.soft)
            .clipShape(circle ? AnyShape(Circle())
                              : AnyShape(RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous)))
            .accessibilityHidden(true)
    }
}
