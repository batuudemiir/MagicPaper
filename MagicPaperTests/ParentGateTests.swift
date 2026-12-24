import XCTest
@testable import MagicPaper

/// Tepedeki kapının kuralları: Face ID, büyük şifresi, ilk kurulum, unutulan şifre.
final class ParentGateTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func typeIn(_ code: String, _ state: inout ParentGateState, saved: String? = "2468",
                      at time: Date? = nil) -> ParentGateState.Effect {
        var effect = ParentGateState.Effect.none
        for digit in code { effect = state.press(Int(String(digit))!, code: saved, at: time ?? now) }
        return effect
    }

    func testFirstStep() {
        XCTAssertEqual(ParentGateState(hasCode: false, biometryOn: false, offersBiometry: true).step, .quiz)
        XCTAssertEqual(ParentGateState(hasCode: true, biometryOn: true, offersBiometry: false).step, .face)
        XCTAssertEqual(ParentGateState(hasCode: true, biometryOn: false, offersBiometry: true).step, .code)
        XCTAssertEqual(ParentGateState(hasCode: true, biometryOn: true, offersBiometry: false, changesCode: true).step, .create)
        // Şifre silindiyse açık kalmış Face ID tercihi kapıyı açmaz.
        XCTAssertEqual(ParentGateState(hasCode: false, biometryOn: true, offersBiometry: false).step, .quiz)
    }

    func testRightCodeOpens() {
        var state = ParentGateState(hasCode: true, biometryOn: false, offersBiometry: false)
        XCTAssertEqual(typeIn("246", &state), .none)
        XCTAssertEqual(state.typed.count, 3)
        XCTAssertEqual(typeIn("8", &state), .opened)
        XCTAssertEqual(state.step, .open)
    }

    func testMissingStoredCodeNeverOpens() {
        var state = ParentGateState(hasCode: true, biometryOn: false, offersBiometry: false)
        XCTAssertEqual(typeIn("0000", &state, saved: nil), .wrong)
        XCTAssertEqual(state.step, .code)
    }

    func testThreeMissesWaitThirtySeconds() {
        var state = ParentGateState(hasCode: true, biometryOn: false, offersBiometry: false)
        for _ in 0..<3 { XCTAssertEqual(typeIn("1111", &state), .wrong) }
        XCTAssertEqual(state.lostLights, 4)
        XCTAssertTrue(state.isWaiting(at: now))
        XCTAssertEqual(state.secondsLeft(at: now), 30)
        XCTAssertEqual(typeIn("2468", &state), .none)
        XCTAssertEqual(state.step, .code)
        let later = now.addingTimeInterval(31)
        XCTAssertFalse(state.isWaiting(at: later))
        XCTAssertEqual(typeIn("2468", &state, at: later), .opened)
    }

    func testLockoutSurvivesReopeningAndClockChanges() throws {
        let name = "ParentGateTests.lockout"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        var lockout = ParentLockout()
        for _ in 0..<3 { lockout.miss(at: now) }
        lockout.save(to: defaults)
        XCTAssertTrue(ParentLockout.load(from: defaults).isLocked(at: now.addingTimeInterval(10)))
        // Saat bir gün geri alınırsa bekleme bir gün değil, yine 30 saniye.
        let yesterday = now.addingTimeInterval(-86_400)
        var moved = ParentLockout.load(from: defaults)
        moved.clamp(at: yesterday)
        XCTAssertFalse(moved.isLocked(at: yesterday.addingTimeInterval(31)))
        ParentLockout.erase(from: defaults)
        XCTAssertEqual(ParentLockout.load(from: defaults), ParentLockout())
    }

    func testSetupAsksQuestionThenCodeTwiceThenBiometry() {
        var state = ParentGateState(hasCode: false, biometryOn: false, offersBiometry: true, quiz: MPGateQuiz(a: 7, b: 8))
        XCTAssertEqual(typeIn("56", &state), .none)
        XCTAssertEqual(state.submitAnswer(at: now), .none)
        XCTAssertEqual(state.step, .create)
        XCTAssertEqual(typeIn("1357", &state), .none)
        XCTAssertEqual(state.step, .confirm)
        XCTAssertEqual(typeIn("1358", &state), .wrong)
        XCTAssertEqual(state.step, .create)
        XCTAssertEqual(state.note, .mismatch)
        _ = typeIn("1357", &state)
        XCTAssertEqual(typeIn("1357", &state), .saveCode("1357"))
        XCTAssertEqual(state.step, .faceOffer)
        XCTAssertEqual(state.finishOffer(), .opened)
    }

    func testSetupWithoutBiometryOpensStraightAway() {
        var state = ParentGateState(hasCode: false, biometryOn: false, offersBiometry: false, quiz: MPGateQuiz(a: 3, b: 4))
        _ = typeIn("12", &state)
        _ = state.submitAnswer(at: now)
        _ = typeIn("1357", &state)
        XCTAssertEqual(typeIn("1357", &state), .saveCode("1357"))
        XCTAssertEqual(state.step, .open)
    }

    func testBiometryMissFallsBackToCode() {
        var state = ParentGateState(hasCode: true, biometryOn: true, offersBiometry: false)
        state.useCode(missed: true)
        XCTAssertEqual(state.step, .code)
        XCTAssertEqual(state.note, .biometryMissed)
        var seen = ParentGateState(hasCode: true, biometryOn: true, offersBiometry: false)
        XCTAssertEqual(seen.biometryPassed(), .opened)
    }

    func testForgottenCode() {
        var signedIn = ParentGateState(hasCode: true, biometryOn: false, offersBiometry: false)
        signedIn.forgot()
        signedIn.recoveryFailed()
        XCTAssertEqual(signedIn.note, .signInFailed)
        signedIn.recovered(verified: true)
        XCTAssertEqual(signedIn.step, .create)
        var noAccount = ParentGateState(hasCode: true, biometryOn: false, offersBiometry: false)
        noAccount.forgot()
        noAccount.recovered(verified: false)
        XCTAssertEqual(noAccount.step, .quiz)
        // Hesap yolu yalnızca "Unuttum"dan geçer.
        var elsewhere = ParentGateState(hasCode: true, biometryOn: false, offersBiometry: false)
        elsewhere.recovered(verified: true)
        XCTAssertEqual(elsewhere.step, .code)
    }

    func testFaceButtonWaitsForLockout() {
        var state = ParentGateState(hasCode: true, biometryOn: true, offersBiometry: false)
        state.useCode(missed: false)
        for _ in 0..<3 { _ = typeIn("1111", &state) }
        state.useBiometry(at: now)
        XCTAssertEqual(state.step, .code)
        state.useBiometry(at: now.addingTimeInterval(31))
        XCTAssertEqual(state.step, .face)
    }
}
