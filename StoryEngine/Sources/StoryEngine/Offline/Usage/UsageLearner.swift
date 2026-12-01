import Foundation

/// One story the child has read, as the learner sees it (FAZ 14).
///
/// Ids and counts only. Who the story was for, what it said and when it was
/// read never reach the engine.
public struct StoryUsage: Sendable, Hashable {
    public let blueprintID: ContentID
    public let companionID: ContentID?
    /// Nil for a story written before modes existed; it is judged by the
    /// default rule.
    public let mode: StoryMode?
    /// How many times the child reached the last page.
    public let completions: Int
    /// The last reading stopped before the end, and the story was never
    /// finished. Whether that means anything depends on the mode.
    public let abandoned: Bool
    public let isFavorite: Bool

    public init(
        blueprintID: ContentID,
        companionID: ContentID?,
        mode: StoryMode?,
        completions: Int,
        abandoned: Bool,
        isFavorite: Bool = false
    ) {
        self.blueprintID = blueprintID
        self.companionID = companionID
        self.mode = mode
        self.completions = completions
        self.abandoned = abandoned
        self.isFavorite = isFavorite
    }
}

/// What the child's reading taught, as multipliers on selection weight.
///
/// Only keys with something learned are stored; everything else is exactly 1,
/// so a child with nothing read — and every story before FAZ 14 — gets the
/// seeded rotation the engine always used.
public struct UsageProfile: Sendable, Hashable {
    public let families: [NarrativeFamily: Double]
    public let companions: [ContentID: Double]

    public init(families: [NarrativeFamily: Double], companions: [ContentID: Double]) {
        self.families = families
        self.companions = companions
    }

    public static let neutral = UsageProfile(families: [:], companions: [:])

    public func multiplier(family: NarrativeFamily?) -> Double {
        family.flatMap { families[$0] } ?? 1
    }

    public func multiplier(companion: ContentID) -> Double {
        companions[companion] ?? 1
    }
}

/// Turns a child's reading into a `UsageProfile`. Pure and deterministic.
///
/// An explicit favorite outweighs reading behavior. Abandonment only
/// contributes after two eligible stories share the same family or companion.
public enum UsageLearner {
    public static let favoriteSignal = 2.0
    public static let rereadSignal = 1.0
    public static let completionSignal = 0.25
    public static let abandonSignal = -1.0
    /// Imagined neutral stories every key starts with.
    public static let prior = 2.0
    public static let floor = 0.6
    public static let ceiling = 1.8

    public static func profile(from stories: [StoryUsage], catalog: ContentCatalog) -> UsageProfile {
        guard !stories.isEmpty else { return .neutral }
        var familyOf: [ContentID: NarrativeFamily] = [:]
        for blueprint in catalog.blueprints + catalog.series.continuations {
            if let family = blueprint.family { familyOf[blueprint.id] = family }
        }

        var families: [NarrativeFamily: Evidence] = [:]
        var companions: [ContentID: Evidence] = [:]
        for story in stories {
            let rule = story.mode.flatMap { catalog.modeProfile($0)?.success } ?? .default
            let value = signal(story, rule: rule)
            if let family = familyOf[story.blueprintID] {
                families[family, default: Evidence()].record(value)
            }
            if let companion = story.companionID {
                companions[companion, default: Evidence()].record(value)
            }
        }
        return UsageProfile(
            families: families.compactMapValues(multiplier),
            companions: companions.compactMapValues(multiplier))
    }

    static func signal(_ story: StoryUsage, rule: ModeSuccessRule) -> Double {
        if story.isFavorite { return favoriteSignal }
        if story.completions >= 2 { return rereadSignal }
        if story.completions == 1 { return completionSignal }
        if story.abandoned && rule.abandonIsPenalty { return abandonSignal }
        return 0
    }

    private struct Evidence {
        var positive = 0.0
        var count = 0
        var abandoned = 0
        var hasFavorite = false

        mutating func record(_ value: Double) {
            if value > 0 {
                hasFavorite = hasFavorite || value == UsageLearner.favoriteSignal
                positive += value
                count += 1
            } else if value < 0 {
                abandoned += 1
            }
        }
    }

    /// Nil when nothing was learned, so the key stays out and reads as 1.
    private static func multiplier(_ tally: Evidence) -> Double? {
        let abandoned = !tally.hasFavorite && tally.abandoned >= 2 ? tally.abandoned : 0
        let sum = tally.positive + Double(abandoned) * abandonSignal
        guard sum != 0 else { return nil }
        return min(ceiling, max(floor, 1 + sum / (Double(tally.count + abandoned) + prior)))
    }
}
