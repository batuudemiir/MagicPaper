import Foundation
import LocalAuthentication
import OSLog
import Security

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "ParentGate")

// MARK: - Büyük şifresi

/// Dört rakamlı büyük şifresinin saklandığı yer. Yalnızca bu cihazda kalır.
protocol ParentCodeStore: AnyObject {
    var code: String? { get }
    @discardableResult func save(_ code: String) -> Bool
    func erase()
}

/// Anahtar Zinciri: cihazdan çıkmaz, yedeğe ve iCloud'a girmez. Uygulama silinip
/// yeniden kurulunca eski değer zincirde kalabilir; `UserDefaults` işareti
/// yoksa o değer sayılmaz ve kurulum baştan yapılır.
final class KeychainParentCodeStore: ParentCodeStore {
    private static let service = "com.magicpaper.parent-gate"
    private static let account = "code"
    static let markKey = "mp_parentGate_hasCode"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: Self.service,
         kSecAttrAccount as String: Self.account]
    }

    var code: String? {
        guard defaults.bool(forKey: Self.markKey) else { return nil }
        var item: CFTypeRef?
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        let status = SecItemCopyMatching(request as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else {
            if status != errSecItemNotFound { logger.error("Büyük şifresi okunamadı, kod \(status, privacy: .public)") }
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    func save(_ code: String) -> Bool {
        SecItemDelete(query as CFDictionary)
        var item = query
        item[kSecValueData as String] = Data(code.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else {
            logger.error("Büyük şifresi yazılamadı, kod \(status, privacy: .public)")
            defaults.removeObject(forKey: Self.markKey)
            return false
        }
        defaults.set(true, forKey: Self.markKey)
        return true
    }

    func erase() {
        SecItemDelete(query as CFDictionary)
        defaults.removeObject(forKey: Self.markKey)
    }
}

/// Testlerin ve ekran görüntülerinin şifresi; diske yazmaz.
final class InMemoryParentCodeStore: ParentCodeStore {
    private(set) var code: String?
    init(code: String? = nil) { self.code = code }
    func save(_ code: String) -> Bool { self.code = code; return true }
    func erase() { code = nil }
}

// MARK: - Face ID ve Touch ID

/// Cihazın yüz ya da parmak izi tanıması. Yalnızca biyometri: telefonun kendi
/// parolası kapıyı açmaz, çünkü çocuk onu çoğu zaman biliyor.
@MainActor
protocol ParentBiometry: AnyObject {
    var kind: ParentBiometryKind { get }
    func authenticate() async -> ParentBiometryResult
    /// Telefonun kilidi (yüz, parmak ya da telefon parolası) kurulu mu.
    var hasDeviceLock: Bool { get }
    /// Yalnızca hesabı olmayan ebeveynin unuttuğu şifre için: telefonun kilidini açtırır.
    func confirmDeviceOwner() async -> ParentBiometryResult
}

enum ParentBiometryKind {
    case none, face, touch

    var name: String { self == .touch ? "Touch ID" : "Face ID" }
    var symbol: String { self == .touch ? "touchid" : "faceid" }
}

enum ParentBiometryResult: Equatable { case passed, missed, cancelled, unavailable }

@MainActor
final class DeviceParentBiometry: ParentBiometry {
    var kind: ParentBiometryKind {
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { return .none }
        switch context.biometryType {
        case .faceID: return .face
        case .touchID: return .touch
        default: return .none
        }
    }

    var hasDeviceLock: Bool { LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) }

    func confirmDeviceOwner() async -> ParentBiometryResult {
        await evaluate(.deviceOwnerAuthentication, in: LAContext(),
                       reason: String(localized: "Yeni bir büyük şifresi belirlemek için."))
    }

    func authenticate() async -> ParentBiometryResult {
        let context = LAContext()
        context.localizedFallbackTitle = String(localized: "Şifreyle aç")
        context.localizedCancelTitle = String(localized: "Vazgeç")
        return await evaluate(.deviceOwnerAuthenticationWithBiometrics, in: context,
                              reason: String(localized: "Büyükler için bölümünü açmak için."))
    }

    private func evaluate(_ policy: LAPolicy, in context: LAContext, reason: String) async -> ParentBiometryResult {
        guard context.canEvaluatePolicy(policy, error: nil) else { return .unavailable }
        do {
            let passed = try await context.evaluatePolicy(policy, localizedReason: reason)
            return passed ? .passed : .missed
        } catch let failure as LAError {
            switch failure.code {
            case .userCancel, .appCancel, .systemCancel, .userFallback: return .cancelled
            case .authenticationFailed, .biometryLockout: return .missed
            default: return .unavailable
            }
        } catch {
            return .unavailable
        }
    }
}

// MARK: - Ayarlar

/// Odaya girişin tercihleri ve şifresi, tek yerde.
@MainActor
final class ParentAccess: ObservableObject {
    static let shared = ParentAccess()

    private static let biometryKey = "mp_parentGate_biometry"

    let codes: ParentCodeStore
    let biometry: ParentBiometry
    private let defaults: UserDefaults

    @Published private(set) var usesBiometry: Bool

    init(codes: ParentCodeStore? = nil, biometry: ParentBiometry? = nil, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.biometry = biometry ?? DeviceParentBiometry()
        if let codes {
            self.codes = codes
        } else {
            #if DEBUG
            if let code = MPDebugLaunch.parentCode {
                self.codes = InMemoryParentCodeStore(code: code)
            } else {
                self.codes = KeychainParentCodeStore(defaults: defaults)
            }
            #else
            self.codes = KeychainParentCodeStore(defaults: defaults)
            #endif
        }
        usesBiometry = defaults.bool(forKey: Self.biometryKey)
    }

    func setUsesBiometry(_ on: Bool) {
        usesBiometry = on
        defaults.set(on, forKey: Self.biometryKey)
    }

    var lockout: ParentLockout {
        get {
            var lockout = ParentLockout.load(from: defaults)
            lockout.clamp(at: Date())
            return lockout
        }
        set { newValue.save(to: defaults) }
    }

    func gate(changesCode: Bool = false) -> ParentGateState {
        let available = biometry.kind != .none
        return ParentGateState(hasCode: codes.code != nil, biometryOn: usesBiometry && available,
                               offersBiometry: available && !usesBiometry,
                               changesCode: changesCode, lockout: lockout)
    }

    /// Aile verisi silinince ya da çıkış yapılınca kapı da baştan kurulur.
    func erase() {
        codes.erase()
        setUsesBiometry(false)
        ParentLockout.erase(from: defaults)
    }
}
