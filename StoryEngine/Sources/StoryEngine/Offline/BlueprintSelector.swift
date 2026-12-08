import Foundation

/// Chooses which story *shape* the child's three choices get.
///
/// This is the inverse of `OfflineContentBinder`, and the direction that
/// carries the architecture's central claim: the discovery the child picks is
/// not decoration, it is the most informative input the engine has. Footprints
/// imply a presence, so they can recruit an absence or a misreading; they cannot
/// recruit a threshold. Modelled as a bare object that information is lost, and
/// blueprint selection falls back to "any of the twelve" — which is how twelve
/// blueprints produced one story.
public struct BlueprintSelector: Sendable {
    public init() {}

    /// The idea this intent is working from, if any.
    ///
    /// A named idea that is not in the catalog is an error, never a silent
    /// "surprise me": the child chose something, and quietly giving them a
    /// different story is exactly the substitution this engine exists to stop.
    public func storyIdea(
        catalog: ContentCatalog,
        intent: OfflineStoryIntent
    ) throws -> CatalogStoryIdea? {
        guard let id = intent.storyIdeaID else { return nil }
        guard let idea = catalog.storyIdeas.first(where: { $0.id == id }) else {
            throw OfflineSelectionError.storyIdeaNotFound(id: id)
        }
        return idea
    }

