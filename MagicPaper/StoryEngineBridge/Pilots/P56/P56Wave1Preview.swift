import Foundation
import StoryEngine

/// The expansion archives are only opened after an explicit Debug launch flag.
/// `-mpP56Wave1Preview YES` adds Wave 1 (12 books per friend and mode);
/// `-mpP56Wave2Preview YES` adds Wave 1 and Wave 2 (18 books per friend and mode).
final class P56Wave1Preview {
    static let version = P56Wave1Candidate.packageVersion
    static let digest = "347231916ea8a8d48b133c123390e9ed1ff56318ce12ecbe4372bfadc04690bc"
    static let behavior = P56Wave1Candidate.behaviorID
    static let wave2Version = P56Wave1Candidate.wave2PackageVersion
    static let wave2Digest = "212e7a408d45756ed6c39c58f38be8e7031fce42068a581fb3795517cc47afeb"
    static let wave2Behavior = P56Wave1Candidate.wave2BehaviorID

    static let shared: P56Wave1Preview? = {
        #if DEBUG
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: "mpP56Wave2Preview") { return P56Wave1Preview(includesWave2: true) }
        guard defaults.bool(forKey: "mpP56Wave1Preview") else { return nil }
        return P56Wave1Preview()
        #else
        return nil
        #endif
    }()

    let includesWave2: Bool
    private let lock = NSLock()
    private var cached: Result<P56Wave1Candidate, Error>?

    init(includesWave2: Bool = false) {
        self.includesWave2 = includesWave2
    }

    /// The bundled payloads this preview opens, in order: (version, digest, behavior).
    var payloads: [(version: String, digest: String, behavior: String)] {
        let wave1 = (version: Self.version, digest: Self.digest, behavior: Self.behavior)
        let wave2 = (version: Self.wave2Version, digest: Self.wave2Digest, behavior: Self.wave2Behavior)
        return includesWave2 ? [wave1, wave2] : [wave1]
    }

    func load(base: P56Package) throws -> P56Wave1Candidate {
        lock.lock()
        defer { lock.unlock() }
        if let cached { return try cached.get() }
        let result = Result {
            var expansions: [P56Wave1Candidate.Expansion] = []
            for payload in payloads {
                guard let url = Bundle.main.url(forResource: payload.version + ".p56payload", withExtension: "json") else {
                    throw P56BundledSource.SourceError.missingResource
                }
                expansions.append(.init(payload: try Data(contentsOf: url), expectedSHA256: payload.digest))
            }
            let candidate = try P56Wave1Candidate(base: base, expansions: expansions)
            let store = P56SnapshotStore(root: P56BundledSource.defaultStoreDirectory)
            for (payload, expansion) in zip(payloads, expansions) {
                let reference = P56SourceReference(packageVersion: payload.version, payloadSHA256: payload.digest,
                                                   engineBehaviorID: payload.behavior)
                try store.save(data: expansion.payload, reference: reference)
            }
            return candidate
        }
        cached = result
        return try result.get()
    }
}
