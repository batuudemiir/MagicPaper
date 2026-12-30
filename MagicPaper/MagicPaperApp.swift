import SwiftUI
import OSLog
import FirebaseCore
import FirebaseStorage
import GoogleSignIn
#if canImport(RevenueCat)
import RevenueCat
#endif

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "MagicPaperApp")

class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    MPLaunchTiming.delegateWillStart()
    defer { MPLaunchTiming.delegateDidFinish() }
    #if DEBUG
    MPDebugLaunch.forgetFirstStoryIfAsked()
    #endif
    FirebaseApp.configure()
    // Ebeveyn hesabı ve senkron (FAZ 16): Firestore ayarı ilk kullanımdan
    // önce yapılmak zorunda; ardından önceki oturum varsa geri alınır.
    FirebaseBackend.configure()
    AccountService.shared.bootstrap()
    // Alt çubuktaki "yeni" noktası sistem kırmızısı değil, marka moru:
    // çocuk alanında kırmızı uyarı noktası yok (9 Aralık incelemesi).
    UITabBarItem.appearance().badgeColor = UIColor(MP.C.brand)
    // Yeni kurulumda ilk profil okumadan yıldızla başlamasın (`MPStars`).
    MPStars.seedRuleSinceForFreshInstall(hasProfiles: !ProfileManager.shared.profiles.isEmpty)

    // Günün masalı ve içerik paketleri arka planda da yenilenir (FAZ 15).
    // Kayıt, açılış bitmeden yapılmak zorunda.
    RemoteContentService.registerBackgroundRefresh()
    RemoteContentService.scheduleBackgroundRefresh()

    // Uygulama uyku modundayken kapatıldıysa Live Activity kilit ekranında
    // kalmasın (FAZ 19).
    MPSleepActivity.endAll()
    
    // RevenueCat Configuration
    #if canImport(RevenueCat)
    configureRevenueCat()
    #else
    logger.error("RevenueCat modülü bulunamadı")
    #endif
    
    // AdMob KALDIRILDI - Kids Category uyumluluğu için
    // Apple ASIdentifierManager (IDFA) kullanımına izin vermiyor
    // Gelir modeli: Sadece IAP/Abonelik
    
    // Bildirim izni burada İSTENMİYOR.
    //
    // Açılışta, ortada tek bir masal yokken sorulan izin, hiçbir şey vaat
    // etmeden sorulmuş izindir; üstelik izin verilse bile uygulama bugüne
    // kadar tek bir bildirim planlamıyordu. İzin artık ebeveyn "Masal saati
    // hatırlatması"nı açtığı anda isteniyor (MPReminder), yani istenen şeyin
    // ne işe yarayacağı ekranda yazarken. iOS bir kez reddedilen izni bir daha
    // sormaz — o yüzden hangi anda sorulduğu geri alınamaz bir karar.
    
    // Değerlendirme isteği çökmeden hemen sonra gelmesin (Faz 14).
    MPReviewPolicy.markLaunch()
    // Ebeveyn alanının ipuçları (Faz 14).
    MPTips.configure()
    MPFunnel().appOpened()
    return true
  }
  
  /// Uygulama dikey; okuyucu açıkken yatay da olur (`MPOrientationLock`).
  func application(_ application: UIApplication,
                   supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
    MainActor.assumeIsolated { MPOrientationLock.mask }
  }

  #if canImport(RevenueCat)
  private func configureRevenueCat() {
    // Get API key from Info.plist (configured via Secrets.xcconfig)
    if let apiKey = Bundle.main.object(forInfoDictionaryKey: "REVENUECAT_API_KEY") as? String,
       !apiKey.isEmpty && apiKey != "$(REVENUECAT_API_KEY)" {
      
      #if DEBUG
      Purchases.logLevel = .debug
      #else
      Purchases.logLevel = .info
      #endif
      
      // API key validation
      if apiKey.hasPrefix("sk_") {
        logger.error("RevenueCat yapılandırılamadı: secret key kullanılamaz, public key gerekir")
        return
      }
      
      // Test key validation - sadece DEBUG'da kullanılabilir
      #if !DEBUG
      if apiKey.hasPrefix("test_") {
        logger.error("RevenueCat yapılandırılamadı: test key Release derlemesinde kullanılamaz")
        return
      }
      #endif
      
      Purchases.configure(withAPIKey: apiKey)
    } else {
      // Anahtarın kendisi ya da öneki yazılmaz; eksik olduğu yeter.
      logger.error("RevenueCat API key bulunamadı: Info.plist ve Secrets.xcconfig kontrol edilmeli")
    }
  }
  #endif
}

@main
struct MagicPaperApp: App {
  // register app delegate for Firebase setup
  @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
  @ObservedObject private var profileManager = ProfileManager.shared
  @AppStorage(MPAppLanguage.preferenceKey) private var appLanguagePreference = "system"
  private var interfaceLocale: Locale {
    #if DEBUG
    if ProcessInfo.processInfo.arguments.contains("-MP_EnglishInterface") {
      return MPAppLanguage.english.interfaceLocale
    }
    #endif
    return MPAppLanguage.resolve(
      savedPreference: appLanguagePreference,
      deviceLanguageTag: Locale.preferredLanguages.first
    ).interfaceLocale
  }

