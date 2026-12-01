import Foundation

/// Checks the authored and rendered draft on the ordinary selection path.
enum StoryDraftQuality {
    static func defect(
        in draft: ComposedStory,
        blueprint: CatalogBlueprint,
        intent: OfflineStoryIntent,
        catalog: ContentCatalog
    ) -> String? {
        if let band = intent.ageBand, blueprint.ageRange != band {
            return "age band"
        }
        if let mode = intent.mode, catalog.modeProfile(mode)?.admits(blueprint) != true {
            return "story mode"
        }
        guard draft.isClean,
              draft.pages.count == blueprint.pageCount,
              draft.pages.allSatisfy({ !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            return "incomplete rendering"
        }
        let validation = BeatSequenceValidator().validate(
            blueprint.beatSlots,
            conflictMechanism: blueprint.family?.conflict,
            intensityCeiling: blueprint.arc.intensityCeiling(for: blueprint.ageRange),
            arc: blueprint.arc)
        if let issue = validation.fatalIssues.first { return issue.code }

        // A learning fact can only come from the approved catalog record
        // attached to the subject of this draft. Some learning stories
        // teach through what happens and carry no additional fact.
        if intent.mode == .learning, let fact = draft.fact,
           !fact.isApproved || !fact.suits(band: blueprint.ageRange) {
            return "learning fact"
        }
        return nil
    }
}
