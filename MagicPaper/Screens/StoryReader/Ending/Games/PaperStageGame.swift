import Foundation

/// Kâğıt sahne: çocuk yeri seçer, kâğıttan parçaları dizer, üç soruyla masalı kendisi
/// anlatır. Yanlışı yok. Ses kaydedilmez.
struct PaperStageGame: Equatable {
    struct Piece: Equatable, Identifiable {
        /// Arkadaşta kısa adı, eşyada paketteki dosyanın adı.
        let id: String
        let name: String
        let isFriend: Bool
    }

    /// Sahnenin sınırları; parça bunun dışına bırakılırsa tepsiye döner.
    static let stage = CGRect(x: 7, y: 80, width: 268, height: 241)
    static let questions = 3

    static let usualPlaces = ["setting_forest_001", "setting_meadow_001", "setting_moon_surface_001",
                              "setting_snowy_valley_001", "setting_castle_001"]
    /// `story_map_<yer>` resmi olan yerler.
    static let drawnPlaces: Set<String> = Set([
        "arched_bazaar", "beach", "blue_curtain_room", "bridge", "castle", "cave", "clock_square", "cloud_harbor",
        "cloud_kingdom", "cloud_mountain", "coral_sea", "festival_meadow", "forest", "garden", "island", "market",
        "meadow", "moon_shore", "moon_surface", "moon_window_room", "mountain", "night_garden", "old_castle",
        "old_orchard", "open_theatre", "red_roof_town", "river", "silver_dome", "snowy_valley", "space_station",
        "stone_museum", "underwater_reef", "village", "village_green", "windmill_road"
    ].map { "setting_\($0)_001" })

    static let friends = [Piece(id: "tarcin", name: "Tarçın", isFriend: true),
                          Piece(id: "yildiz", name: "Yıldız", isFriend: true),
                          Piece(id: "bogurtlen", name: "Böğürtlen", isFriend: true),
                          Piece(id: "kestane", name: "Kestane", isFriend: true),
                          Piece(id: "simit", name: "Simit", isFriend: true)]
    static let things = [("paper-kite-r1", "Uçurtma"), ("old-lantern-r1", "Fener"), ("red-ball-r1", "Kırmızı top"),
                         ("brass-compass-r1", "Pusula"), ("music-box-r1", "Müzik kutusu"), ("golden-key-r1", "Anahtar"),
                         ("torn-map-r5", "Harita"), ("sea-shell-r1", "Deniz kabuğu"), ("silver-bell-r1", "Gümüş zil"),
                         ("magnifying-glass-r1", "Büyüteç"), ("star-stone-r1", "Yıldız taşı"), ("wooden-flute-r1", "Flüt")]
        .map { Piece(id: "mp-story-spot-\($0.0)", name: $0.1, isFriend: false) }

    /// Beş yer; masalın kendi yerinin resmi varsa ilk odur.
    let places: [String]
    /// Beş arkadaş ve altı eşya; tekrar okumada eşyalar değişir.
    let pieces: [Piece]
    private(set) var place = 0
    private(set) var onStage: [String: CGPoint] = [:]
    /// `nil`: diziyor; 0...2: anlatıyor; 3: bitti.
    private(set) var question: Int?

    init(settingID: String?, seed: Int) {
        // Kataloğun iki kaydı aynı Fısıldayan Orman'ı anlatır (`StoryMapView`).
        let own = settingID == "setting_whispering_forest_001" ? "setting_forest_001" : settingID
        if let own, Self.drawnPlaces.contains(own) {
            places = Array(([own] + Self.usualPlaces.filter { $0 != own }).prefix(5))
        } else {
            places = Self.usualPlaces
        }
        let count = Self.things.count, first = (seed % count + count) % count
        pieces = Self.friends + (0..<6).map { Self.things[(first * 5 + $0) % count] }
    }

    var isDone: Bool { question == Self.questions }
    var isTelling: Bool { question != nil }

    mutating func choosePlace(_ index: Int) {
        guard !isTelling, places.indices.contains(index) else { return }
        place = index
    }

    /// `nil`: dokunuldu, en boş yere konur. Sahnenin dışına bırakılan parça tepsiye döner.
    mutating func put(_ id: String, at point: CGPoint?) {
        guard !isTelling, let piece = pieces.first(where: { $0.id == id }) else { return }
        guard let point else {
            onStage[id] = freeSpot(for: piece)
            return
        }
        // Parmak parçanın ayağının biraz üstünde olur; alt kenarda küçük bir pay var.
        guard Self.stage.insetBy(dx: 4, dy: 0).contains(CGPoint(x: point.x, y: point.y - 26)) else { return takeBack(id) }
        onStage[id] = CGPoint(x: min(248, max(34, point.x)), y: min(314, max(150, point.y)))
    }

    mutating func takeBack(_ id: String) {
        if !isTelling { onStage[id] = nil }
    }

    mutating func tell() {
        if !onStage.isEmpty, question == nil { question = 0 }
    }

    mutating func next() {
        if let now = question, now < Self.questions { question = now + 1 }
    }

    private func freeSpot(for piece: Piece) -> CGPoint {
        let spots: [(Double, Double)] = piece.isFriend
            ? [(92, 292), (204, 288), (148, 270), (44, 268), (244, 266)]
            : [(148, 314), (40, 312), (246, 312), (196, 314), (92, 314), (120, 306)]
        func room(_ spot: (Double, Double)) -> Double {
            onStage.filter { $0.key != piece.id }.values
                .map { hypot($0.x - spot.0, ($0.y - spot.1) * 1.6) }.min() ?? 999
        }
        // Eşit yerlerde ilk sıradaki kazanır.
        var best = spots[0]
        for spot in spots.dropFirst() where room(spot) > room(best) + 1 { best = spot }
        return CGPoint(x: best.0, y: best.1)
    }
}
