/// Tracks classifications of one collection in Wave 1's L5 structure.
/// The input is an ordered, source-reviewed account of the actions, including
/// any actions that undo a classification.
struct P56Regrouping {
    enum Event: Equatable {
        case introduce(collection: String)
        case childSorts(collection: String, by: String)
        case groupsMixed(collection: String)
        case itemRemoved(collection: String, item: String)
        case itemReturned(collection: String, item: String, toOriginalGroup: Bool)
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
        case incompleteCollection
        case invalidItem
        case itemAlreadyRemoved
        case itemNotRemoved
    }

    private var collection: String?
    private var activeCriterion: String?
    private var sortedCriteria: Set<String> = []
    private var removedItems: Set<String> = []

    private(set) var childComparedClassifications = false

    mutating func apply(_ event: Event) throws {
        switch event {
        case .introduce(let id):
            guard collection == nil else { throw InvalidTransition.repeatedIntroduction }
            guard !id.isEmpty else { throw InvalidTransition.missingCollection }
            collection = id
        case .childSorts(let id, let criterion):
            try requireCollection(id)
            try requireCompleteCollection()
            guard !criterion.isEmpty else { throw InvalidTransition.emptyCriterion }
            activeCriterion = criterion
            sortedCriteria.insert(criterion)
        case .groupsMixed(let id):
            try requireCollection(id)
            activeCriterion = nil
        case .itemRemoved(let id, let item):
            try requireCollection(id)
            guard !item.isEmpty else { throw InvalidTransition.invalidItem }
            guard removedItems.insert(item).inserted else { throw InvalidTransition.itemAlreadyRemoved }
        case .itemReturned(let id, let item, let toOriginalGroup):
            try requireCollection(id)
            guard removedItems.remove(item) != nil else { throw InvalidTransition.itemNotRemoved }
            if !toOriginalGroup { activeCriterion = nil }
        case .childObservesGroups(let id, let criterion):
            try requireCollection(id)
            try requireCompleteCollection()
            guard activeCriterion == criterion else { throw InvalidTransition.inactiveClassification }
        case .childComparesClassifications(let id):
            try requireCollection(id)
            try requireCompleteCollection()
            guard activeCriterion != nil else { throw InvalidTransition.inactiveClassification }
            guard sortedCriteria.count >= 2 else { throw InvalidTransition.noSecondClassification }
            childComparedClassifications = true
        }
    }

    private func requireCompleteCollection() throws {
        guard removedItems.isEmpty else { throw InvalidTransition.incompleteCollection }
    }

    private func requireCollection(_ id: String) throws {
        guard let collection else { throw InvalidTransition.missingCollection }
        guard collection == id else { throw InvalidTransition.unexpectedCollection }
    }
}
