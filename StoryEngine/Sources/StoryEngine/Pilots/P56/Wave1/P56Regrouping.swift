/// Tracks classifications of one collection in Wave 1's L5 structure.
/// The input is an ordered, source-reviewed account of the actions, including
/// any actions that undo a classification.
struct P56Regrouping {
    enum Event: Equatable {
        case introduce(collection: String)
        case childSorts(collection: String, by: String)
        case groupsMixed(collection: String)
        case childObservesGroups(collection: String, by: String)
        case childComparesClassifications(collection: String)
    }

    enum InvalidTransition: Error, Equatable {
        case missingCollection
        case unexpectedCollection
        case repeatedIntroduction
        case emptyCriterion
        case inactiveClassification
        case noSecondClassification
    }

    private var collection: String?
    private var activeCriterion: String?
    private var sortedCriteria: Set<String> = []

    private(set) var childComparedClassifications = false

    mutating func apply(_ event: Event) throws {
        switch event {
        case .introduce(let id):
            guard collection == nil else { throw InvalidTransition.repeatedIntroduction }
            guard !id.isEmpty else { throw InvalidTransition.missingCollection }
            collection = id
        case .childSorts(let id, let criterion):
            try requireCollection(id)
            guard !criterion.isEmpty else { throw InvalidTransition.emptyCriterion }
            activeCriterion = criterion
            sortedCriteria.insert(criterion)
        case .groupsMixed(let id):
            try requireCollection(id)
            activeCriterion = nil
        case .childObservesGroups(let id, let criterion):
            try requireCollection(id)
            guard activeCriterion == criterion else { throw InvalidTransition.inactiveClassification }
        case .childComparesClassifications(let id):
            try requireCollection(id)
            guard activeCriterion != nil else { throw InvalidTransition.inactiveClassification }
            guard sortedCriteria.count >= 2 else { throw InvalidTransition.noSecondClassification }
            childComparedClassifications = true
        }
    }

    private func requireCollection(_ id: String) throws {
        guard let collection else { throw InvalidTransition.missingCollection }
        guard collection == id else { throw InvalidTransition.unexpectedCollection }
    }
}
