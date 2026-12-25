import Foundation
import EngineFoundation

// MARK: - Output

/// One composed page: the prose, and everything needed to explain it.
public struct ComposedPage: Sendable, Hashable {
    public let pageNumber: Int
    public let role: PageRole
    public let beats: [StoryBeat]
    public let emotion: EmotionalState?
    public let text: String
    public let visualScene: String
    /// The variants this text came from, in order. Provenance, not decoration:
    /// when a page reads badly, this is what names the sentence to fix.
    public let variantIDs: [ContentID]
    /// Slots the text asked for and did not get. Non-empty means a defect.
    public let missingSlots: [String]
    /// Suffix spellings the Turkish renderer did not recognise.
    public let unrecognisedSuffixes: [String]
    /// Words this page teaches (FAZ 17), where they sit in `text`. Empty for
    /// a page whose lines teach none, which is every page before FAZ 17.
    public let words: [PageWord]
    /// The declared refrain this page ends with, as it appears at the end of
    /// `text`. Nil on every page of a blueprint without one.
    public var refrain: String? = nil
    public var authoredSourceFingerprint: String? = nil
    /// Metni oluşturan parçalar, kuruluş sırasıyla (20 Kasım 2026). Boş: bu
    /// alandan önce kurulan sayfa.
    public var provenance: [PageSourcePart] = []
}

/// A finished offline draft — text only. No images, no persistence, no IDs the
/// app layer owns.
public struct ComposedStory: Sendable, Hashable {
    public let title: String
    public let pages: [ComposedPage]
    public let blueprintID: ContentID
    public let family: NarrativeFamily?
    public let content: BoundContent
    /// Masala eşlik eden küratörlü olgu, varsa (30 Ekim 2026).
    ///
    /// Keşfin özelliği olduğu için masal başına **en çok bir** tane: bir
    /// masalın bir keşfi var, o keşfin de en çok bir olgusu. Kural ayrı bir
    /// denetim değil, yapının kendisi.
    ///
    /// Prozaya girmiyor, ve bu 23 Ekim'in kararı: gerçek bir çocuk kitabı
    /// "Güneş de bir yıldızdır" cümlesini anlatının içine koymaz, arkaya
    /// koyar. Masalın sesi bozulmadan, kaynağıyla birlikte kapanış
    /// yaprağında gösteriliyor.
    ///
    /// Olgu burada **onaylı ve banda uygun** olarak süzülmüş geliyor:
    /// katalogda onaysız bir olgu bütünlük hatası, ama paket uzaktan da
    /// gelebiliyor (FAZ 15), ve onaysız bir olgunun çocuğa ulaşmasının tek
    /// güvenli engeli onu taşımamaktır.
    public let fact: CatalogFact?
    public let seed: String
    /// Stable over the inputs that determine the text, so two runs can be
    /// compared and a regenerate can be recognised as a no-op.
    public let fingerprint: String
    /// The recall line added to page 1 (E3), nil when none was. Its id is
    /// also among page 1's `variantIDs`, so it cools like any line and is
    /// part of the fingerprint only when it is there.
    public var recallLineID: ContentID? = nil

    /// Whether every page rendered without a missing slot or an unknown suffix.
    public var isClean: Bool {
        pages.allSatisfy { $0.missingSlots.isEmpty && $0.unrecognisedSuffixes.isEmpty }
    }
}

/// What composing a series episode needs beyond an ordinary intent (FAZ 13).
public struct EpisodeContext: Sendable, Hashable {
    /// 2…5. The first story is episode 1 and is never composed again.
    public let number: Int
    /// What the first story found, remembered in every later episode.
    public let keepsake: CatalogObject
    /// Lines the earlier episodes already used. A preference, not a rule:
    /// where every line of a page has been used, one is used again.
    public let avoiding: Set<ContentID>
    public let previousDiscovery: CatalogObject?
    let plotLine: PlotLine?

    struct PlotLine: Sendable, Hashable {
        let id: ContentID
        let text: String
    }

    public init(
        number: Int, keepsake: CatalogObject, avoiding: Set<ContentID> = [],
        previousDiscovery: CatalogObject? = nil
    ) {
        self.init(number: number, keepsake: keepsake, avoiding: avoiding,
                  previousDiscovery: previousDiscovery, plotLine: nil)
    }

    init(number: Int, keepsake: CatalogObject, avoiding: Set<ContentID>,
         previousDiscovery: CatalogObject?, plotLine: PlotLine?) {
        self.number = number
        self.keepsake = keepsake
        self.avoiding = avoiding
        self.previousDiscovery = previousDiscovery
        self.plotLine = plotLine
    }
}

// MARK: - Composer

/// Turns a blueprint plus bound content into Turkish prose.
///
/// The order matters and is the point of the architecture: a page's text is
/// chosen by the **beat** it has to realize, never by its role. One well-written
/// `hesitate` variant then serves every blueprint that hesitates.
public struct OfflineStoryComposer: Sendable {
    private let binder = OfflineContentBinder()
    private let titles = TitleComposer()
    private let selector = BlueprintSelector()

    public init() {}

    /// Compose without naming a blueprint: the three choices select the shape.
    /// This is the entry point the app uses; the blueprint-explicit overload
    /// exists for tests and for regenerating a story that already has one.
    public func compose(
        catalog: ContentCatalog,
        intent: OfflineStoryIntent
    ) throws -> ComposedStory {
        // E6: a special day picks only from its own blueprints, and says so
        // when none can be written; it never falls back to an ordinary story.
        if let occasion = intent.occasion {
            return try composeOccasion(catalog: catalog, intent: intent, occasion: occasion)
        }
        let idea = try selector.storyIdea(catalog: catalog, intent: intent)
        let candidates = try selector.ranked(catalog: catalog, intent: intent)

        // Tried in order rather than picked once. A blueprint is admitted by
        // checking each axis on its own, and the axes are coupled: one can
        // accept the chosen companion and accept some setting while accepting
        // no setting that companion could be in. The child's choice is the
        // fixed point here — the shape is what should give way.
        //
        // The failure kept is the **first**, not the last. The first candidate
        // is the one the idea's affinity actually chose, so its reason is the
        // one that explains what the child asked for; the last is whatever
        // remote blueprint the walk happened to end on.
        var failure: Error?
        for blueprint in candidates {
            do {
                let draft = try compose(
                    blueprint: blueprint, catalog: catalog, intent: intent, idea: idea)
                if let defect = StoryDraftQuality.defect(
                    in: draft, blueprint: blueprint, intent: intent, catalog: catalog) {
                    throw OfflineSelectionError.draftQuality(blueprint: blueprint.id, reason: defect)
                }
                return draft
            } catch {
                if failure == nil { failure = error }
                continue
            }
        }
        throw failure ?? OfflineSelectionError.noBlueprints
    }

