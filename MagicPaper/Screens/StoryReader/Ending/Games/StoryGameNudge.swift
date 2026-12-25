/// Bekleyen çocuğa yardımın sırası: önce parça sallanır, sonra arkadaş söyler, en son iş
/// kendiliğinden olur. Kimse takılı kalmaz, kimseye "yanlış" denmez.
enum StoryGameNudge: Equatable {
    case none, wiggle, say, help

    /// `idle`: son dokunuştan beri geçen saniye. `helps`: iş kendiliğinden olabilir mi.
    static func after(_ idle: Double, helps: Bool) -> StoryGameNudge {
        if idle < 8 { return .none }
        if idle < 16 { return .wiggle }
        return idle < 24 || !helps ? .say : .help
    }
}
