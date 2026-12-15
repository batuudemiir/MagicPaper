import XCTest
import UIKit
@testable import MagicPaper

@MainActor
final class IntroCopyTests: XCTestCase {
    func testIntroCopyAvoidsSpeedClaimsAndCharacterNames() {
        let titles = IntroPage.allCases.map(IntroCopy.title)
        XCTAssertTrue(titles.allSatisfy { $0.count <= 45 })
        let copy = (titles + IntroPage.allCases.compactMap(IntroCopy.body))
            .joined(separator: " ").lowercased(with: Locale(identifier: "tr"))
        for term in ["yapay zeka", "yapay zekâ", "anında", "böğürtlen", "tarçın", "kestane", "simit", "yıldız"] {
            XCTAssertFalse(copy.contains(term))
        }
    }

    func testGreetingUsesHomeHoursAndBedtime() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        for (hour, greeting) in [(6, "Günaydın"), (12, "Merhaba"), (18, "İyi akşamlar"), (22, "İyi akşamlar")] {
            let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: hour)))
            XCTAssertEqual(IntroCopy.greeting(at: date, bedtime: false, calendar: calendar), "\(greeting), hoş geldin.")
            XCTAssertEqual(IntroCopy.greeting(at: date, bedtime: true, calendar: calendar), "İyi geceler, hoş geldin.")
        }
    }

    func testStoryPagesHaveOneRagiAtMostAndNoneWithTheFive() {
        XCTAssertNil(IntroPage.forest.ragi)
        XCTAssertEqual(IntroPage.story.count, 4)
        let chips = IntroPage.allCases.flatMap(IntroCopy.chips).map(\.text)
        let copy = (chips + [IntroCopy.heroBubble]).joined(separator: " ").lowercased(with: Locale(identifier: "tr"))
        for term in ["yapay zeka", "anında", "böğürtlen", "tarçın", "kestane", "simit", "yıldız"] {
            XCTAssertFalse(copy.contains(term))
        }
        XCTAssertNotNil(UIImage(named: "Covers/cover-world-orman"))
        XCTAssertFalse(IntroCopy.sampleNames.isEmpty)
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
