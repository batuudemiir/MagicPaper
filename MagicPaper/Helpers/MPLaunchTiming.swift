import Darwin
import Foundation
import OSLog

/// Açılış süresi ölçümü (1 Aralık 2026, TestFlight hazırlığı).
///
/// Telefonda açılışta uzun bir beyaz ekran görüldü. Beyaz ekran, işlemin
/// başladığı andan ilk SwiftUI karesine kadar geçen süre. Bu tür onu üç
/// parçaya ayırır ve tek satır olarak yazar:
///
/// - main öncesi: işlem başlangıcı → `didFinishLaunching` (dyld, bağlantılı
///   kütüphaneler, statik kurulumlar; SwiftUI'de `MagicPaperApp`'in kendi
///   kurulumu, yani `ProfileManager.shared` da bu parçaya düşer).
/// - açılış işi: `didFinishLaunching` içinde geçen süre (Firebase, hesap,
///   RevenueCat ...).
/// - ilk kare: `didFinishLaunching` bitişi → kök görünümün ilk görünmesi.
///
/// Satır Release'te de yazılır (Konsol uygulamasında "Launch" kategorisi) ve
/// yalnızca milisaniye içerir; çocuğa ya da hesaba dair hiçbir şey yazılmaz.
/// `Scripts/ci_launch_time.sh` bu satırı simülatörde okur.
enum MPLaunchTiming {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids",
        category: "Launch")

    private static var delegateStart: Date?
    private static var delegateEnd: Date?
    private static var reported = false

    static func delegateWillStart() { delegateStart = Date() }
    static func delegateDidFinish() { delegateEnd = Date() }

    /// Kök görünüm ilk kez göründüğünde çağrılır; yalnızca bir kez yazar.
    static func firstFrame(after: @escaping () -> Void = {}) {
        guard !reported else { return }
        reported = true
        // Bir tur sonra: kare ekrana işlenmiş olsun.
        DispatchQueue.main.async {
            defer { after() }
            let now = Date()
            guard let processStart = processStartDate() else {
                logger.notice("Açılış: işlem başlangıcı okunamadı")
                return
            }
            let ms = { (a: Date, b: Date) in Int((b.timeIntervalSince(a) * 1000).rounded()) }
            let total = ms(processStart, now)
            let preMain = delegateStart.map { ms(processStart, $0) } ?? -1
            let work = (delegateStart.flatMap { s in delegateEnd.map { ms(s, $0) } }) ?? -1
            let toFrame = delegateEnd.map { ms($0, now) } ?? -1
            #if DEBUG
            let config = "Debug"
            #else
            let config = "Release"
            #endif
            logger.notice("MP_LAUNCH config=\(config, privacy: .public) total_ms=\(total, privacy: .public) premain_ms=\(preMain, privacy: .public) delegate_ms=\(work, privacy: .public) first_frame_ms=\(toFrame, privacy: .public)")
        }
    }

    /// İşlemin çekirdekteki başlangıç zamanı.
    private static func processStartDate() -> Date? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&mib, u_int(mib.count), &info, &size, nil, 0) == 0 else { return nil }
        let start = info.kp_proc.p_un.__p_starttime
        return Date(timeIntervalSince1970: TimeInterval(start.tv_sec) + TimeInterval(start.tv_usec) / 1_000_000)
    }
}
