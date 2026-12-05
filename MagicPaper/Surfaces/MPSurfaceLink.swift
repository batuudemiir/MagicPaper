import Foundation

/// Widget, Live Activity ve Siri'nin uygulamada açtığı yerler (FAZ 19).
///
/// Hepsi çocuk alanında açılır; hiçbiri ebeveyn kapısının arkasındaki bir
/// yüzeye götürmez. Aile daveti (`magicpaper://invite/…`) ayrı ve
/// `FamilyInviteCode`'da.
enum MPSurfaceLink: Equatable, CaseIterable, Sendable {
    /// "Bu akşamın masalı": `MPTonight`'ın o an seçtiği masal.
    case tonight
    /// 18 · Seri masal.
    case series
    /// 26 · Uyku modu.
    case sleep

    case resumeBook(UUID, MPTonight.BookSource?)
    case recommendedBook(UUID, MPTonight.BookSource?)

    static let allCases: [Self] = [.tonight, .series, .sleep]
    static let scheme = "magicpaper"

    var url: URL {
        switch self {
        case .tonight: return URL(string: "\(Self.scheme)://tonight")!
        case .series: return URL(string: "\(Self.scheme)://series")!
        case .sleep: return URL(string: "\(Self.scheme)://sleep")!
        case .recommendedBook(let id, let source):
            return URL(string: "\(Self.scheme)://recommendation/\(source?.rawValue ?? "personal")/\(id.uuidString)")!
        case .resumeBook(let id, let source):
            return URL(string: "\(Self.scheme)://resume/\(source?.rawValue ?? "personal")/\(id.uuidString)")!
        }
    }

    init?(url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        if url.host == "resume" || url.host == "recommendation" {
            let parts = url.pathComponents
            guard parts.count == 3, let id = UUID(uuidString: parts[2]) else { return nil }
            let source = MPTonight.BookSource(rawValue: parts[1])
            guard source != nil || parts[1] == "personal" else { return nil }
            self = url.host == "resume" ? .resumeBook(id, source) : .recommendedBook(id, source)
            return
        }
        guard url.path.isEmpty || url.path == "/",
              let link = Self.allCases.first(where: { $0.url.host == url.host }) else { return nil }
        self = link
    }
}
