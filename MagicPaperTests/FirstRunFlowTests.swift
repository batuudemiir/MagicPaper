import AVFoundation
import XCTest
@testable import MagicPaper

/// Faz 8: ilk açılış sırası. "Önce masal" bayrağı kapalıyken bugünkü sıra,
/// açıkken giriş ilk masaldan sonra.
final class FirstRunFlowTests: XCTestCase {

    private func inputs(signedIn: Bool = false, hasProfiles: Bool = false, storyFirst: Bool = false) -> AppGate.Inputs {
        AppGate.Inputs(onboardingDone: true, signedIn: signedIn, deferredSignIn: false,
                       consentCurrent: signedIn, restoreSettled: true,
                       hasProfiles: hasProfiles, hasCurrentProfile: hasProfiles, storyFirst: storyFirst)
    }

    func testAnimatedIntroOnlyShowsOnNewInstall() {
        let suite = "FirstRunFlowTests.intro"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }

        XCTAssertTrue(MPWelcome.shouldShowIntro(onboardingDone: false, enabled: true, defaults: defaults))
        XCTAssertFalse(MPWelcome.shouldShowIntro(onboardingDone: true, enabled: true, defaults: defaults))
        XCTAssertFalse(MPWelcome.shouldShowIntro(onboardingDone: false, enabled: false, defaults: defaults))
        defaults.set(true, forKey: "mp_splash_seen")
        XCTAssertFalse(MPWelcome.shouldShowIntro(onboardingDone: false, enabled: true, defaults: defaults))
        defaults.removeObject(forKey: "mp_splash_seen")
        defaults.set(true, forKey: MPWelcome.introSeenKey)
        XCTAssertFalse(MPWelcome.shouldShowIntro(onboardingDone: false, enabled: true, defaults: defaults))
    }

    func testIntroFilmPlaysOnceAndNeverUnderReduceMotion() {
        XCTAssertTrue(IntroFilm.plays(firstLaunch: true, reduceMotion: false, available: true))
        XCTAssertFalse(IntroFilm.plays(firstLaunch: false, reduceMotion: false, available: true))
        XCTAssertFalse(IntroFilm.plays(firstLaunch: true, reduceMotion: true, available: true))
        XCTAssertFalse(IntroFilm.plays(firstLaunch: true, reduceMotion: false, available: false))
    }

    func testIntroFilmIsInTheAppAndPlayable() async throws {
        let asset = AVURLAsset(url: try XCTUnwrap(IntroFilm.url))
        let playable = try await asset.load(.isPlayable)
        XCTAssertTrue(playable)
        let length = try await asset.load(.duration).seconds
        XCTAssertEqual(length, 66, accuracy: 0.5)
        let voices = try await asset.loadTracks(withMediaType: .audio)
        XCTAssertFalse(voices.isEmpty)
    }

    /// iPhone 16'da ekranı doldurur, iPhone SE'de altyazı kesilmesin diye sığdırılır.
    func testIntroFilmNeverCropsSubtitles() {
        XCTAssertEqual(IntroFilm.gravity(for: CGSize(width: 393, height: 852)), .resizeAspectFill)
        XCTAssertEqual(IntroFilm.gravity(for: CGSize(width: 440, height: 956)), .resizeAspectFill)
        XCTAssertEqual(IntroFilm.gravity(for: CGSize(width: 375, height: 667)), .resizeAspect)
    }

    /// Film başta güvenli alanın dışıyla birlikte her yeri örter, tepe alttan açar,
    /// sonda filmden bir şey kalmaz.
    func testFilmCoversTheScreenUntilTheHillRises() {
        let safe = CGRect(x: 0, y: 0, width: 393, height: 759)
        func covers(_ progress: CGFloat, _ x: CGFloat, _ y: CGFloat) -> Bool {
            FilmAboveHill(progress: progress).path(in: safe).contains(CGPoint(x: x, y: y), eoFill: true)
        }
        for x in [0, 196, 392] as [CGFloat] {
            for y in [-59, 380, 792] as [CGFloat] {
                XCTAssertTrue(covers(0, x, y), "başta \(x), \(y)")
                XCTAssertFalse(covers(1, x, y), "sonda \(x), \(y)")
            }
        }
        XCTAssertFalse(covers(0.5, 196, 792))
        XCTAssertTrue(covers(0.5, 196, -59))
        // Son kareye kadar köşelerde film atlaması olmaz.
        XCTAssertFalse(covers(0.999, 0, -59))
        XCTAssertFalse(covers(0.999, 392, -59))
    }

    func testFlagOffKeepsSignInBeforeTheChild() {
        XCTAssertEqual(AppGate.resolve(inputs()), .signIn)
        XCTAssertEqual(AppGate.resolve(inputs(hasProfiles: true)), .signIn)
        var signedIn = inputs(signedIn: true)
        signedIn.consentCurrent = false
        XCTAssertEqual(AppGate.resolve(signedIn), .consent)
        signedIn.consentCurrent = true
        XCTAssertEqual(AppGate.resolve(signedIn), .createProfile)
    }

    func testStoryFirstLetsTheChildInBeforeSignIn() {
        XCTAssertEqual(AppGate.resolve(inputs(storyFirst: true)), .createProfile)
        XCTAssertEqual(AppGate.resolve(inputs(hasProfiles: true, storyFirst: true)), .app)
    }

    func testAfterTheFirstStorySignInIsAsked() {
        // İlk masal bitince `storyFirst` düşer: giriş sorulur, masal kaybolmaz.
        XCTAssertEqual(AppGate.resolve(inputs(hasProfiles: true, storyFirst: false)), .signIn)
    }

    @MainActor
    func testClosingTheFirstStoryReaderLeadsToSignIn() {
        // "Önce masal" (15 Aralık 2026): sonuna kadar okunmasa da okuyucu
        // kapanınca hesap oluşturma gelir.
        let defaults = UserDefaults.standard
        let before = defaults.object(forKey: MPWelcome.firstStoryDoneKey)
        defer { defaults.set(before, forKey: MPWelcome.firstStoryDoneKey) }
        defaults.removeObject(forKey: MPWelcome.firstStoryDoneKey)

        let app = MPAppState()
        app.signInAfterReader = true
        app.runAfterReader()
        XCTAssertTrue(defaults.bool(forKey: MPWelcome.firstStoryDoneKey))
        XCTAssertFalse(app.signInAfterReader)
    }

    func testSignedInParentsAreUnaffected() {
        XCTAssertEqual(AppGate.resolve(inputs(signedIn: true, hasProfiles: true, storyFirst: true)), .app)
    }

    func testStoryFirstIsOffByDefault() {
        let defaults = UserDefaults(suiteName: "FirstRunFlowTests")!
        defaults.removePersistentDomain(forName: "FirstRunFlowTests")
        XCTAssertFalse(MPRemoteFlags.value(.storyBeforeAccount, default: false, defaults: defaults))
    }

    func testTrustCopyStaysTrue() {
        // Yalnızca doğru olan söylenir: "yapay zeka" ve hız iddiası yok.
        let copy = OnboardingCopy.trust.lowercased()
        XCTAssertFalse(copy.contains("yapay zeka"))
        XCTAssertFalse(copy.contains("anında"))
        XCTAssertTrue(copy.contains("reklam yok"))
    }
}
