import Foundation

/// Tepedeki kapının kuralları (karar: 23 Aralık 2026, Batuhan): Face ID, tanımazsa
/// dört rakamlı büyük şifresi. Çizimden bağımsız; `ParentGateTests` ölçer.

/// Üç yanlıştan sonra 30 saniye bekleme. Kalıcıdır: kapıyı kapatıp açmak ya da
/// uygulamayı yeniden başlatmak sayacı sıfırlamaz.
struct ParentLockout: Equatable {
    static let maxMisses = 3
    static let wait: TimeInterval = 30

    private(set) var misses = 0
    private(set) var lockedUntil: Date?

    init(misses: Int = 0, lockedUntil: Date? = nil) {
        self.misses = misses
        self.lockedUntil = lockedUntil
    }

    func secondsLeft(at now: Date) -> Int {
        guard let lockedUntil else { return 0 }
        // Telefonun saati geri alındıysa bekleme 30 saniyeyi geçmez.
        let left = min(lockedUntil.timeIntervalSince(now), Self.wait)
        return max(0, Int(left.rounded(.up)))
    }

    func isLocked(at now: Date) -> Bool { secondsLeft(at: now) > 0 }

    mutating func miss(at now: Date) {
        if lockedUntil != nil, !isLocked(at: now) { self = ParentLockout() }
        misses += 1
        if misses >= Self.maxMisses { lockedUntil = now.addingTimeInterval(Self.wait) }
    }

    /// Bekleme bugünden ileri taşınmış bir saatte kalmasın diye yeniden kurulur.
    mutating func clamp(at now: Date) {
        guard let lockedUntil, lockedUntil.timeIntervalSince(now) > Self.wait else { return }
        self.lockedUntil = now.addingTimeInterval(Self.wait)
    }

    private static let missesKey = "mp_parentGate_misses"
    private static let untilKey = "mp_parentGate_lockedUntil"

    static func load(from defaults: UserDefaults) -> ParentLockout {
        ParentLockout(misses: defaults.integer(forKey: missesKey),
                      lockedUntil: defaults.object(forKey: untilKey) as? Date)
    }

    func save(to defaults: UserDefaults) {
        defaults.set(misses, forKey: Self.missesKey)
        if let lockedUntil {
            defaults.set(lockedUntil, forKey: Self.untilKey)
        } else {
            defaults.removeObject(forKey: Self.untilKey)
        }
    }

    static func erase(from defaults: UserDefaults) {
        defaults.removeObject(forKey: missesKey)
        defaults.removeObject(forKey: untilKey)
    }
}

/// Kapının önündeki adım.
enum ParentGateStep: Equatable {
    /// iPhone yüze (ya da parmağa) bakıyor.
    case face
    case code
    /// İlk kurulum: önce çarpma sorusu, sonra yeni şifre iki kez.
    case quiz
    case create
    case confirm
    /// Yeni şifreden sonra: Face ID de açsın mı.
    case faceOffer
    case forgot
    case open

    /// Tuş takımı görünen adımlar; kapı yukarı çekilir.
    var usesKeypad: Bool {
        switch self {
        case .code, .quiz, .create, .confirm: true
        case .face, .faceOffer, .forgot, .open: false
        }
    }
}

/// Kapının altındaki ya da üstündeki kısa not.
enum ParentGateNote: Equatable {
    case none, wrongCode, wrongAnswer, mismatch, biometryMissed, signInFailed
}

/// Kapının durumu: hangi adım, ne yazıldı, ne oldu.
struct ParentGateState: Equatable {
    static let codeLength = 4

    private(set) var step: ParentGateStep
    private(set) var typed = ""
    private(set) var note = ParentGateNote.none
    private(set) var lockout: ParentLockout
    private(set) var quiz: MPGateQuiz
    /// Kapı sallansın: her yanlışta artar.
    private(set) var shakes = 0
    /// Yanlıştan önce yanan fener sayısı; sönerken gösterilir.
    private(set) var lostLights = 0
    private var firstEntry = ""
    /// Şifre değiştirmede kapı zaten açık odadan gelir; Face ID yeniden sorulmaz.
    private let changesCode: Bool
    private let offersBiometry: Bool
    /// Hesap daha yokken (ilk giriş) kapı yalnızca çarpma sorusunu sorar, şifre kurmaz.
    private let asksOnly: Bool

