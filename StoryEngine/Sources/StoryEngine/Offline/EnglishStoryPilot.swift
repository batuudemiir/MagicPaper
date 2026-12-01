import Foundation
import EngineFoundation

/// A single authored story for checking the offline English writing path.
public enum EnglishStoryPilot {
    public static let companionID = ContentID("companion_fox_pilot_001")
    private static let blueprintID = ContentID("english_pilot_paper_lantern_v1")

    public enum Failure: Error {
        case missingCatalogContent
        case invalidManuscript
    }

    private struct Manuscript: Decodable {
        let title: String
        let pages: [Page]

        struct Page: Decodable {
            let text: String
            let scene: String
        }
    }

    public static func compose(catalog: ContentCatalog, childName: String, seed: String) throws -> ComposedStory {
        guard let setting = catalog.setting(ContentID("setting_forest_001")),
              let companion = catalog.companion(companionID),
              let discovery = catalog.object(ContentID("object_paper_lantern_001")) else {
            throw Failure.missingCatalogContent
        }
        guard let url = Bundle.module.url(forResource: "english_pilot_paper_lantern_v1", withExtension: "json") else {
            throw Failure.invalidManuscript
        }
        let manuscript = try JSONDecoder().decode(Manuscript.self, from: Data(contentsOf: url))
        let roles = PageRole.mvpArc
        let beats: [StoryBeat] = [
            .establishOrdinary, .noticeAnomaly, .meetCompanion, .examine,
            .firstAttempt, .insight, .cooperativeEffort, .warmClose
        ]
        guard manuscript.pages.count == roles.count,
              !manuscript.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              manuscript.pages.allSatisfy({
                  let template = $0.text.replacingOccurrences(of: "{{child}}", with: "")
                  return !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                      && !$0.scene.isEmpty
                      && !template.contains("{{") && !template.contains("}}")
              }) else {
            throw Failure.invalidManuscript
        }
        let pages = manuscript.pages.enumerated().map { index, page in
            let variant = ContentID("\(blueprintID.rawValue)_\(index + 1)")
            return ComposedPage(
                pageNumber: index + 1, role: roles[index], beats: [beats[index]], emotion: nil,
                text: page.text.replacingOccurrences(of: "{{child}}", with: childName),
                visualScene: page.scene, variantIDs: [variant], missingSlots: [],
                unrecognisedSuffixes: [], words: [])
        }
        return ComposedStory(
            title: manuscript.title, pages: pages, blueprintID: blueprintID, family: nil,
            content: BoundContent(setting: setting, companion: companion, discovery: discovery),
            fact: nil, seed: seed,
            fingerprint: StableHash.fingerprint([blueprintID.rawValue, manuscript.title, childName, seed]
                + pages.flatMap { [$0.text, $0.visualScene] }))
    }
}
