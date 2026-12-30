import Foundation
import OSLog

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "LocalDataEraser")

/// Removes a family's data from this device: "Tüm verileri sil", signing out
/// and deleting the account all end here (FAZ 16), so the three cannot drift
/// apart on what "everything" means.
///
/// Device preferences (reading size, haptics, reminder time) stay: they are
/// the device's, not the family's. Downloaded content (FAZ 15) stays too; it
/// holds nothing about anyone.
@MainActor
enum LocalDataEraser {
    /// The family's UserDefaults keys that are not per child.
    static let defaultsKeys = [
        "stories", "user_profiles", "current_profile_id",
        "mp_favoriteStoryIDs", MPFavorites.addedKey, "mp_readDays", "mp_readSeconds",
        "mp_approvedStoryIDs", "mp_classicTodayID", "mp_classicTodayDay", MPWelcome.pendingKey,
        MPWelcome.continueAfterSignInKey, MPWelcome.signInFirstKey, FirstRunView.firstStoryIDKey,
    ]

    /// Engine folders under `Documents/StoryEngine` that hold a family's
    /// records and have no store of their own to erase them.
    static let engineFolders = ["Stories", "Jobs", "Requests", "Characters"]

    static func eraseFamilyData(keepingOnboarding: Bool, defaults: UserDefaults = .standard) {
        for key in defaultsKeys { defaults.removeObject(forKey: key) }
        // Reading ledgers are per child; their keys carry the profile id.
        MPStreak.eraseAllLedgers(in: defaults)
        MPBadgeStore.eraseAll(in: defaults)
        let childKeyPrefixes = [
            "mp_avatarColor_", MPStarWalletStore.keyPrefix, HeroLookStore.keyPrefix, MPExtraTime.keyPrefix,
            MPPlayTime.keyPrefix,
            SpecialDayStore.keyPrefix, "read_history_", "mp_family_membership_",
            StoryGenerationManager.undecodableBackupPrefix, "mp_classicToday.", "mp_classicProgress.",
        ]
        for key in defaults.dictionaryRepresentation().keys
        where childKeyPrefixes.contains(where: { key.hasPrefix($0) }) {
            defaults.removeObject(forKey: key)
        }
        ClassicProgressStore.shared.invalidateCache()
        AvatarStore.eraseAll()
        FamilyCharacterStore.eraseAll()
        StorySeriesStore.eraseAll()
        try? CatalogSnapshotStore.shared.eraseAll()
        OfflineStoryService.shared.resetSourceCache()
        defaults.removeObject(forKey: SeriesClock.highWaterKey)
        StoryUsageStore.eraseAll()
        StoryGameHistoryStore().eraseAll()
        ReadingEventQueue.eraseAll()
        DailyStoryManager.shared.eraseReadingState()
        LibraryPersistence.eraseAll()
        MPFavorites.shared.reload()
        for folder in engineFolders {
            if let url = StoryEngineStorage.directory(folder) { try? FileManager.default.removeItem(at: url) }
        }
        eraseDocumentsFiles()
        VoiceRecordingStore.shared.eraseLocal()
        // The account's bookkeeping on this device.
        SyncLedgerStore().erase()
        ParentConsentStore(defaults: defaults).erase()
        // Büyük şifresi ailenindir: silinince ya da çıkış yapılınca yeniden kurulur.
        if defaults == .standard {
            ParentAccess.shared.erase()
            MPSettingsStore.shared.childLimits = [:]
        }
        // Widget'ların kaydı (FAZ 19): masal başlıkları ve okuma günleri.
        MPSurfaceSync.erase()
        MPSleepActivity.endAll()

        // What the screens hold in memory goes with what was on disk; the
        // empty library write also clears the library's file copy.
        StoryGenerationManager.shared.resetAfterErase()
        ProfileManager.shared.resetAfterErase(keepingOnboarding: keepingOnboarding)
        logger.debug("Aile verisi cihazdan silindi")
    }

    /// Profile photos (`profile_<UUID>.jpg`) and the old pipeline's story
    /// images (`Documents/Stories`).
    private static func eraseDocumentsFiles() {
        let manager = FileManager.default
        guard let documents = manager.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let names = (try? manager.contentsOfDirectory(atPath: documents.path)) ?? []
        for name in names where name.hasPrefix("profile_") && name.hasSuffix(".jpg") {
            try? manager.removeItem(at: documents.appendingPathComponent(name))
        }
        let images = documents.appendingPathComponent("Stories", isDirectory: true)
        for name in (try? manager.contentsOfDirectory(atPath: images.path)) ?? [] {
            try? manager.removeItem(at: images.appendingPathComponent(name))
        }
    }
}
