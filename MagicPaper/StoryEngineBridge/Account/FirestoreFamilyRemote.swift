import Foundation
import OSLog
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "FirebaseBackend")

/// Firebase set-up for the account (FAZ 16). Called once, right after
/// `FirebaseApp.configure()`.
///
/// No Firebase Analytics, no Crashlytics (Kids kategorisi; plan kararı).
/// Firestore keeps no disk cache: the device's own stores are the offline
/// copy, and a second copy of a child's stories in Firestore's cache would be
/// one more place to forget when the account is deleted.
enum FirebaseBackend {
    /// DEBUG only: `-MPFirebaseEmulator <host>` points Auth and Firestore at
    /// the local emulator (`firebase/` in the repository). Never in Release.
    static var emulatorHost: String? {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "MPFirebaseEmulator").flatMap { $0.isEmpty ? nil : $0 }
        #else
        return nil
        #endif
    }

    static func configure() {
        let settings = FirestoreSettings()
        settings.cacheSettings = MemoryCacheSettings()
        if let host = emulatorHost {
            settings.host = "\(host):8080"
            settings.isSSLEnabled = false
            Auth.auth().useEmulator(withHost: host, port: 9099)
            Storage.storage().useEmulator(withHost: host, port: 9199)
            logger.notice("Firebase emülatörü kullanılıyor")
        }
        Firestore.firestore().settings = settings
    }
}

/// `families/{uid}/{collection}/{id}`: one document per record.
///
/// Fields: `payload` (the record's JSON, absent for a deletion), `deleted`,
/// `updatedAt` (writer's clock, ms), `serverUpdatedAt` (server time, the pull
/// mark), `schemaVersion`. `firebase/firestore.rules` checks the same shape.
struct FirestoreFamilyRemote: FamilyRemote {
    static let schemaVersion = 1
    static let consentsCollection = "consents"
    let uid: String

    private var family: DocumentReference {
        Firestore.firestore().collection("families").document(uid)
    }

    func pull(since highWater: [String: Date]) async throws -> [RemoteSyncRecord] {
        var records: [RemoteSyncRecord] = []
        for collection in SyncCollection.allCases {
            var query: Query = family.collection(collection.rawValue)
            if let mark = highWater[collection.rawValue] {
                query = query.whereField("serverUpdatedAt", isGreaterThan: Timestamp(date: mark))
            }
            // From the server, never a cache: a sync that reads its own
            // cache believes it is up to date.
            let snapshot: QuerySnapshot
            do {
                snapshot = try await query.getDocuments(source: .server)
            } catch _ where collection.isIsolated {
                // E4: a rule not yet deployed refuses this collection alone.
                // Nothing is read from it this time; its mark does not move.
                continue
            }
            for document in snapshot.documents {
                let data = document.data()
                let deleted = data["deleted"] as? Bool ?? false
                records.append(RemoteSyncRecord(
                    key: SyncKey(collection: collection, id: document.documentID),
                    payload: deleted ? nil : data["payload"] as? String,
                    updatedAt: (data["updatedAt"] as? NSNumber)?.int64Value ?? 0,
                    serverUpdatedAt: (data["serverUpdatedAt"] as? Timestamp)?.dateValue()))
            }
        }
        return records
    }

    /// Writes the records. The isolated collections (E4) go last, each in
    /// batches of its own, so a refusal of one never undoes the others; the
    /// refused ones are reported as a `SyncRejection` after the rest is in.
    func push(_ records: [RemoteSyncRecord]) async throws {
        let (core, isolated) = SyncPushPlan.split(records)
        try await write(core)
        var refused: Set<SyncCollection> = []
        for (collection, group) in isolated {
            do {
                try await write(group)
            } catch {
                refused.insert(collection)
            }
        }
        if !refused.isEmpty { throw SyncRejection(collections: refused) }
    }

    private func write(_ records: [RemoteSyncRecord]) async throws {
        let db = Firestore.firestore()
        for chunk in stride(from: 0, to: records.count, by: 400).map({ Array(records[$0..<min($0 + 400, records.count)]) }) {
            let batch = db.batch()
            for record in chunk {
                var fields: [String: Any] = [
                    "deleted": record.deleted,
                    "updatedAt": NSNumber(value: record.updatedAt),
                    "serverUpdatedAt": FieldValue.serverTimestamp(),
                    "schemaVersion": Self.schemaVersion,
                ]
                // A deleted record keeps no content on the server: the
                // tombstone is only there so other devices delete theirs.
                if let payload = record.payload { fields["payload"] = payload }
                batch.setData(fields, forDocument: family.collection(record.key.collection.rawValue)
                    .document(record.key.id))
            }
            try await batch.commit()
        }
    }