    /// Every blueprint that can be satisfied by the catalog under this intent,
    /// plus a line for each that cannot and why.
    public func admissible(
        catalog: ContentCatalog,
        intent: OfflineStoryIntent,
        idea: CatalogStoryIdea? = nil
    ) -> (blueprints: [CatalogBlueprint], rejections: [String]) {
        var admitted: [CatalogBlueprint] = []
        var rejections: [String] = []

        // A mode with no profile admits nothing: the parent asked for an
        // intent the catalog cannot serve, and quietly serving another one is
        // the substitution this engine exists to stop.
        let modeProfile = intent.mode.flatMap { catalog.modeProfile($0) }

        // Alt kategori olay örgüsünü de süzüyor (30 Ekim 2026).
        //
        // Tanınmayan bir konu burada SESSİZCE nil kalıyor, ve bu bilinçli:
        // reddin tek yeri `OfflineContentBinder.bind` (`unknownTopic` atıyor).
        // Burada ikinci bir kopya yazılsa aynı kuralın iki yazılışı olurdu —
        // bu kod tabanının tekrar tekrar bulduğu kusur. Yani yazım hatası
        // burada masalı sessizce geçirmiyor, bir adım sonra hata veriyor.
        let topic = intent.subOption.flatMap { catalog.storyTopic(ContentID($0)) }

        for blueprint in catalog.blueprints where blueprint.isBeatAuthored {
            var failures: [String] = []

            if let band = intent.ageBand, blueprint.ageRange != band {
                failures.append("written for \(blueprint.ageRange), not \(band)")
            }
            if let mode = intent.mode, !(modeProfile?.admits(blueprint) ?? false) {
                failures.append("family '\(blueprint.family?.rawValue ?? "none")' does not serve mode '\(mode.rawValue)'")
            } else if intent.mode == nil, blueprint.arc != .standard {
                // A story asked for without a mode is a standard story: a
                // bedtime blueprint is chosen only by the bedtime mode, so
                // every request written before arcs existed picks among exactly
                // the blueprints it always did.
                failures.append("written for the '\(blueprint.arc.rawValue)' arc, which only its mode chooses")
            }
            // What the parent allows (FAZ 17). A rule, not a preference, so it
            // rules out here with its reason rather than lowering a weight.
            //
            // `safetyGap` bütün beat'lerin bütün satırlarını tarıyor; bant ya
            // da mod yüzünden zaten elenen bir blueprint için çalıştırmak
            // kabul edilen kümeyi değiştirmeden her masala ~100 ms ekliyordu
            // (motor denetimi, 3 Aralık 2026: mostProtective p50 120 ms,
            // ayarsız 6 ms). Elenmişin gerekçesi bant/mod satırıyla zaten var.
            if let safety = intent.safety, failures.isEmpty {
                if let why = safety.rejection(of: blueprint) { failures.append(why) }
                if let gap = OfflineStoryComposer.safetyGap(in: blueprint, catalog: catalog, safety: safety) {
                    failures.append("every '\(gap.rawValue)' line carries a topic the parent avoids")
                }
            }
            // Konunun olay örgüsü sözü. Kayıt eksenleriyle aynı dilde reddediyor,
            // yalnızca daha erken: şekil konu hakkında değilse hiçbir bağlama
            // onu konu hakkında yapamaz.
            if let why = topic?.rejection(blueprint: blueprint) { failures.append(why) }

            // The idea narrows; it never relaxes. Combining rather than
            // replacing is what keeps a blueprint's own premise intact — an
            // idea about following traces cannot talk a Threshold blueprint out
            // of needing a threshold.
            let requires = idea.map { blueprint.requires.combined(with: $0.requires) } ?? blueprint.requires
            let forbids = idea.map { blueprint.forbids.combined(with: $0.forbids) } ?? blueprint.forbids

            func check<Record: Identifiable & SafetyTagged, Trait>(
                _ all: [Record],
                pinned: ContentID?,
                axis: String,
                offered: KeyPath<Record, Set<Trait>>,
                required: TraitRequirement<Trait>,
                forbidden: Set<Trait>
            ) where Record.ID == ContentID {
                // Content the parent avoids is not there to be bound at all.
                let records = intent.safety.map { safety in all.filter(safety.admits) } ?? all
                // A pinned choice must itself fit; otherwise any record may.
                let pool = pinned.map { id in records.filter { $0.id == id } } ?? records
                let fits = pool.contains {
                    TraitMatch.admits(offered: $0[keyPath: offered],
                                      required: required, forbidden: forbidden)
                }
                guard !fits else { return }
                if let pinned, let record = records.first(where: { $0.id == pinned }) {
                    let why = TraitMatch.rejection(offered: record[keyPath: offered],
                                                   required: required, forbidden: forbidden)
                    failures.append("\(axis) '\(pinned.rawValue)' \(why ?? "does not fit")")
                } else if let pinned, let record = all.first(where: { $0.id == pinned }) {
                    let why = intent.safety?.rejection(of: record) ?? "is not offered"
                    failures.append("\(axis) '\(pinned.rawValue)' \(why)")
                } else if pinned != nil {
                    failures.append("\(axis) '\(pinned!.rawValue)' is not in the catalog")
                } else {
                    failures.append("no \(axis) offers \(required.unmet(in: []).joined(separator: "; "))")
                }
            }

            check(catalog.settings, pinned: intent.settingID, axis: "setting",
                  offered: \.traits, required: requires.setting,
                  forbidden: forbids.setting)
            check(catalog.companions, pinned: intent.companionID, axis: "companion",
                  offered: \.traits, required: requires.companion,
                  forbidden: forbids.companion)
            check(catalog.objects, pinned: intent.discoveryID, axis: "discovery",
                  offered: \.traits, required: requires.discovery,
                  forbidden: forbids.discovery)

            // A Masal ailem character narrows like everything else the parent
            // chose: a blueprint with no line for this relation at one of its
            // family moments is ruled out here, with the beat named, rather
            // than tried and silently swapped for the next one.
            if intent.family != nil, catalog.familyMoments.isEmpty {
                failures.append("the catalog declares no family moments")
            } else if let relation = intent.family?.relation,
               let gap = OfflineStoryComposer.familyGap(
                   in: blueprint, catalog: catalog, relation: relation) {
                failures.append("no '\(relation.rawValue)' line for '\(gap.rawValue)' in \(blueprint.ageRange)")
            }
            if intent.family?.relation == .animal, intent.family?.animalKind == nil {
                failures.append("an animal Masal ailem character needs a kind")
            }

            if failures.isEmpty {
                admitted.append(blueprint)
            } else {
                rejections.append("  \(blueprint.id.rawValue) (\(blueprint.family?.rawValue ?? "no family")): "
                                  + failures.joined(separator: "; "))
            }
        }

        return (admitted, rejections)
    }

