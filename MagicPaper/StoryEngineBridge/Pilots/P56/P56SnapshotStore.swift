import Foundation
import CryptoKit
import StoryEngine

/// Explicitly injected internal source archive. Never reads the production
/// catalog or stores a child's rendered pages, name or appearance.
struct P56SnapshotStore {
    enum StoreError: Error { case missing, corrupt, unsupported }

    let root: URL
    var writeAtomically: (Data, URL) throws -> Void = { try $0.write(to: $1, options: .atomic) }

    func save(payload: Data, expectedSHA256: String) throws -> P56SourceReference {
        guard Self.digest(payload) == expectedSHA256 else { throw StoreError.corrupt }
        let package = try P56PackageLoader.load(payload: payload, expectedSHA256: expectedSHA256)
        try save(data: payload, reference: package.sourceReference)
        return package.sourceReference
    }

    /// Archives bytes that a loader has already verified and decoded into
    /// `reference`: only the hash is checked, nothing is decoded again. An
    /// archived file is kept if its bytes still hash to the reference and
    /// replaced if they do not.
    func save(data: Data, reference: P56SourceReference) throws {
        guard Self.digest(data) == reference.payloadSHA256 else { throw StoreError.corrupt }
        let destination = try url(for: reference)
        if let existing = try? Data(contentsOf: destination), Self.digest(existing) == reference.payloadSHA256 {
            return
        }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try writeAtomically(data, destination)
        guard let written = try? Data(contentsOf: destination),
              Self.digest(written) == reference.payloadSHA256 else { throw StoreError.corrupt }
    }

    func load(_ reference: P56SourceReference) throws -> P56Package {
        guard !Self.isExpansion(reference) else { throw StoreError.unsupported }
        let location = try url(for: reference)
        guard FileManager.default.fileExists(atPath: location.path) else { throw StoreError.missing }
        let bytes = try Data(contentsOf: location)
        guard Self.digest(bytes) == reference.payloadSHA256 else { throw StoreError.corrupt }
        let package = try P56PackageLoader.load(payload: bytes, expectedSHA256: reference.payloadSHA256)
        guard package.sourceReference == reference else { throw StoreError.corrupt }
        return package
    }

    func loadWave1(_ reference: P56SourceReference, base: P56Package) throws -> P56Wave1Candidate {
        guard reference.packageVersion == P56Wave1Preview.version,
              reference.engineBehaviorID == P56Wave1Preview.behavior else { throw StoreError.unsupported }
        let location = try url(for: reference)
        guard FileManager.default.fileExists(atPath: location.path) else { throw StoreError.missing }
        let bytes = try Data(contentsOf: location)
        guard Self.digest(bytes) == reference.payloadSHA256 else { throw StoreError.corrupt }
        return try P56Wave1Candidate(base: base, payload: bytes, expectedSHA256: reference.payloadSHA256)
    }

    /// Reopens v4 with the archived expansion payloads named by `references`
    /// (Wave 1, or Wave 1 and Wave 2), each verified against its digest.
    func loadExpansions(_ references: [P56SourceReference], base: P56Package) throws -> P56Wave1Candidate {
        guard !references.isEmpty, references.allSatisfy(Self.isExpansion) else { throw StoreError.unsupported }
        let expansions = try references.map { reference -> P56Wave1Candidate.Expansion in
            let location = try url(for: reference)
            guard FileManager.default.fileExists(atPath: location.path) else { throw StoreError.missing }
            let bytes = try Data(contentsOf: location)
            guard Self.digest(bytes) == reference.payloadSHA256 else { throw StoreError.corrupt }
            return .init(payload: bytes, expectedSHA256: reference.payloadSHA256)
        }
        return try P56Wave1Candidate(base: base, expansions: expansions)
    }

    private static func isExpansion(_ reference: P56SourceReference) -> Bool {
        P56Wave1Candidate.isExpansion(packageVersion: reference.packageVersion,
                                      engineBehaviorID: reference.engineBehaviorID)
    }

    private func url(for reference: P56SourceReference) throws -> URL {
        let historical = ["five-friends-56-runtime-v1", "five-friends-56-runtime-v2",
                          "five-friends-56-runtime-v3", "five-friends-56-runtime-v4",
                          "five-friends-56-runtime-v5"].contains(reference.packageVersion)
            && reference.engineBehaviorID == "offline-p56-v1"
        let preview = Self.isExpansion(reference)
        guard reference.schemaVersion == 1, historical || preview else { throw StoreError.unsupported }
        let digest = reference.payloadSHA256
        guard digest.utf8.count == 64,
              digest.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }) else {
            throw StoreError.corrupt
        }
        return root.appendingPathComponent(digest + ".p56catalog")
    }

    private static func digest(_ bytes: Data) -> String {
        SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
    }
}