    func deleteRecordings(recordedBy memberID: String) async throws {
        let collection = family.collection(SyncCollection.recordings.rawValue)
        let snapshot = try await collection.getDocuments(source: .server)
        for document in snapshot.documents {
            guard let payload = document.data()["payload"] as? String,
                  var set = try? JSONDecoder().decode(VoiceRecordingSet.self, from: Data(payload.utf8)) else { continue }
            let pages = set.pageIndexes.filter { set.by?[String($0)] == memberID }
            guard !pages.isEmpty else { continue }
            for page in pages {
                let file = Storage.storage().reference(withPath: "families/\(uid)/voice/\(document.documentID)/\(page).m4a")
                try await Self.deleteIfPresent(file)
                set.pages[String(page)] = nil
                set.by?[String(page)] = nil
            }
            let remaining = set.isEmpty ? nil : String(decoding: try JSONEncoder().encode(set), as: UTF8.self)
            try await write([.init(key: .init(collection: .recordings, id: document.documentID),
                                   payload: remaining, updatedAt: SyncPlanner.milliseconds(Date()),
                                   serverUpdatedAt: nil)])
        }
    }

    func deleteEverything() async throws {
        // Ses kayıtları (FAZ 18) önce: Firestore'daki `recordings` kaydı
        // gittikten sonra hangi dosyaların kaldığını bilen kalmaz.
        try await Self.deleteFolder(Storage.storage().reference(withPath: "families/\(uid)/voice"))
        let db = Firestore.firestore()
        // Ailenin paylaşım bağlantıları (FAZ 18): açık belge ve ses kopyaları.
        let shares = try await family.collection("shares").getDocuments(source: .server)
        for share in shares.documents {
            // Ses kopyaları açık belge silinmeden: kural ona bakarak izin verir.
            for key in share.data()["audio"] as? [String] ?? [] {
                do {
                    try await Storage.storage().reference(withPath: "shares/\(share.documentID)/\(key).m4a").delete()
                } catch {
                    // A previous attempt may already have deleted this object.
                    let failure = error as NSError
                    guard failure.domain == StorageErrorDomain,
                          failure.code == StorageErrorCode.objectNotFound.rawValue else { throw error }
                }
            }
            // Açık belge silinemezse liste satırı da kalır: yeniden denenince bulunur.
            try await db.collection("shares").document(share.documentID).delete()
            try await share.reference.delete()
        }
        for name in ["settings", "voiceConsents"] {
            for document in try await family.collection(name).getDocuments(source: .server).documents {
                try await document.reference.delete()
            }
        }
        let names = SyncCollection.allCases.map(\.rawValue) + [Self.consentsCollection]
        let isolated = Set(SyncCollection.allCases.filter(\.isIsolated).map(\.rawValue))
        for name in names {
            let snapshot: QuerySnapshot
            do {
                snapshot = try await family.collection(name).getDocuments(source: .server)
            } catch _ where isolated.contains(name) {
                // A refused collection holds nothing the server let in.
                continue
            }
            for chunk in stride(from: 0, to: snapshot.documents.count, by: 400)
                .map({ Array(snapshot.documents[$0..<min($0 + 400, snapshot.documents.count)]) }) {
                let batch = db.batch()
                chunk.forEach { batch.deleteDocument($0.reference) }
                try await batch.commit()
            }
        }
        try await family.delete()
    }

    /// Bir Storage klasörünü alt klasörleriyle siler. Yoksa hiçbir şey yapmaz.
    static func deleteFolder(_ folder: StorageReference) async throws {
        let listing = try await folder.listAll()
        for item in listing.items { try await deleteIfPresent(item) }
        for prefix in listing.prefixes { try await deleteFolder(prefix) }
    }

    private static func deleteIfPresent(_ object: StorageReference) async throws {
        do {
            try await object.delete()
        } catch {
            let failure = error as NSError
            guard failure.domain == StorageErrorDomain,
                  failure.code == StorageErrorCode.objectNotFound.rawValue else { throw error }
        }
    }

    func recordConsent(_ record: ConsentRecord) async throws {
        // `setData` on a version that exists is refused by the rules (a
        // consent is written once); the merge-free create is the point.
        try await family.collection(Self.consentsCollection).document(record.version).setData([
            "version": record.version,
            "acceptedAt": FieldValue.serverTimestamp(),
            "clientAcceptedAt": NSNumber(value: SyncPlanner.milliseconds(record.acceptedAt)),
            "shareUsageData": record.shareUsageData,
        ])
    }

    func consent(version: String) async throws -> ConsentRecord? {
        let document = try await family.collection(Self.consentsCollection).document(version)
            .getDocument(source: .server)
        guard document.exists, let data = document.data() else { return nil }
        let millis = (data["clientAcceptedAt"] as? NSNumber)?.doubleValue ?? 0
        return ConsentRecord(
            version: version,
            acceptedAt: (data["acceptedAt"] as? Timestamp)?.dateValue() ?? Date(timeIntervalSince1970: millis / 1000),
            shareUsageData: data["shareUsageData"] as? Bool ?? false)
    }
}

/// `readingEvents/{auto}`: create-only, no account id, no reads.
struct FirestoreReadingEventSink: ReadingEventSink {
    func send(_ events: [ReadingEventWire]) async throws {
        let db = Firestore.firestore()
        let batch = db.batch()
        for event in events {
            batch.setData(event.fields, forDocument: db.collection("readingEvents").document())
        }
        try await batch.commit()
    }
}
