import StoryEngine

/// A child who has already read every world line, so pages fall back to lines written
/// for any setting. Older art rules (version 1 and the whole-book pilot) know only those.
enum ReadWorldLines {
    static func recent(in catalog: ContentCatalog) -> [RecentContent] {
        let lines = catalog.templates.flatMap(\.variants).filter { !$0.settingTags.isEmpty }
        return [RecentContent(variantIDs: Set(lines.map(\.id)))]
    }
}