    /// Every blueprint this intent could get, best first.
    ///
    /// A list rather than a single answer, because admissibility is judged one
    /// axis at a time and the axes are not independent. A blueprint can admit
    /// the companion the child picked *and* admit some setting, while admitting
    /// no setting the companion could plausibly be in: the dolphin fits on
    /// capability, the sea fits on traits, and the blueprint needs a threshold
    /// the sea does not have. Nothing checking one axis at a time can see that.
    ///
    /// So the caller walks this list until one blueprint binds, the same
    /// backtracking the binder already does over settings and for the same
    /// reason. The child chose a companion; the engine's job is to find a shape
    /// that works with it, not to pick a shape first and then report that the
    /// choice was impossible.
    public func ranked(
        catalog: ContentCatalog,
        intent: OfflineStoryIntent
    ) throws -> [CatalogBlueprint] {
        let idea = try storyIdea(catalog: catalog, intent: intent)
        let (candidates, rejections) = admissible(catalog: catalog, intent: intent, idea: idea)
        guard !candidates.isEmpty else {
            throw OfflineSelectionError.noBlueprintForChoices(reasons: rejections)
        }

        // Sorted before picking so the choice cannot depend on catalog order.
        let ordered = candidates.sorted { $0.id.rawValue < $1.id.rawValue }

        // Affinity, applied as preference rather than as a filter (§12). A card
        // that always resolved to one blueprint would be a preset; a card that
        // ignored its own promise would be a lie. So: the families the idea
        // leans toward come first, and the rest stay available behind them
        // rather than being discarded — the fallback is now an ordering, which
        // is what lets an unbuildable preference give way without silence.
        let preferred = Set(idea?.preferredFamilies ?? [])
        let leaning = ordered.filter { $0.family.map(preferred.contains) ?? false }
        let rest = ordered.filter { !($0.family.map(preferred.contains) ?? false) }

        // Within each group, interests, recent history (FAZ 12) and what the
        // child's reading taught (FAZ 14) weigh the order. Equal weights — no interests, no history — are the seeded
        // rotation this always was.
        let wanted = Set(intent.interests)
        let learnedInterests = intent.readingInterests.subtracting(wanted)
        let recent = intent.recent.map(\.blueprintID)
        let completedIDs = Set(intent.completedBlueprints.prefix(SelectionScoring.cooldownWindow))
        let completedPlots = Set(catalog.blueprints.lazy.filter { completedIDs.contains($0.id) }.map(\.mechanismKey))
        func weighted(_ items: [CatalogBlueprint]) -> [CatalogBlueprint] {
            let hasNewPlot = !completedPlots.isEmpty && items.contains { !completedPlots.contains($0.mechanismKey) }
            return SelectionScoring.ordered(
                items,
                weights: items.map { blueprint in
                    let repeatsPlot = hasNewPlot && completedPlots.contains(blueprint.mechanismKey)
                    let followsReading = hostsInterest(
                        blueprint, wanted: learnedInterests, catalog: catalog, intent: intent, idea: idea)
                    return SelectionScoring.weight(
                        id: blueprint.id,
                        matchesInterest: hostsInterest(
                            blueprint, wanted: wanted, catalog: catalog, intent: intent, idea: idea),
                        recent: recent,
                        // What the child's reading taught (FAZ 14) and what
                        // every child's reading will (aggregate, 1 today).
                        usage: intent.usage.multiplier(family: blueprint.family)
                            * blueprint.aggregateWeight
                            * (followsReading ? SelectionScoring.readingInterestMultiplier : 1)
                            * (repeatsPlot ? SelectionScoring.completedPlotMultiplier : 1))
                },
                id: \.id, seed: intent.seed, salt: "blueprint")
        }
        if intent.recent.isEmpty && intent.completedBlueprints.isEmpty {
            let established = weighted(leaning.filter { !$0.preferAfterHistory })
                + weighted(rest.filter { !$0.preferAfterHistory })
            let supplemental = weighted(leaning.filter(\.preferAfterHistory))
                + weighted(rest.filter(\.preferAfterHistory))
            return established + supplemental
        }
        return weighted(leaning) + weighted(rest)
    }

