import CoreHaptics
import UIKit

/// Dokunsal geri bildirim.
///
/// Sistemde böyle bir katman yoktu: `UIImpactFeedbackGenerator` doğrudan,
/// buton gövdelerinin içinde, hiçbir ayara bakmadan çağrılıyordu
/// (kaldırıldı — ölü kod, bkz. docs/MagicPaper_Wave0_Stabilization.md §6). Bu, kullanıcının titreşimi kapatmasının
/// hiçbir yolu olmaması demekti.
///
/// Burada üç şey toplanır: tek bir çağrı yüzeyi, kullanıcının açık ayarı, ve
/// jeneratörlerin önceden hazırlanması — hazırlanmamış bir jeneratör ilk
/// dokunuşu 100 ms'ye kadar geciktirir, ki sayfa çevirmede bu gecikme dokunuşu
/// hareketten koparır ve hissi tamamen bozar.
///
/// "Hareketi Azalt"a bakmaz. Titreşim hareket değildir; onu oraya bağlamak,
/// ekrandaki animasyonu azaltmak isteyen birinden dokunsal geri bildirimi de
/// almak olurdu. Kontrol, kullanıcının açıkça çevirdiği `MPSettingsStore.haptics`
/// anahtarıdır.
@MainActor
enum MPHaptics {

    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let notice = UINotificationFeedbackGenerator()
    private static let picker = UISelectionFeedbackGenerator()

    private static var enabled: Bool { MPSettingsStore.shared.haptics }

    // MARK: - Desenler (Faz 13)

    /// İki imza an için AHAP deseni: sayfa ve masal sonu. Dosyalar
    /// `DesignSystem/Haptics`; cihaz Core Haptics desteklemiyorsa ya da dosya
    /// açılmazsa bugünkü jeneratör çalar. Başka hiçbir an desen almaz.
    enum Pattern: String {
        case page = "mp_page"
        case ending = "mp_ending"
    }

    private static var engine: CHHapticEngine?
    private static let supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    /// Desen dosyası bir kez okunur (16 Aralık 2026, akıcılık): her sayfada
    /// `.ahap` diskten okunup ayrıştırılıyor, motor eşzamanlı başlatılıyordu ve
    /// bu ana iş parçacığında sayfanın kaymaya başladığı karede oluyordu.
    private static var patterns: [Pattern: CHHapticPattern] = [:]
    private static var engineRunning = false

    private static func hapticEngine() -> CHHapticEngine? {
        guard supportsHaptics else { return nil }
        if let engine { return engine }
        guard let made = try? CHHapticEngine() else { return nil }
        made.isAutoShutdownEnabled = true
        made.playsHapticsOnly = true
        made.stoppedHandler = { _ in Task { @MainActor in engineRunning = false } }
        made.resetHandler = { Task { @MainActor in engineRunning = false; startEngine() } }
        engine = made
        return made
    }

    /// Motoru beklemeden başlatır (Apple: `start(completionHandler:)` çağıranı tutmaz).
    private static func startEngine(then work: (@Sendable () -> Void)? = nil) {
        guard let engine = hapticEngine() else { return }
        engine.start { error in
            guard error == nil else { return }
            Task { @MainActor in engineRunning = true }
            work?()
        }
    }

    private static func pattern(_ pattern: Pattern) -> CHHapticPattern? {
        if let cached = patterns[pattern] { return cached }
        guard let url = Bundle.main.url(forResource: pattern.rawValue, withExtension: "ahap"),
              let made = try? CHHapticPattern(contentsOf: url) else { return nil }
        patterns[pattern] = made
        return made
    }

    /// Deseni çalar; çalamazsa `false` döner ve çağıran yedeğe düşer.
    private static func play(_ pattern: Pattern) -> Bool {
        guard let engine = hapticEngine(), let made = self.pattern(pattern),
              let player = try? engine.makePlayer(with: made) else { return false }
        if engineRunning, (try? player.start(atTime: CHHapticTimeImmediate)) != nil { return true }
        // Motor uyuyordu (otomatik kapanma): beklemeden uyanır, desen hemen ardından çalar.
        startEngine { try? player.start(atTime: CHHapticTimeImmediate) }
        return true
    }

    /// Okuyucuya ya da ilk açılışa girerken çağrılır: jeneratörler ve desen
    /// motoru önceden ısınır, ilk sayfa çevirmesi beklemez.
    static func prepare() {
        guard enabled else { return }
        light.prepare()
        guard supportsHaptics else { return }
        _ = pattern(.page)
        if !engineRunning { startEngine() }
    }

    /// Sayfa yerine oturduğunda — kâğıdın masaya değmesi.
    ///
    /// Yalnızca tamamlanmış bir çevirmede, çevirme başına bir kez. Sürüklerken
    /// değil: parmak hareket ederken titreten bir okuyucu kitap değil, oyuncak
    /// olur.
    static func pageTurn() {
        MPSound.play(.page)
        guard enabled else { return }
        if play(.page) { return }
        light.impactOccurred(intensity: 0.45)
        light.prepare()
    }

    /// Bir seçim değiştiğinde: sekme, segment, anahtar.
    ///
    /// Yalnızca değer gerçekten değiştiyse çağrılır. Zaten seçili olana
    /// dokunmak titretmez, çünkü hiçbir şey olmadı.
    static func selection() {
        guard enabled else { return }
        picker.selectionChanged()
        picker.prepare()
    }

    /// Genel dokunma geri bildirimi.
    static func tap() {
        guard enabled else { return }
        medium.impactOccurred()
    }

    /// Masal sonu (Faz 13): `mp_ending` sesinin üç notasıyla aynı ritim.
    /// Masal başına bir kez; desen yoksa `success()`.
    static func storyEnding() {
        guard enabled else { return }
        if play(.ending) { return }
        notice.notificationOccurred(.success)
    }

    /// Bir şey tamamlandığında: kayıt, paylaşım, ciltleme.
    static func success() {
        guard enabled else { return }
        notice.notificationOccurred(.success)
    }
}
