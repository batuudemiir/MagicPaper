import Foundation
import CryptoKit
import StoryEngine

/// A P56 story as the app keeps it (B1, beş arkadaş B hattı).
///
/// The book is stored as written: its pages are the composed pages, its source
/// is the exact P56 payload reference. Nothing here makes a P56 story look like
/// a legacy one: the source stays `.unsupported` for the historical catalog, so
/// it is never rewritten or continued from a current catalog.
///
/// Every page keeps its P56 source chain. New V4 books may receive independently
/// reviewed app artwork; older books and engine release flags are unchanged.
enum P56StoryMapper {
    static func story(
        from composed: P56ComposedStory,
        childProfileID: UUID,
        strategy: StorySelectionStrategy?
    ) -> MagicPaper.Story {
        let pages = composed.pages.sorted { $0.number < $1.number }
        var story = MagicPaper.Story(
            title: composed.title,
            childName: composed.childName,
            childProfileID: childProfileID,
            theme: .custom,
            language: .turkish,
            status: .completed,
            pages: pages.map { page(from: $0, packageVersion: composed.sourceReference.packageVersion) },
            origin: StoryOrigin(
                seed: String(composed.seed),
                storyIdeaID: nil,
                blueprintID: composed.structureID,
                settingID: pages.first?.settingID ?? "",
                companionID: composed.companion.id,
                discoveryID: composed.discoveryID,
                fingerprint: fingerprint(ofRenderedDigests: pages.map(\.provenance.renderedSHA256)),
                catalogVersion: composed.sourceReference.packageVersion,
                contentSource: ContentSourceMetadata(p56: composed.sourceReference),
                worldID: MP.World(rawValue: composed.worldID)?.rawValue,
                modeID: StoryMode(rawValue: composed.mode.rawValue)?.rawValue,
                selectionStrategy: strategy?.rawValue,
                ageBand: AgeBandResolver.band(forAge: composed.age).description,
                p56BookID: composed.bookID
            )
        )
        story.currentProgress = nil
        return P56StoryArtBinder.bind(story, composed: composed)
    }

    static func story(
        from candidate: P56Wave1Candidate.Story,
        request: P56Request,
        childProfileID: UUID,
        strategy: StorySelectionStrategy?
    ) -> MagicPaper.Story {
        if let historical = candidate.historicalStory {
            return story(from: historical, childProfileID: childProfileID, strategy: strategy)
        }
        let source = candidate.sourceReference
        let pages = zip(candidate.pages, candidate.provenance).map { text, trace in
            storedPage(text: text, trace: trace, packageVersion: source.packageVersion)
        }
        return MagicPaper.Story(
            title: candidate.title, childName: request.name, childProfileID: childProfileID,
            theme: .custom, language: .turkish, status: .completed, pages: pages,
            origin: StoryOrigin(
                seed: String(request.seed), storyIdeaID: nil, blueprintID: candidate.structureID,
                settingID: "", companionID: candidate.companionID, discoveryID: "",
                fingerprint: fingerprint(ofRenderedDigests: candidate.provenance.map(\.renderedSHA256)),
                catalogVersion: source.packageVersion, contentSource: ContentSourceMetadata(p56: source),
                modeID: candidate.mode.rawValue, selectionStrategy: strategy?.rawValue,
                ageBand: AgeBandResolver.band(forAge: request.age).description, p56BookID: candidate.id
            )
        )
    }

    /// One page as the app keeps it: the composed text and the page's full P56
    /// source chain (Codex isteği, 25 Kasım), no art.
    static func page(from page: P56ComposedPage, packageVersion: String) -> MagicPaper.StoryPage {
        storedPage(text: page.text, trace: page.provenance, packageVersion: packageVersion)
    }

    private static func storedPage(text: String, trace: P56PageProvenance, packageVersion: String) -> MagicPaper.StoryPage {
        var stored = MagicPaper.StoryPage(id: UUID(), title: "", text: text, imagePrompt: "")
        stored.provenance = StoryPageProvenance(p56: .init(
            packageVersion: packageVersion, templateID: trace.templateID, templateSHA256: trace.templateSHA256,
            parentSourceID: trace.parentSourceID, parentSHA256: trace.parentSHA256,
            parentPointer: trace.parentPointer, renderedSHA256: trace.renderedSHA256, order: trace.order))
        return stored
    }

    /// Stable over the rendered text: the pages' rendered digests, in order.
    /// A content fingerprint, not the source identity: two books with the same
    /// text from different sources share it; `contentSource` and the page
    /// chains tell them apart.
    static func fingerprint(ofRenderedDigests digests: [String]) -> String {
        SHA256.hash(data: Data(digests.joined(separator: "|").utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