    public func compose(
        blueprint: CatalogBlueprint,
        catalog: ContentCatalog,
        intent: OfflineStoryIntent,
        idea: CatalogStoryIdea? = nil
    ) throws -> ComposedStory {
        try compose(blueprint: blueprint, catalog: catalog, intent: intent, idea: idea, episode: nil)
    }

    /// One episode of a series (FAZ 13): a continuation blueprint, the first
    /// story's place and companion pinned in `intent`, and the keepsake that
    /// story found. Lines come from the series layer where it has them, and
    /// the last page must close calmly (`CalmEnding`).
    public func composeEpisode(
        blueprint: CatalogBlueprint,
        catalog: ContentCatalog,
        intent: OfflineStoryIntent,
        episode: EpisodeContext
    ) throws -> ComposedStory {
        guard blueprint.continuation != nil else {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "a continuation blueprint", beat: .revisit, page: 1)
        }
        return try compose(blueprint: blueprint, catalog: catalog, intent: intent, idea: nil, episode: episode)
    }

    private func compose(
        blueprint: CatalogBlueprint,
        catalog: ContentCatalog,
        intent: OfflineStoryIntent,
        idea: CatalogStoryIdea?,
        episode: EpisodeContext?
    ) throws -> ComposedStory {
        guard blueprint.isBeatAuthored else {
            throw OfflineSelectionError.blueprintNotBeatAuthored(id: blueprint.id)
        }

        let content = try binder.bind(
            blueprint: blueprint, catalog: catalog, intent: intent, idea: idea)
        var slots = Self.slots(childName: intent.childName, content: content, family: intent.family)
        if let episode { slots["keepsake.name"] = Self.keepsakeSlot(episode.keepsake) }
        if let occasion = intent.occasion { slots[Self.occasionSiblingSlot] = Self.occasionSlot(occasion) }
        let familyMoments = episode == nil ? catalog.familyMoments : catalog.series.familyMoments
        let lastPage = blueprint.pagePlan.map(\.pageNumber).max() ?? 0
        // A series episode and a bedtime story both close without a hook: the
        // first promised it (FAZ 13), the second is read to a child falling
        // asleep (privacy-safety koşul 4, 21 Ekim 2026).
        let closesCalmly = episode != nil || blueprint.arc == .bedtime

        // Variant choice is keyed on the whole story, not on the seed alone.
        // Keyed on the seed alone, two stories built from the same seed but
        // different content picked the same sentence for every shared beat —
        // so a fox story and a dolphin story came out near-identical. Every
        // input that identifies the story is folded in, which keeps a
        // regenerate reproducible (same inputs, same book) while letting two
        // different books diverge.
        // The family character joins the key only when there is one, so every
        // story without one keeps the seed — and the book — it had before.
        let storySeed = StableHash.fingerprint([
            intent.seed, intent.childName, blueprint.id.rawValue,
            content.setting.id.rawValue, content.companion.id.rawValue,
            content.discovery.id.rawValue
        ] + Self.familyKey(intent.family) + Self.episodeKey(episode) + Self.occasionKey(intent.occasion))

        var pages: [ComposedPage] = []
        var carried: [Int: (beats: [StoryBeat], role: PageRole, emotion: EmotionalState?)] = [:]
        let steps = try Self.plan(blueprint)
        let tail = steps.filter { $0.pageNumber > 1 }
        let discoveryStory = blueprint.discoveryStory.flatMap { story -> DiscoveryStory? in
            guard intent.mode == .learning, episode == nil, intent.family == nil, intent.occasion == nil,
                  story.discoveryID == content.discovery.id,
                  story.templates.map(\.realizesBeat) == tail.map(\.beat),
                  story.templates.allSatisfy({ !$0.variants.isEmpty }),
                  catalog.fact(story.factID)?.isApproved == true,
                  catalog.fact(story.factID)?.suits(band: blueprint.ageRange) == true else { return nil }
            return story
        }
        let openingCount = steps.count - tail.count
        for step in steps {
            carried[step.pageNumber] = (step.beats, step.role, step.emotion)
        }

        // D2: çocuğun son masallarının satırları, en yenisi önce. Boş liste,
        // bu alandan önce yazılmış her masal ve her test — ve o durumda seçim
        // bit bit eskisiyle aynı kalır.
        let recentVariants = intent.recent.map(\.variantIDs).filter { !$0.isEmpty }

        var currentPage = 0
        var sentences: [String] = []
        var scenes: [String] = []
        var variantIDs: [ContentID] = []
        var authoredSources: [AuthoredSourceFingerprint.Source] = []
        var provenance: [PageSourcePart] = []
        var missing: [String] = []
        var unrecognised: [String] = []
        var words: [PageWord] = []
        var pageLength = 0
        // Bu masalda şimdiye dek okunan cümleler (0.4).
        var usedSentences = Set<String>()

        func flush() {
            guard currentPage != 0, let page = carried[currentPage] else { return }
            // A declared refrain closes its page, after the beat's own lines,
            // so the listener hears the story first and then the line to join.
            let refrain = blueprint.refrain?.text(onPage: currentPage)
            if let refrain, let spec = blueprint.refrain {
                sentences.append(refrain)
                let field = currentPage == spec.finalPage ? "finalLine" : "line"
                provenance.append(PageSourcePart(
                    kind: .refrain, sourceID: "\(blueprint.id.rawValue)#refrain.\(field)",
                    sourceTextDigest: PageSourcePart.digest(refrain)))
            }
            pages.append(ComposedPage(
                pageNumber: currentPage,
                role: page.role,
                beats: page.beats,
                emotion: page.emotion,
                text: sentences.joined(separator: " "),
                visualScene: scenes.joined(separator: "; "),
                variantIDs: variantIDs,
                missingSlots: missing,
                unrecognisedSuffixes: unrecognised,
                words: words,
                refrain: refrain,
                authoredSourceFingerprint: AuthoredSourceFingerprint.make(sources: authoredSources, discovery: content.discovery),
                provenance: provenance
            ))
            sentences = []; scenes = []; variantIDs = []; missing = []; unrecognised = []
            words = []; authoredSources = []; provenance = []; pageLength = 0
        }

        for (index, step) in steps.enumerated() {
            if step.pageNumber != currentPage {
                flush()
                currentPage = step.pageNumber
            }
            // E6: a special day's own lines take its opening and closing beats.
            let occasionLines = intent.occasion.map {
                Self.occasionTemplates(for: step.beat, in: catalog, blueprint: blueprint, occasion: $0.kind)
            } ?? []
            let candidates: [CatalogTemplate]
            if let discoveryStory, index >= openingCount {
                candidates = [discoveryStory.templates[index - openingCount]]
            } else {
                candidates = occasionLines.isEmpty
                    ? Self.templates(for: step.beat, in: catalog, blueprint: blueprint, series: episode != nil)
                    : occasionLines
            }
            guard !candidates.isEmpty else {
                throw OfflineSelectionError.noTemplate(beat: step.beat, page: step.pageNumber)
            }
            // On a family moment only a template that has a line for this
            // relation can serve; picking among all of them would let the seed
            // land on one that cannot, and the page would fail for no reason.
            // A beat the special day writes is not a family moment: its lines
            // are the day's.
            let familyMoment = occasionLines.isEmpty && intent.family != nil && familyMoments.contains(step.beat)
            let serving = familyMoment
                ? candidates.filter { Self.hasFamilyLine($0, for: intent.family?.relation) }
                : candidates
            let familyPool = serving.isEmpty ? candidates : serving
            // A template with no line the parent allows cannot serve this page
            // (FAZ 17). Filtered only when a setting is given, so a story
            // without one picks among exactly the templates it always did.
            let templatePool: [CatalogTemplate]
            if let safety = intent.safety {
                templatePool = familyPool.filter { template in
                    template.variants.contains { safety.admits(topics: $0.topics) }
                }
                guard !templatePool.isEmpty else {
                    throw OfflineSelectionError.noVariantSatisfying(
                        constraint: "a line clear of the topics the parent avoids",
                        beat: step.beat, page: step.pageNumber)
                }
            } else {
                templatePool = familyPool
            }
            let template = episode == nil
                ? DeterministicPicker.pick(from: templatePool, seed: storySeed, salt: step.salt)
                : templatePool[DeterministicPicker.mixedIndex(
                    count: templatePool.count, seed: storySeed, salt: step.salt)]

            let variant = try Self.chooseVariant(
                from: template.variants,
                realizing: step.beat,
                wanting: step.wanted,
                after: step.previous,
                closing: step.closing,
                state: step.state,
                onPage: step.pageNumber,
                content: content,
                register: blueprint.family?.beliefRegister,
                conflict: blueprint.family?.conflict,
                family: intent.family?.relation,
                familyMoment: familyMoment,
                calmEnding: closesCalmly && step.pageNumber == lastPage,
                safety: intent.safety,
                episode: episode,
                recentVariants: recentVariants,
                usedInStory: usedSentences,
                names: [intent.childName, content.companion.name],
                render: { TurkishTextRenderer.render($0, slots: slots).text },
                seed: storySeed,
                salt: step.salt + ".v"
            )

            let rendered = TurkishTextRenderer.render(variant.text, slots: slots)
            // Sentences are joined with one space; offsets count from the
            // start of the page text the reader will show.
            let sentenceStart = sentences.isEmpty ? 0 : pageLength + 1
            words += Self.words(
                of: variant, in: rendered.text, at: sentenceStart,
                catalog: catalog, band: blueprint.ageRange)
            pageLength = sentenceStart + rendered.text.count
            sentences.append(rendered.text)
            usedSentences.formUnion(Self.sentenceKeys(rendered.text))
            if !variant.visualScene.isEmpty { scenes.append(variant.visualScene) }
            variantIDs.append(variant.id)
            authoredSources.append(.init(templateID: template.id.rawValue, variantID: variant.id.rawValue, text: variant.text))
            var contexts: [String] = []
            if variant.isFamilyLine { contexts.append("family") }
            if !occasionLines.isEmpty { contexts.append("occasion") }
            if episode != nil { contexts.append("series") }
            if variant.isWorldLine(for: content.setting) { contexts.append("world") }
            provenance.append(PageSourcePart(
                kind: .beatLine, sourceID: variant.id.rawValue,
                sourceTextDigest: PageSourcePart.digest(variant.text),
                templateID: template.id.rawValue, beat: step.beat, contexts: contexts,
                visual: variant.visual.map { ResolvedVisual.resolve($0, content: content) },
                visualReview: variant.visual == nil ? nil : variant.visualReview))
            missing += rendered.missingSlots
            unrecognised += rendered.unrecognisedSuffixes
        }
        flush()

        // The lines were filtered, and the page is checked again as rendered:
        // a slot value is the one thing the filter could not see.
        if closesCalmly, let last = pages.last, !CalmEnding.isCalm(last.text) {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "a calm episode ending", beat: last.beats.last ?? .warmClose,
                page: last.pageNumber)
        }

        // Hatırlama içerik bağlandıktan sonra yazılır. Seri bölümü yalnızca
        // planındaki önceki keşfe döner. Satır kimliği ilk sayfanın `variantIDs`'ine
        // girdiği için parmak izine yalnızca satır varken giriyor. Nakaratlı
        // sayfa atlanır: nakarat sayfanın sonunda kalmalı.
        var recallLineID: ContentID?
        let standaloneHistory = episode == nil && intent.occasion == nil ? intent.recall : nil
        let previousDiscovery = episode?.previousDiscovery.flatMap { object in
            object.id != content.discovery.id && (intent.safety?.admits(object) ?? true) ? object : nil
        }
        if standaloneHistory != nil || previousDiscovery != nil,
           let first = pages.first, first.refrain == nil,
           let recall = RecallComposer.line(
               history: standaloneHistory ?? RecallHistory(), content: content, catalog: catalog,
               band: blueprint.ageRange, slots: slots,
               recent: episode.map { [$0.avoiding] } ?? recentVariants, seed: storySeed,
               safety: intent.safety, previousEpisodeDiscovery: previousDiscovery) {
            let authored = catalog.recallLines.first { $0.id == recall.id }?.text ?? recall.text
            pages[0] = first.appendingRecall(id: recall.id, text: recall.text, authoredText: authored)
            recallLineID = recall.id
        }

        if let line = episode?.plotLine {
            // The latest page of the second half that can carry the line and
            // still be read aloud inside the band's page budget. Never the
            // closing page, never a refrain page. With none, this episode is
            // not written and the planner picks another.
            let budget = blueprint.ageRange.pageBudget.upper
            let lineWords = TextMetrics.wordCount(line.text)
            guard let index = pages.indices.dropFirst(pages.count / 2).dropLast().last(where: {
                pages[$0].refrain == nil && TextMetrics.wordCount(pages[$0].text) + lineWords <= budget
            }) else {
                throw OfflineSelectionError.noVariantSatisfying(
                    constraint: "a page for the series plot link within the page budget", beat: .revisit, page: 1)
            }
            pages[index] = pages[index].appendingRecall(id: line.id, text: line.text)
        }

        let title = discoveryStory?.title ?? titles.compose(
            blueprint: blueprint, slots: slots, seed: storySeed, avoiding: intent.recentTitles)

        // Masalın olgusu, **masalın neyle ilgili olduğundan** geliyor.
        //
        // Olgu artık iki yerden gelebiliyor: keşiften ("Güneş de bir
        // yıldızdır") ve yol arkadaşından ("fırıncılar hamuru dinlendirir").
        // "Bir masalda en çok bir olgu" kuralı keşfin tekliğinden geliyordu;
        // ikinci bir taşıyıcı eklenince o kural kendiliğinden korunmuyor, bir
        // sıra gerekiyor. Sıranın gerekçesi tek cümle: **blueprint masalın
        // neyle ilgili olduğunu bildirir** (`CatalogBlueprint.interests`),
        // ve olgu o bildirimi karşılayan kayıttan gelir.
        //
        // Meslek masalında bunu bildiren yol arkadaşı (`jobs`), bilim
        // masalında keşif (`science`). Hiçbir şey bildirmeyen yapısal
        // blueprint'lerde — çoğunluk — keşif, yani 23 Ekim'den beri olan
        // davranış hiç değişmiyor.
        let carriedFact: CatalogFact? = {
            if let discoveryStory { return catalog.fact(discoveryStory.factID) }
            let declared = Set(blueprint.interests)
            let carriers: [ContentID?] = declared.isEmpty
                ? [content.discovery.factID]
                : [Set(content.companion.interests).isDisjoint(with: declared)
                     ? nil : content.companion.factID,
                   Set(content.discovery.interests).isDisjoint(with: declared)
                     ? nil : content.discovery.factID,
                   content.discovery.factID]
            for id in carriers.compactMap({ $0 }) {
                guard let fact = catalog.fact(id),
                      fact.isApproved, fact.suits(band: blueprint.ageRange) else { continue }
                return fact
            }
            return nil
        }()

        // Tek ifadede toplanınca Linux derleyicisi tip çözümünde zaman aşımına
        // uğruyor. Sıra parmak izinin parçası; değişmez.
        var identity: [String] = [
            blueprint.id.rawValue, content.setting.id.rawValue,
            content.companion.id.rawValue, content.discovery.id.rawValue,
            intent.childName, intent.seed
        ]
        identity += Self.familyKey(intent.family)
        identity += Self.episodeKey(episode)
        identity += Self.occasionKey(intent.occasion)
        for page in pages { identity += page.variantIDs.map(\.rawValue) }

        return ComposedStory(
            title: title,
            pages: pages,
            blueprintID: blueprint.id,
            family: blueprint.family,
            content: content,
            fact: carriedFact,
            seed: intent.seed,
            fingerprint: StableHash.fingerprint(identity),
            recallLineID: recallLineID
        )
    }

    /// Bu beat'i bu blueprint için yazabilecek şablonlar.
    ///
    /// Tek yerde, çünkü iki yerde olduğunda ayrıştı: arz testleri şablon
    /// seçimini kendileri yeniden türetiyordu ve yaş bandı süzgecini
    /// öğrenmediler. Sonuç, 5-6 masalı için 3-4 şablonunun seçilmesi ve
    /// "bu rol için satır yok" diye bir hata — kuralın değil, kuralın
    /// kopyasının hatası.
    static func templates(
        for beat: StoryBeat,
        in catalog: ContentCatalog,
        blueprint: CatalogBlueprint,
        series: Bool = false
    ) -> [CatalogTemplate] {
        // The arc is matched exactly, never relaxed: a bedtime line opens in
        // bed and a standard one in a garden, and neither is a weaker version
        // of the other (`NarrativeArc`).
        func serving(_ templates: [CatalogTemplate]) -> [CatalogTemplate] {
            let fitting = templates.filter {
                $0.realizesBeat == beat && !$0.variants.isEmpty
                    && $0.suits(band: blueprint.ageRange)
                    && $0.arc == blueprint.arc
            }
            let own = fitting.filter { $0.onlyBlueprints.contains(blueprint.id) }
            return own.isEmpty ? fitting.filter(\.onlyBlueprints.isEmpty) : own
        }
        // An episode prefers the lines written for episodes: the standalone
        // ones were written for a first meeting, and a book the child has
        // heard four times already should not open the same way again. Where
        // the series layer has nothing for a beat yet, the standalone lines
        // serve. A standalone story never sees the series layer.
        if series {
            let written = serving(catalog.series.templates)
            if !written.isEmpty { return written }
        }
        return serving(catalog.templates)
    }

    /// Whether a template has any line for this Masal ailem relation.
    static func hasFamilyLine(_ template: CatalogTemplate, for relation: FamilyRelationKind?) -> Bool {
        guard let relation else { return false }
        return template.variants.contains { $0.isFamilyLine && $0.suits(family: relation) }
    }

    /// The first family moment in this blueprint that has no line for the
    /// relation, or nil when every one does.
    ///
    /// A pre-check, not the whole rule: the pool still applies the role,
    /// conflict and ordering filters when the page is written. It exists so a
    /// blueprint that plainly cannot carry the character is ruled out with a
    /// reason, instead of being tried and failing behind the selector's back.
    static func familyGap(
        in blueprint: CatalogBlueprint,
        catalog: ContentCatalog,
        relation: FamilyRelationKind
    ) -> StoryBeat? {
        guard let steps = try? plan(blueprint) else { return nil }
        for step in steps where catalog.familyMoments.contains(step.beat) {
            let lines = templates(for: step.beat, in: catalog, blueprint: blueprint)
            if !lines.contains(where: { hasFamilyLine($0, for: relation) }) { return step.beat }
        }
        return nil
    }

    /// The first beat in this blueprint where every line touches a topic the
    /// parent avoids, or nil when each beat keeps one (FAZ 17).
    ///
    /// A pre-check like `familyGap`: the pool still applies its other filters
    /// when the page is written, and a blueprint that fails there is passed
    /// over for the next one.
    static func safetyGap(
        in blueprint: CatalogBlueprint,
        catalog: ContentCatalog,
        safety: ContentSafety
    ) -> StoryBeat? {
        guard let steps = try? plan(blueprint) else { return nil }
        for step in steps {
            let lines = templates(for: step.beat, in: catalog, blueprint: blueprint)
                .flatMap(\.variants)
                .filter { !$0.isFamilyLine }
            if !lines.isEmpty, !lines.contains(where: { safety.admits(topics: $0.topics) }) {
                return step.beat
            }
        }
        return nil
    }

    /// The glossary words a line teaches, located in its rendered sentence.
    /// A word the sentence does not hold, or one not written for this band,
    /// is left out; the integrity check reports the first for the author.
    static func words(
        of variant: CatalogVariant,
        in sentence: String,
        at offset: Int,
        catalog: ContentCatalog,
        band: AgeBand
    ) -> [PageWord] {
        variant.words.compactMap { id in
            guard let entry = catalog.glossaryEntry(id), entry.suits(band: band),
                  let found = GlossaryMatcher.locate(entry, in: sentence) else { return nil }
            return PageWord(
                glossaryID: entry.id, term: entry.term, meaning: entry.meaning,
                start: offset + found.start, length: found.length)
        }
    }

    /// One beat to be written, with everything the choice depends on.
    ///
    /// `previous`, `closing` and `state` are three different questions about
    /// what has already happened and it is easy to answer one with another:
    /// on a page pairing `self_recognize` with `warm_close`, the beat
    /// immediately before the closing line is the one beside it on the same
    /// page, while the resolution it refers back to is two beats earlier.
    struct PlanStep {
        let pageNumber: Int
        let role: PageRole
        let emotion: EmotionalState?
        /// Every beat on this page, for the record the page carries.
        let beats: [StoryBeat]
        let beat: StoryBeat
        let wanted: VariantLengthClass
        let previous: StoryBeat?
        let closing: StoryBeat?
        let state: DerivedNarrativeState
        let salt: String
    }

    /// The blueprint's page plan flattened into the order beats are written,
    /// with the accumulated context each one sees.
    ///
    /// Pure, and shared: the composer walks it to write the book and the supply
    /// tests walk it to measure pools. Keeping one copy is the same rule the
    /// rest of this merge kept arriving at — a second implementation of a walk
    /// is free to disagree with the first, and a test that disagrees with the
    /// code it checks reports defects that are not there.
    static func plan(_ blueprint: CatalogBlueprint) throws -> [PlanStep] {
        var steps: [PlanStep] = []
        var previous: StoryBeat?
        var closing: StoryBeat?
        var state = DerivedNarrativeState()

        for slot in blueprint.pagePlan.sorted(by: { $0.pageNumber < $1.pageNumber }) {
            guard let beat = slot.beat else {
                throw OfflineSelectionError.blueprintNotBeatAuthored(id: blueprint.id)
            }
            // A supporting beat is a second sentence on the same page, not a
            // second page — that is what lets page 4 both name the reluctance
            // and decide anyway. A page carrying two beats needs two short
            // lines; a page carrying one needs a full one.
            let ordered = [beat] + (slot.supportingBeat.map { [$0] } ?? [])
            let wanted: VariantLengthClass = ordered.count > 1 ? .paired : .solo

            for (offset, current) in ordered.enumerated() {
                steps.append(PlanStep(
                    pageNumber: slot.pageNumber, role: slot.role, emotion: slot.emotion,
                    beats: ordered, beat: current, wanted: wanted,
                    previous: previous, closing: closing, state: state,
                    salt: "p\(slot.pageNumber).\(offset).\(current.rawValue)"))
                previous = current
                if current == .succeed || current == .restore { closing = current }
                state.produce(current.produces)
            }
        }
        return steps
    }

    /// Picks a line for one beat.
    ///
    /// Some narrowings degrade and some do not, and which is which is the whole
    /// design. A corpus is always partly authored, so a filter that empties the
    /// pool must not turn "nobody has written a short version yet" into "this
    /// story cannot be told" — those preferences are dropped rather than
    /// enforced. But a filter whose violation **contradicts another page** is
    /// different in kind: relaxing it does not make a weaker book, it makes an
    /// incoherent one, and the author wants to be told instead. Selection stays
    /// deterministic either way.
    static func chooseVariant(
        from variants: [CatalogVariant],
        realizing beat: StoryBeat,
        wanting length: VariantLengthClass,
        after previous: StoryBeat?,
        closing: StoryBeat? = nil,
        state: DerivedNarrativeState = DerivedNarrativeState(),
        onPage page: Int,
        content: BoundContent,
        register: VariantRegister?,
        conflict: ConflictMechanism? = nil,
        family: FamilyRelationKind? = nil,
        familyMoment: Bool = false,
        calmEnding: Bool = false,
        safety: ContentSafety? = nil,
        episode: EpisodeContext? = nil,
        recentVariants: [Set<ContentID>] = [],
        usedInStory: Set<String> = [],
        names: [String] = [],
        render: (String) -> String = { $0 },
        seed: String,
        salt: String
    ) throws -> CatalogVariant {
        let whole = try self.pool(
            from: variants, realizing: beat, wanting: length, after: previous,
            closing: closing, state: state, onPage: page, content: content,
            register: register, conflict: conflict,
            family: family, familyMoment: familyMoment, calmEnding: calmEnding,
            safety: safety)

        // 25 Aralık 2026: çocuğun ya da arkadaşın adı satırda düz sözcük olarak
        // geçiyorsa ("yağmur başlamıştı", çocuk Yağmur) başka satır seçilir.
        // Tercihtir: başka satır yoksa sayfa yine kurulur.
        let clear = whole.filter { line in !names.contains { mentions($0, asWordIn: line.text) } }
        let pool = clear.isEmpty ? whole : clear

        // Dünya satırı (19 Kasım 2026): mekânın dünyası için yazılmış satır
        // varsa seçim onlardan yapılır. Havuz (`pool`) aynı kalır, ince sayfa
        // ölçümü değişmez; bugün hiçbir satır dünya bildirmediği için eski
        // masallar bit bit aynı.
        // 24 Aralık 2026: öncelik yalnızca çocuğun son masallarında okumadığı
        // dünya satırının. Okunmuşsa bütün havuzdan, soğuma ağırlığıyla seçilir.
        // 25 Aralık 2026: seri bölümünde "okunmuş" serinin kendi satırlarıdır.
        let world = pool.filter { line in
            line.isWorldLine(for: content.setting)
                && !recentVariants.contains { $0.contains(line.id) }
                && episode?.avoiding.contains(line.id) != true
        }
        var choices = world.isEmpty ? pool : world

        // An episode prefers a line the series has not used yet: the child
        // hears these books in a row, and the second "Bak," dedi is noticed.
        if let episode {
            let fresh = choices.filter { !episode.avoiding.contains($0.id) }
            choices = fresh.isEmpty ? choices : fresh
        }

        // D2: çocuğun son masallarında geçen satır soğur. Geçmiş yoksa seçim
        // bit bit eskisiyle aynı kalıyor — bu yüzden iki ayrı yol var, biri
        // "eskisi gibi", öbürü ağırlıklı.
        func pick(_ choices: [CatalogVariant]) throws -> CatalogVariant {
            guard !recentVariants.isEmpty else {
                guard episode != nil else {
                    return DeterministicPicker.pick(from: choices, seed: seed, salt: salt)
                }
                return choices[DeterministicPicker.mixedIndex(
                    count: choices.count, seed: seed, salt: salt)]
            }
            let weights = choices.map {
                SelectionScoring.variantWeight(id: $0.id, recent: recentVariants)
            }
            let ordered = SelectionScoring.ordered(
                choices, weights: weights, id: \.id, seed: seed, salt: salt + ".cool")
            guard let best = ordered.first else {
                throw OfflineSelectionError.noVariantSatisfying(
                    constraint: "a line for this page", beat: beat, page: page)
            }
            return best
        }

        // Aynı masalda aynı cümle iki kez okunmaz (motor denetimi, 8 Aralık
        // 2026: 2.400 masalın 24'ünde oluyordu). Önce eskisi gibi seçilir;
        // yalnız seçilen satırın bir cümlesi bu masalda zaten okunduysa,
        // okunmamış olanlar arasından yeniden seçilir. Karşılaştırma yazılmış
        // haliyle yapılır: "{{setting.name}} sessizdi." iki ayrı satırın
        // içinde olabilir. Tekrar olmayan her masal bit bit aynı kalır;
        // okunmamış satır yoksa sayfa yine kurulur.
        guard !usedInStory.isEmpty else { return try pick(choices) }
        func repeats(_ variant: CatalogVariant) -> Bool {
            !usedInStory.isDisjoint(with: sentenceKeys(render(variant.text)))
        }
        let first = try pick(choices)
        guard repeats(first) else { return first }
        let unused = choices.filter { !repeats($0) }
        if !unused.isEmpty { return try pick(unused) }
        let plain = pool.filter { !repeats($0) }
        return plain.isEmpty ? first : try pick(plain)
    }

    /// Ad, satırın yazılmış metninde (yuvalar hariç) sözcük olarak geçiyor mu?
    /// Ekli biçimler de sayılır: "yağmurun", "toprağı". Üç harfe kadar adlarda
    /// yalnızca yalın hal ve birkaç ek: "Su" suyu yakalar, "sustu"yu yakalamaz.
    static func mentions(_ name: String, asWordIn template: String) -> Bool {
        let locale = Locale(identifier: "tr_TR")
        let name = name.trimmingCharacters(in: .whitespaces).lowercased(with: locale)
        guard !name.isEmpty else { return false }
        let text = template
            .replacingOccurrences(of: "\\{\\{[^}]*\\}\\}", with: " ", options: .regularExpression)
            .lowercased(with: locale)
        let words = text.split { !$0.isLetter }.map(String.init)
        guard name.count > 3 else {
            return words.contains { word in
                word == name || word.hasPrefix(name + "y")
                    || ["da", "de", "dan", "den", "lar", "ler"].contains { word == name + $0 }
            }
        }
        let softened = name.hasSuffix("k") ? String(name.dropLast()) + "ğ" : name
        return words.contains { $0.hasPrefix(name) || $0.hasPrefix(softened) }
    }

    /// The sentences of a rendered line that count as "the same sentence"
    /// when read twice: longer than three words, compared as written.
    /// Short ones ("Yeliz gülümsedi.") may come back without being noticed.
    static func sentenceKeys(_ text: String) -> Set<String> {
        Set(text.split(whereSeparator: { ".!?\n…".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.split(separator: " ").count > 3 })
    }

    /// Every line that could serve this page for this binding.
    ///
    /// Split out from the choice so a test can ask how *many* there were.
    /// Declared filters compose, and each one partitions: `meet_companion`
    /// offers sixteen variants but four cast roles times two length classes is
    /// eight cells, and a story is bound to one cell before a single variant is
    /// eligible. A cell of one means every book of that binding gets the same
    /// page — which was true on page 3 of a shipped blueprint while the beat's
    /// headline count read sixteen.
    ///
    /// Counting a beat's variants cannot see that, and neither can a check that
    /// a length class merely *exists* for a beat. Only the pool the composer
    /// actually ends up with can, so that pool is what this returns — the real
    /// one, not a second implementation of the same filters that would be free
    /// to drift away from it.
    static func pool(
        from variants: [CatalogVariant],
        realizing beat: StoryBeat,
        wanting length: VariantLengthClass,
        after previous: StoryBeat?,
        closing: StoryBeat? = nil,
        state: DerivedNarrativeState = DerivedNarrativeState(),
        onPage page: Int,
        content: BoundContent,
        register: VariantRegister?,
        conflict: ConflictMechanism? = nil,
        family: FamilyRelationKind? = nil,
        familyMoment: Bool = false,
        calmEnding: Bool = false,
        safety: ContentSafety? = nil
    ) throws -> [CatalogVariant] {
        func narrow(_ pool: [CatalogVariant], _ keep: (CatalogVariant) -> Bool) -> [CatalogVariant] {
            let kept = pool.filter(keep)
            return kept.isEmpty ? pool : kept
        }

        // 0. The part the companion is playing. **Does not degrade.**
        //
        //    A line written for a guide, given to a companion cast as the one
        //    who needs care, does not read as a slightly-off line: it describes
        //    a different character than the rest of the book does. This is the
        //    same class as narrowing 3 below, and the reason the cast is
        //    resolved once per story rather than per page.
        // 0f. What the parent asked stories to avoid (FAZ 17). **Does not
        //     degrade**, and comes first: a line about being alone in the dark
        //     is not a weaker line for a child whose parent ruled that out, it
        //     is the one thing the setting promised would not be read.
        let allowed = safety.map { safety in
            variants.filter { safety.admits(topics: $0.topics) }
        } ?? variants
        guard !allowed.isEmpty else {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "a line clear of the topics the parent avoids", beat: beat, page: page)
        }

        let byRole = allowed.filter { $0.suits(role: content.castRole) }
        guard !byRole.isEmpty else {
            throw OfflineSelectionError.noVariantForRole(
                role: content.castRole, beat: beat, page: page)
        }

        // 0g. What the companion **is**. **Does not degrade**, and must not:
        //     this is the one filter whose whole purpose is to survive pool
        //     pressure. A line about a feather drifting off a pillow given to a
        //     baker is not a weaker page, it is a page about someone else. The
        //     same in reverse: a line about smiling from behind a counter
        //     cannot be told about a fox.
        let byNature = byRole.filter { $0.suits(nature: content.companion.nature) }
        guard !byNature.isEmpty else {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "a line written for a \(content.companion.nature.rawValue)",
                beat: beat, page: page)
        }

        // 0h. Hangi **mesleğin** satırı. **Esnemiyor**, 0g ile aynı sebeple:
        //     "hamuru dinlendirmek gerek" cümlesi postacının ağzında daha
        //     zayıf bir sayfa değil, saçma bir sayfa. Mesleğe bakmayan genel
        //     satırlar her arkadaşta kalıyor, yalnızca zanaatı anan satır
        //     mesleğine bağlı.
        let byOccupation = byNature.filter { $0.suits(occupation: content.companion.occupation) }
        guard !byOccupation.isEmpty else {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "a line written for the occupation "
                    + "'\(content.companion.occupation?.rawValue ?? "none")'",
                beat: beat, page: page)
        }

        // 0i. Hangi **dünyanın** satırı (19 Kasım 2026). **Esnemiyor**, 0g
        //     ile aynı sebeple: "tramvay sesi" ormanda saçma bir sayfa.
        let byWorld = byOccupation.filter { $0.suits(world: content.setting) }
        guard !byWorld.isEmpty else {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "a line for this setting's world", beat: beat, page: page)
        }

        // 0j. Konuk arkadaş yerli satırı söylemez (25 Aralık 2026).
        //     **Esnemiyor**, 0g ile aynı sebeple.
        let byGuest = byWorld.filter { $0.suits(companion: content.companion, in: content.setting) }
        guard !byGuest.isEmpty else {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "a line a visiting companion can say", beat: beat, page: page)
        }

        // 0a. The Masal ailem character. **Does not degrade**, in either
        //     direction. On a family moment the character must be there: a
        //     story that opens with the child's sister and never mentions her
        //     again is the defect, not a weaker page. Everywhere else family
        //     lines stay out, and with no character they are out entirely —
        //     which is what keeps every story written before FAZ 11 the same.
        let byFamily: [CatalogVariant]
        if familyMoment, let family {
            byFamily = byGuest.filter { $0.isFamilyLine && $0.suits(family: family) }
            guard !byFamily.isEmpty else {
                throw OfflineSelectionError.noVariantForFamily(
                    relation: family, beat: beat, page: page)
            }
        } else {
            byFamily = byGuest.filter { !$0.isFamilyLine }
            guard !byFamily.isEmpty else {
                throw OfflineSelectionError.noVariantForRole(
                    role: content.castRole, beat: beat, page: page)
            }
        }

        // 0b. The shape the conflict actually has. **Does not degrade.**
        //
        //     An obstacle that stands in the way is the wrong shape for a
        //     conflict made of time: nothing is blocking the child, the
        //     difficulty is that it is not finished yet. A line of the wrong
        //     shape does not read as a weaker obstacle, it reads as a different
        //     story's obstacle.
        let byConflict = byFamily.filter { $0.suits(conflict: conflict) }
        guard !byConflict.isEmpty else {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "a \(conflict?.rawValue ?? "unstated")-shaped conflict",
                beat: beat, page: page)
        }

        // 0c. What the line assumes is already true. **Does not degrade.**
        let byState = byConflict.filter { variant in
            variant.afterState.allSatisfy(state.contains)
        }
        guard !byState.isEmpty else {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "state the story has not reached", beat: beat, page: page)
        }

        // 0d. How the story ended, for a line that refers back to it.
        //     **Does not degrade**, and deliberately asks a different question
        //     from narrowing 3 below: on a page pairing `self_recognize` with
        //     `warm_close`, the beat immediately before the closing line is the
        //     one beside it, while what it refers back to is the resolution two
        //     beats earlier.
        let byClosing = byState.filter { variant in
            guard !variant.afterClosing.isEmpty else { return true }
            guard let closing else { return false }
            return variant.afterClosing.contains(closing)
        }
        guard !byClosing.isEmpty else {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "a story that ended in '\(closing?.rawValue ?? "nothing")'",
                beat: beat, page: page)
        }

        // 0e. The last page of a series episode closes. **Does not degrade.**
        //     A line that leaves a question open is not a weaker ending, it is
        //     the hook the series promised not to use (FAZ 13, `CalmEnding`).
        let byCalm = calmEnding ? byClosing.filter { CalmEnding.isCalm($0.text) } : byClosing
        guard !byCalm.isEmpty else {
            throw OfflineSelectionError.noVariantSatisfying(
                constraint: "a calm episode ending", beat: beat, page: page)
        }

        var pool = byCalm
        // 1. Content the line assumes must actually be there — including what
        //    the companion can do, so a line about gliding down is offered only
        //    to something that flies. Degrades: a glowing egg is wrong and a
        //    reader forgives it once.
        pool = narrow(pool) {
            $0.fits(
                setting: content.setting,
                discovery: content.discovery,
                companion: content.companion)
        }
        // 2. The right length for a shared or unshared page. Degrades: the page
        //    runs long or short, which is cosmetic.
        pool = narrow(pool) { $0.lengthClass == nil || $0.lengthClass == length }
        // 2b. How firmly the line is voiced, where the corpus says it matters.
        //     Degrades only in the sense that an unauthored register cannot be
        //     honoured; a line that declares one is never given to a family that
        //     needs the other while an alternative exists.
        if let register {
            pool = narrow(pool) { $0.register == nil || $0.register == register }
        }

        // 3. A line written to follow a particular beat. **Does not degrade.**
        //
        //    Dropping this one is different in kind from dropping the other
        //    two. A page whose closing line refers to overcoming something,
        //    placed after a beat that overcame nothing, does not read as a
        //    weaker page — it contradicts the six pages before it. That is the
        //    defect that put "Ve Yeliz karşıya geçti" at the end of a story
        //    about misreading the evidence, and quietly re-permitting it under
        //    pool pressure would undo the fix.
        //
        //    An empty pool here is an authoring gap, and the author wants to be
        //    told about it.
        let byOrder = pool.filter { variant in
            guard !variant.afterBeat.isEmpty else { return true }
            guard let previous else { return false }
            return variant.afterBeat.contains(previous)
        }
        guard !byOrder.isEmpty else {
            throw OfflineSelectionError.noVariantAfter(beat: previous, page: page)
        }
        return byOrder
    }

    /// The slot table, built once per story.
    ///
    /// Each value carries its own grammar, declared by the content record —
    /// which is why "tilki" comes back as "tilkiye" and "Tarçın" as "Tarçın'a".
    static func slots(
        childName: String,
        content: BoundContent,
        family: FamilyCast? = nil
    ) -> [String: TurkishTextRenderer.Slot] {
        var table: [String: TurkishTextRenderer.Slot] = [
            "child.name": .init(TurkishGrammar.displayName(childName), isProperNoun: true),
            "setting.name": .init(
                content.setting.name,
                isProperNoun: content.setting.isProperNoun,
                hasPossessiveEnding: content.setting.hasPossessiveEnding,
                blocksSoftening: content.setting.blocksSoftening
            ),
            "companion.name": .init(
                content.companion.name,
                isProperNoun: content.companion.isProperNoun,
                hasPossessiveEnding: content.companion.hasPossessiveEnding,
                blocksSoftening: content.companion.blocksSoftening
            ),
            // A companion *type* is a common noun: "tilkiye", never "tilki'ye".
            // Emitting an apostrophe here was a visible defect of the prototype.
            "companion.type": .init(content.companion.type, isProperNoun: false),
            // Two registers of the same thing: `name` reads inside a
            // sentence, `title` on a cover. Titles use the latter.
            "discovery.title": .init(
                content.discovery.titleName,
                isProperNoun: content.discovery.isProperNoun,
                hasPossessiveEnding: content.discovery.hasPossessiveEnding,
                blocksSoftening: content.discovery.blocksSoftening
            ),
            "discovery.name": .init(
                content.discovery.name,
                isProperNoun: content.discovery.isProperNoun,
                hasPossessiveEnding: content.discovery.hasPossessiveEnding,
                blocksSoftening: content.discovery.blocksSoftening
            )
        ]
        if let family {
            // The parent typed it, so it is a name: "Ela'ya", never "elaya".
            table["family.name"] = .init(TurkishGrammar.displayName(family.name), isProperNoun: true)
            if let kind = family.animalKind {
                // A kind is a common noun and softens: "köpeğe".
                table["family.kind"] = .init(
                    kind.name, isProperNoun: false, blocksSoftening: kind.blocksSoftening)
                // Its owned form already ends in a possessive: "kedisini".
                table["family.possessive"] = .init(
                    kind.possessive, isProperNoun: false, hasPossessiveEnding: true)
            }
        }
        return table
    }

    /// The keepsake as a remembered thing: its own register when authored,
    /// the prose name otherwise, with the object's grammar either way.
    static func keepsakeSlot(_ object: CatalogObject) -> TurkishTextRenderer.Slot {
        .init(
            object.keepsakeName ?? object.name,
            isProperNoun: object.isProperNoun,
            hasPossessiveEnding: object.keepsakeName == nil
                ? object.hasPossessiveEnding
                : object.keepsakeHasPossessiveEnding ?? object.hasPossessiveEnding,
            blocksSoftening: object.blocksSoftening)
    }

    /// What an episode adds to a seed or fingerprint. Empty for a standalone
    /// story, so nothing written before FAZ 13 changes.
    static func episodeKey(_ episode: EpisodeContext?) -> [String] {
        guard let episode else { return [] }
        return ["episode", String(episode.number), episode.keepsake.id.rawValue]
    }

    /// What the family character adds to a seed or fingerprint. Empty without
    /// one, so nothing that existed before FAZ 11 changes.
    static func familyKey(_ family: FamilyCast?) -> [String] {
        guard let family else { return [] }
        return ["family", family.relation.rawValue, family.name,
                family.animalKind?.id.rawValue ?? ""]
    }
}