    /// Whether this blueprint can tell a story about something the child likes:
    /// it is tagged itself, or it can be built around a setting, companion or
    /// discovery that is. Asked of the binder, with the intent's own pins kept,
    /// so a blueprint is not preferred for content it could never be given.
    func hostsInterest(
        _ blueprint: CatalogBlueprint,
        wanted: Set<InterestTag>,
        catalog: ContentCatalog,
        intent: OfflineStoryIntent,
        idea: CatalogStoryIdea?
    ) -> Bool {
        guard !wanted.isEmpty else { return false }
        if blueprint.matches(wanted) { return true }
        let binder = OfflineContentBinder()
        func binds(_ probe: OfflineStoryIntent) -> Bool {
            (try? binder.bind(blueprint: blueprint, catalog: catalog, intent: probe, idea: idea)) != nil
        }
        if intent.settingID == nil, catalog.settings.contains(where: {
            $0.matches(wanted) && binds(intent.pinning(settingID: $0.id))
        }) { return true }
        if intent.companionID == nil, catalog.companions.contains(where: {
            $0.matches(wanted) && binds(intent.pinning(companionID: $0.id))
        }) { return true }
        if intent.discoveryID == nil, catalog.objects.contains(where: {
            $0.matches(wanted) && binds(intent.pinning(discoveryID: $0.id))
        }) { return true }
        return false
    }

    /// The blueprint this intent gets, or a typed failure naming every
    /// blueprint that was ruled out and why. There is no "pick any" branch.
    public func select(
        catalog: ContentCatalog,
        intent: OfflineStoryIntent
    ) throws -> CatalogBlueprint {
        try ranked(catalog: catalog, intent: intent)[0]
    }

    /// The modes a story can actually be built in for this band.
    ///
    /// A mode is offered, and a surprise may land on it, only if its profile
    /// admits at least one beat-authored blueprint written for the band. Nil
    /// band means any band.
    ///
    /// With a safety setting (FAZ 17) the question is asked as a story would
    /// be built: a mode is offered when some blueprint passes `admissible` for
    /// it. A mode the parent's setting empties is not offered, rather than
    /// offered and failing at "Başla".
    public func availableModes(
        catalog: ContentCatalog,
        ageBand: AgeBand?,
        safety: ContentSafety? = nil
    ) -> [StoryMode] {
        StoryMode.allCases.filter { mode in
            guard let profile = catalog.modeProfile(mode) else { return false }
            if let safety {
                let probe = OfflineStoryIntent(
                    childName: "", seed: "available-modes", mode: mode, ageBand: ageBand, safety: safety)
                return !admissible(catalog: catalog, intent: probe).blueprints.isEmpty
            }
            return catalog.blueprints.contains { blueprint in
                blueprint.isBeatAuthored
                    && profile.admits(blueprint)
                    && (ageBand.map { blueprint.ageRange == $0 } ?? true)
            }
        }
    }

    /// Hangi mod hangi yaş bandında kurulabilir — ürünün tanıdığı her bant için.
    ///
    /// Bandın **kendi** blueprint'lerine bakar; içeriği olmayan bir bandın
    /// başka banttan sunulması (`AgeBandResolver.servedBand`) burada yok
    /// sayılır, çünkü soru "bu bant için ne yazıldı?". Boş liste o bant için
    /// hiç içerik yazılmadığı anlamına gelir.
    public func modeCoverage(catalog: ContentCatalog) -> [AgeBand: [StoryMode]] {
        Dictionary(uniqueKeysWithValues: AgeBandResolver.bands.map { band in
            (band, availableModes(catalog: catalog, ageBand: band))
        })
    }

    /// The Masal ailem relations a story can carry in this mode and band.
    ///
    /// A relation is offered when some blueprint the mode admits for the band
    /// has a line at every one of its family moments. The screen shows the
    /// rest as unavailable rather than letting a choice fail at "Başla".
    public func availableFamilyRelations(
        catalog: ContentCatalog,
        mode: StoryMode?,
        ageBand: AgeBand?,
        safety: ContentSafety? = nil
    ) -> [FamilyRelationKind] {
        // No moments means no line ever carries the character: offering it
        // would write a story that never mentions them.
        guard !catalog.familyMoments.isEmpty else { return [] }
        let profile = mode.flatMap { catalog.modeProfile($0) }
        let blueprints = catalog.blueprints.filter { blueprint in
            blueprint.isBeatAuthored
                && (mode == nil ? blueprint.arc == .standard : (profile?.admits(blueprint) ?? false))
                && (ageBand.map { blueprint.ageRange == $0 } ?? true)
                && (safety.map {
                    $0.admits(blueprint: blueprint)
                        && OfflineStoryComposer.safetyGap(in: blueprint, catalog: catalog, safety: $0) == nil
                } ?? true)
        }
        return FamilyRelationKind.allCases.filter { relation in
            blueprints.contains {
                OfflineStoryComposer.familyGap(in: $0, catalog: catalog, relation: relation) == nil
            }
        }
    }

