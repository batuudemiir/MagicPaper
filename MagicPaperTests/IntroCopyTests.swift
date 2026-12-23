import XCTest
import UIKit
@testable import MagicPaper

@MainActor
final class IntroCopyTests: XCTestCase {
    func testCopyMakesNoSpeedOrAIClaims() {
        let copy = OnboardingCopy.all.joined(separator: " ").lowercased(with: Locale(identifier: "tr"))
        for term in ["yapay zeka", "yapay zekâ", "anında", "hızlı", "üret", "oluştur"] {
            XCTAssertFalse(copy.contains(term), term)
        }
        // Soru sayısı yaşa bağlı: söz sayı vermez.
        XCTAssertFalse(copy.contains("üç soru"))
    }

    func testOwnedNameFollowsTheInterfaceLanguage() {
        XCTAssertEqual(OnboardingCopy.owned("Elif", locale: Locale(identifier: "tr_TR")), "Elif'in")
        XCTAssertEqual(OnboardingCopy.owned("Elif", locale: Locale(identifier: "en")), "Elif's")
        XCTAssertEqual(OnboardingCopy.owned("", locale: Locale(identifier: "tr_TR")), "")
    }

    func testIntroAudioFilesAndGate() {
        for cue in [MPSound.Cue.lamp, .twinkle, .name, .welcome, .forestAmbience] {
            XCTAssertNotNil(MPSound.fileURL(for: cue), cue.rawValue)
        }
        XCTAssertFalse(MPSound.shouldPlay(enabled: false, bedtime: false, speaking: false))
        XCTAssertFalse(MPSound.shouldPlay(enabled: true, bedtime: true, speaking: false))
        XCTAssertFalse(MPSound.shouldPlay(enabled: true, bedtime: false, speaking: true))
    }
    func testBackgroundNotificationStopsAmbience() async throws {
        let settings = MPSettingsStore.shared
        let sounds = settings.sounds
        let bedtime = settings.bedtime
        settings.sounds = true
        settings.bedtime = false
        defer {
            MPSound.stopAll()
            settings.sounds = sounds
            settings.bedtime = bedtime
        }
        MPSound.startLoop(.forestAmbience)
        XCTAssertTrue(MPSound.isLooping)
        // Allow the notification task to register before sending the same signal UIKit sends.
        try await Task.sleep(for: .milliseconds(50))
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        for _ in 0..<10 where MPSound.isLooping { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertFalse(MPSound.isLooping)
    }

}
