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