    /// For every blueprint, the relations it cannot carry and the family moment
    /// that stops it. Empty arrays mean the blueprint carries every relation.
    /// The list FAZ 11 hands to the content pipeline.
    public func familyCoverage(catalog: ContentCatalog) -> [ContentID: [FamilyRelationKind: StoryBeat]] {
        var report: [ContentID: [FamilyRelationKind: StoryBeat]] = [:]
        for blueprint in catalog.blueprints where blueprint.isBeatAuthored {
            var gaps: [FamilyRelationKind: StoryBeat] = [:]
            for relation in FamilyRelationKind.allCases {
                if let gap = OfflineStoryComposer.familyGap(
                    in: blueprint, catalog: catalog, relation: relation) {
                    gaps[relation] = gap
                }
            }
            report[blueprint.id] = gaps
        }
        return report
    }

    /// The idea cards that belong under a mode, for a band.
    ///
    /// An idea belongs when one of the families it leans toward serves the
    /// mode. Ideas are optional personalization under a mode; an empty result
    /// means the flow skips straight past them.
    public func storyIdeas(catalog: ContentCatalog, mode: StoryMode, ageBand: AgeBand?) -> [CatalogStoryIdea] {
        guard let profile = catalog.modeProfile(mode) else { return [] }
        return catalog.storyIdeas.filter { idea in
            (ageBand.map { idea.ageRange == $0 } ?? true)
                && idea.preferredFamilies.contains(where: profile.families.contains)
        }
    }

    /// Bu çocuğa, bu modda gerçekten teklif edilebilecek alt seçenekler.
    ///
    /// Alt seçenek bir söz olduğu için (`CatalogStoryTopic`), tutulamayacak bir
    /// söz hiç verilmez: katalogda tanımlı olmak yetmez, o yaş bandında ve o
    /// modda konuyu karşılayan bütün bir masal kurulabilmelidir.
    ///
    /// Kural burada yeniden yazılmıyor, arkadaş kartlarında olduğu gibi
    /// BAĞLAYICIYA soruluyor: bağlanabiliyorsa teklif edilir. İkinci bir kopya
    /// olmadığı için, konu süzgeci yarın değişirse bu liste kendiliğinden
    /// doğru kalır. "Meslekler"i yazıp içeriğini yazmamak, ekranda ölü bir çip
    /// değil, görünmeyen bir çip üretir — §29: kullanıcıya üretemeyeceğimiz
    /// bir şey teklif edilmez.
    ///
    /// **Kurulabilmek yetmez** (22 Ekim 2026): konu, o bantta en az
    /// `CatalogStoryTopic.minimumMechanisms` farklı olay örgüsü mekanizması
    /// kurabilmeli. Tek şekli olan bir konu, aynı masalı farklı hayvanla
    /// tekrar anlatır; bu bir söz değil, bir dekordur. Ölçüldüğünde "Denizin
    /// altı" iki mekanizmayla kalıyordu ve bu kapı onu kendiliğinden
    /// kaldırıyor — üçüncü mekanizma yazıldığı gün kendiliğinden geri gelir.
    public func availableTopics(
        catalog: ContentCatalog,
        intent: OfflineStoryIntent,
        idea: CatalogStoryIdea? = nil
    ) -> [CatalogStoryTopic] {
        guard let mode = intent.mode else { return [] }
        let topics = catalog.storyTopics(for: mode)
        guard !topics.isEmpty else { return [] }

        let (candidates, _) = admissible(catalog: catalog, intent: intent, idea: idea)
        guard !candidates.isEmpty else { return [] }

        let binder = OfflineContentBinder()
        return topics.filter { topic in
            var mechanisms = Set<String>()
            // Olay örgüsü sözünü tutmayan şekil bu konu için sayılmaz. Aynı
            // kural `admissible`'da da işliyor; burada ayrıca süzülüyor çünkü
            // `candidates` konusuz niyetle çıkarıldı ve her konu için
            // yeniden `admissible` çağırmak aynı işi onlarca kez yapardı.
            for blueprint in candidates where topic.rejection(blueprint: blueprint) == nil {
                let probe = OfflineStoryIntent(
                    childName: intent.childName,
                    storyIdeaID: intent.storyIdeaID,
                    seed: intent.seed,
                    mode: intent.mode,
                    ageBand: intent.ageBand,
                    subOption: topic.id.rawValue,
                    family: intent.family,
                    interests: intent.interests,
                    recent: intent.recent,
                    usage: intent.usage,
                    safety: intent.safety
                )
                guard (try? binder.bind(
                    blueprint: blueprint, catalog: catalog, intent: probe, idea: idea)) != nil
                else { continue }
                mechanisms.insert(blueprint.mechanismKey)
                if mechanisms.count >= CatalogStoryTopic.minimumMechanisms { return true }
            }
            return false
        }
    }