  /// Açılış perdesi her soğuk açılışta bir kez (`LaunchSplashView`). İlk kurulumda
  /// tanıtım aynı perdeyle kendisi açılır; UI testleri (demo) beklemesin diye yok.
  @MainActor private static let playsLaunchSplash: Bool = {
    #if DEBUG
    if MPDebugLaunch.isDemo { return false }
    #endif
    return !MPWelcome.shouldShowIntro(onboardingDone: ProfileManager.shared.hasCompletedOnboarding,
                                      enabled: MPFeatures.animatedIntro)
  }()

  var body: some Scene {
    WindowGroup {
      ZStack {
        #if DEBUG
        if MPDebugLaunch.designSystemCatalog {
          MPDesignSystemCatalogView()
        } else if MPDebugLaunch.ragiStudio {
          RagiStudioView()
        } else if let kind = MPDebugLaunch.readerPreview {
          ReaderPreviewView(kind: kind)
        } else if let preview = MPDebugLaunch.onboardingPreview {
          switch preview {
          case .signIn: AccountSignInView()
          case .consent: ParentConsentView()
          }
        } else if let step = MPDebugLaunch.onboardingStep {
          OnboardingView(isOnboardingComplete: $profileManager.hasCompletedOnboarding, storyFirstOverride: true,
                         start: step, preview: true, reduceMotionOverride: MPDebugLaunch.introReduceMotion)
        } else {
          MainContentView()
            .environmentObject(profileManager)
            .launchSplash(enabled: Self.playsLaunchSplash)
        }
        #else
        MainContentView()
          .environmentObject(profileManager)
          .launchSplash(enabled: Self.playsLaunchSplash)
        #endif
      }
      .mpMeasuresWindowButtons()
      .environment(\.locale, interfaceLocale)
      // Google ile giriş tarayıcıdan bu adrese döner (FAZ 16).
      .onOpenURL { url in
        // Widget ve Live Activity (FAZ 19): çocuk alanında bir yer.
        if let link = MPSurfaceLink(url: url) {
          MPSurfaceRouter.shared.pending = link
          return
        }
        // Aile daveti (FAZ 18): kod bekler, ebeveyn kapısından sonra açılır.
        if FamilyFeatureAccess.isEnabled(.familyMembers), let code = FamilyInviteCode.from(url: url) {
          AccountService.shared.pendingInviteCode = code
          return
        }
        _ = GIDSignIn.sharedInstance.handle(url)
      }
      // Açılış süresi (Konsol'da "Launch"): beyaz ekranın ne kadar sürdüğü.
      .onAppear { MPLaunchTiming.firstFrame { MPMetrics.shared.start() } }
    }
  }
}

// MARK: - Main Content View

struct MainContentView: View {
    @EnvironmentObject var profileManager: ProfileManager
    @ObservedObject private var account = AccountService.shared
    @ObservedObject private var sync = AccountService.shared.sync
    @Environment(\.scenePhase) private var scenePhase
    /// İlk masal okunup okuyucu kapandı mı (Faz 8, "önce masal" sırası).
    @AppStorage(MPWelcome.firstStoryDoneKey) private var firstStoryDone = false
    /// Dönen ebeveyn karşılamada "Hesabım var" dedi: "önce masal" sırası atlanır.
    @AppStorage(MPWelcome.signInFirstKey) private var signInFirst = false

    /// Karşılama → Giriş → Ebeveyn onayı → Profil → Neleri sever → İlk masal
    /// (FAZ 16). Already-installed apps meet Giriş and Onay once, on the first
    /// launch after the update; their children and stories then go to the
    /// account.
    private var gate: AppGate {
        AppGate.resolve(.init(
            onboardingDone: profileManager.hasCompletedOnboarding,
            signedIn: account.account != nil,
            deferredSignIn: account.deferredSignIn,
            consentCurrent: account.consent != nil,
            restoreSettled: sync.restored,
            hasProfiles: !profileManager.profiles.isEmpty,
            hasCurrentProfile: profileManager.currentProfile != nil,
            storyFirst: MPFeatures.storyBeforeAccount && !firstStoryDone && !signInFirst))
    }

    var body: some View {
        Group {
            switch gate {
            case .intro:
                FirstRunWelcomeView(isOnboardingComplete: $profileManager.hasCompletedOnboarding)
            case .signIn:
                AccountSignInView()
            case .consent:
                if account.checkingConsent { AccountWaitView() } else { ParentConsentView() }
            case .restoring:
                AccountRestoreView()
            case .createProfile:
                ProfileCreationView()
            case .selectProfile:
                ProfileSelectorView()
            case .app:
                ContentView()
            }
        }
        .animation(MP.M.gated(MP.M.base), value: gate)
        .overlay { ProfileFlightLayer() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { sync.schedule(after: 0) }
        }
        .onAppear {
            #if DEBUG
            MPDebugLaunch.applyBeforeGate()
            #endif
            // Çocuğun adı loglanmaz (CLAUDE.md §10); yalnızca seçili profil var mı.
            logger.debug("Aktif profil seçili: \(profileManager.currentProfile != nil, privacy: .public)")
        }
    }
}
