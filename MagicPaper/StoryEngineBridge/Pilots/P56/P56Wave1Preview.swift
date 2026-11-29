import Foundation
import StoryEngine

/// The Wave 1 archive is only opened after an explicit Debug launch flag.
final class P56Wave1Preview {
    static let version = "p56-wave1-text-candidate-v1"
    static let digest = "5f1dbce3b55783336b9f2ed94d8832fba2ce980287e92466e46128624bd24a89"
    static let behavior = "offline-p56-wave1-candidate-v1"

    static let shared: P56Wave1Preview? = {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "mpP56Wave1Preview") else { return nil }
        return P56Wave1Preview()
        #else
        return nil
        #endif
    }()

    private let lock = NSLock()
    private var cached: Result<P56Wave1Candidate, Error>?

    func load(base: P56Package) throws -> P56Wave1Candidate {
        lock.lock()
        defer { lock.unlock() }
        if let cached { return try cached.get() }
        let result = Result {
            guard let url = Bundle.main.url(forResource: Self.version + ".p56payload", withExtension: "json") else {
                throw P56BundledSource.SourceError.missingResource
            }
            let bytes = try Data(contentsOf: url)
            let candidate = try P56Wave1Candidate(base: base, payload: bytes, expectedSHA256: Self.digest)
            let reference = P56SourceReference(packageVersion: Self.version, payloadSHA256: Self.digest,
                                               engineBehaviorID: Self.behavior)
            try P56SnapshotStore(root: P56BundledSource.defaultStoreDirectory).save(data: bytes, reference: reference)
            return candidate
        }
        cached = result
        return try result.get()
    }
}