    /// The companions worth offering for this intent, best first.
    ///
    /// Step 2 of the flow asks "who should come with us?", and the answer has to
    /// depend on step 1 — otherwise the companion is decoration. A companion is
    /// offered when at least one admissible blueprint would accept it, which is
    /// why a literal-minded rabbit never appears for a story about misreading
    /// the evidence: the blueprint that tells that story forbids it.
    public func companionCandidates(
        catalog: ContentCatalog,
        intent: OfflineStoryIntent,
        idea: CatalogStoryIdea?
    ) -> [CatalogCompanion] {
        let (candidates, _) = admissible(catalog: catalog, intent: intent, idea: idea)
        guard !candidates.isEmpty else { return [] }

        let preferred = Set(idea?.preferredFamilies ?? [])
        let leaning = candidates.filter { $0.family.map(preferred.contains) ?? false }
        let pool = leaning.isEmpty ? candidates : leaning

        // Bir arkadaş, onunla BÜTÜN bir hikâye kurulabiliyorsa teklif edilir.
        //
        // Eksenlere tek tek bakmak yetmiyordu ve iki ayrı kusur üretti. İlki:
        // yalnızca yeteneğe bakılıyor, kadro atlanıyordu — "yardıma ihtiyacı
        // olan birini bulalım" kartı, o rolü oynayamayan bir tilkiyi teklif
        // ediyordu. İkincisi daha ince: bir blueprint arkadaşı kabul edip,
        // fikrin istediği keşfi kabul etmeyebiliyor. Yunus "gizemli bir işaret"
        // kartında böyle çıkıyordu — onu kabul eden blueprint o keşfi
        // kabul etmiyordu, ve eksenleri ayrı ayrı denetleyen hiçbir kontrol
        // bunu göremez.
        //
        // Bu yüzden kural yeniden yazılmıyor, BİNDER'A SORULUYOR: bağlanabiliyor
        // mu? Reddi "teklif etme" demek. Kuralın ikinci bir kopyası olmadığı
        // için de bağlama kuralları değiştiğinde bu ekran kendiliğinden
        // doğru kalıyor.
        //
        // Çocuğun gördüğü her kart seçilebilir olmalı: seçildiğinde çalışmayan
        // bir kart, verdiği sözü sessizce başka bir hikâyeye çeviriyor.
        let binder = OfflineContentBinder()
        return catalog.companions.filter { companion in
            pool.contains { blueprint in
                let probe = OfflineStoryIntent(
                    childName: intent.childName,
                    storyIdeaID: intent.storyIdeaID,
                    companionID: companion.id,
                    seed: intent.seed,
                    mode: intent.mode,
                    ageBand: intent.ageBand,
                    subOption: intent.subOption,
                    family: intent.family,
                    interests: intent.interests,
                    recent: intent.recent,
                    usage: intent.usage,
                    safety: intent.safety
                )
                return (try? binder.bind(
                    blueprint: blueprint, catalog: catalog, intent: probe, idea: idea)) != nil
            }
        }
        .sorted { $0.id.rawValue < $1.id.rawValue }
    }
}