    init(hasCode: Bool, biometryOn: Bool, offersBiometry: Bool, changesCode: Bool = false,
         lockout: ParentLockout = ParentLockout(), quiz: MPGateQuiz = MPGateQuiz()) {
        self.lockout = lockout
        self.quiz = quiz
        self.changesCode = changesCode
        self.offersBiometry = offersBiometry
        asksOnly = false
        if changesCode {
            step = .create
        } else if hasCode {
            step = biometryOn ? .face : .code
        } else {
            step = .quiz
        }
    }

    init(asking quiz: MPGateQuiz) {
        self.quiz = quiz
        lockout = ParentLockout()
        changesCode = false
        offersBiometry = false
        asksOnly = true
        step = .quiz
    }

    enum Effect: Equatable { case none, opened, saveCode(String), wrong }

    func isWaiting(at now: Date) -> Bool {
        switch step {
        case .code: lockout.isLocked(at: now)
        case .quiz: quiz.isLocked(at: now)
        default: false
        }
    }

    func secondsLeft(at now: Date) -> Int {
        step == .quiz ? quiz.secondsLeft(at: now) : lockout.secondsLeft(at: now)
    }

    /// Bir rakam. Şifre dördüncü rakamda kendiliğinden denenir; çarpma cevabı
    /// "Tamam" ile (`submitAnswer`).
    mutating func press(_ digit: Int, code: String?, at now: Date) -> Effect {
        guard step.usesKeypad, (0...9).contains(digit), !isWaiting(at: now) else { return .none }
        let limit = step == .quiz ? 3 : Self.codeLength
        guard typed.count < limit else { return .none }
        note = .none
        typed += String(digit)
        guard step != .quiz, typed.count == Self.codeLength else { return .none }
        switch step {
        case .code:
            guard typed == code else {
                lockout.miss(at: now)
                return fail(.wrongCode)
            }
            lockout = ParentLockout()
            step = .open
            return .opened
        case .create:
            firstEntry = typed
            typed = ""
            step = .confirm
            return .none
        case .confirm:
            guard typed == firstEntry else {
                firstEntry = ""
                let effect = fail(.mismatch)
                step = .create
                return effect
            }
            let made = typed
            lockout = ParentLockout()
            step = offersBiometry && !changesCode ? .faceOffer : .open
            return .saveCode(made)
        default:
            return .none
        }
    }

    mutating func deleteDigit() {
        guard step.usesKeypad, !typed.isEmpty else { return }
        typed.removeLast()
    }

    mutating func submitAnswer(at now: Date) -> Effect {
        guard step == .quiz, !typed.isEmpty else { return .none }
        switch quiz.answer(Int(typed), at: now) {
        case .correct:
            typed = ""
            note = .none
            step = asksOnly ? .open : .create
            return asksOnly ? .opened : .none
        case .wrong, .locked:
            return fail(.wrongAnswer)
        }
    }

    /// Yüz ya da parmak tanındı.
    mutating func biometryPassed() -> Effect {
        guard step == .face else { return .none }
        lockout = ParentLockout()
        step = .open
        return .opened
    }

    /// Tanınmadı ya da büyük şifreyi seçti: tuş takımı gelir.
    mutating func useCode(missed: Bool = false) {
        guard step == .face || step == .forgot else { return }
        typed = ""
        note = missed ? .biometryMissed : .none
        if missed { shakes += 1 }
        step = .code
    }

    /// Tuş takımından yeniden Face ID'ye.
    mutating func useBiometry(at now: Date) {
        guard step == .code, !isWaiting(at: now) else { return }
        typed = ""
        note = .none
        step = .face
    }

    /// "Şifreye dön": unutmadıysa yeniden dener.
    mutating func rememberedCode() { useCode() }

    mutating func forgot() {
        guard step == .code else { return }
        typed = ""
        note = .none
        step = .forgot
    }

    /// Hesabına yeniden girdi: yeni şifre belirler. Hesabı yoksa ilk kurulumun
    /// çarpma sorusuna döner.
    mutating func recovered(signedIn: Bool) {
        guard step == .forgot else { return }
        note = .none
        step = signedIn ? .create : .quiz
    }

    mutating func recoveryFailed() {
        guard step == .forgot else { return }
        note = .signInFailed
    }

    mutating func finishOffer() -> Effect {
        guard step == .faceOffer else { return .none }
        step = .open
        return .opened
    }

    private mutating func fail(_ reason: ParentGateNote) -> Effect {
        lostLights = typed.count
        typed = ""
        note = reason
        shakes += 1
        return .wrong
    }
}
