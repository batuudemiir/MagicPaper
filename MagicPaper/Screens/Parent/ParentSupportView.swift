import SwiftUI
import UIKit

/// Yardım (vizyon planı düzen 12; 23 Aralık 2026'da pencereden sayfaya): bize yaz, adresi kopyala, sık
/// sorulanlar ve sürüm bilgisi. Mail kurulu değilse "Bize yaz" adresi kopyalar;
/// hiçbir şey sessizce boşa düşmez. Ebeveyn alanı: Ragi yok.
struct ParentSupportView: View {
    static let email = "support@magicpaperkids.com"

    @EnvironmentObject private var app: MPAppState
    let onBack: () -> Void

    @Environment(\.openURL) private var openURL
    /// Cevabı açık olan soru; aynı anda bir tane.
    @State private var opened: String?

    /// App Store'daki sayfanın numarası. Uygulama yayımlanınca buraya yazılır; boşken
    /// "Uygulamayı değerlendir" görünmez, çünkü dokununca açılacak bir sayfa yok.
    static let appStoreID: String? = nil

    static var reviewURL: URL? {
        appStoreID.flatMap { URL(string: "https://apps.apple.com/app/id\($0)?action=write-review") }
    }

    struct Question {
        let title: String
        let answer: String
        /// Cevabın söylediği ayarın sayfası.
        var route: MPParentRoute? = nil
        var routeTitle: String? = nil
    }

    /// Yalnızca doğru olanlar (Faz 8 güven bloğu ile aynı dil).
    static let questions: [Question] = [
        Question(title: "Büyük şifremi unuttum",
                 answer: "Kapıda Unuttum'a dokun. Hesabın varsa yeniden giriş yaparsın, yoksa telefonunun kilidini açarsın. Sonra yeni bir şifre belirlersin."),
        Question(title: "Süre dolunca ne oluyor?",
                 answer: "Masal kaldığı yerde kapanır ve yarını bekler. Bugünlük 15 dakika daha verebilirsin: süre dolunca ekranda çıkan düğmeden ya da Okuma sayfasından.",
                 route: .reading, routeTitle: "Okuma sayfasını aç"),
        Question(title: "Hatırlatma ne zaman gelir?",
                 answer: "Seçtiğin saatte, akşamları. Masal okunan akşam hatırlatma gelmez.",
                 route: .evening, routeTitle: "Akşam sayfasını aç"),
        Question(title: "Aboneliğimi nasıl iptal ederim?",
                 answer: "Abonelik sayfasındaki Aboneliği yönet satırı App Store'u açar, iptal oradadır. Ödediğin sürenin sonuna kadar Premium açık kalır.",
                 route: .subscription, routeTitle: "Abonelik sayfasını aç"),
        Question(title: "Telefonumu değiştirirsem ne olur?",
                 answer: "Yeni telefonda aynı hesapla gir. Profiller, masallar ve okuma ilerlemesi gelir. Büyük şifresini yeni telefonda yeniden belirlersin.",
                 route: .account, routeTitle: "Giriş ve hesap sayfasını aç"),
        Question(title: "MagicPaper'ı ana ekrana nasıl eklerim?",
                 answer: "Ana ekranda boş bir yere basılı tut. Sol üstteki düğmeden araç takımı eklemeyi aç, MagicPaper'ı bul. Bu akşamın masalı ya da haftanın okuma günleri ana ekranda durur."),
        Question(title: "Masallar nerede yazılıyor?",
                 answer: "Masallar cihazda, çocuklar için yazılmış parçalardan kurulur. Masal metni için internet gerekmez."),
        Question(title: "Yıldızlar satın alınır mı?",
                 answer: "Hayır. Yıldızlar yalnızca okuyarak kazanılır, parayla alınmaz ve kaybolmaz.",
                 route: .stars, routeTitle: "Yıldız ve süsler sayfasını aç"),
        Question(title: "Verilerimizi nasıl silerim?",
                 answer: "Giriş ve hesap sayfasının en altındaki satır çocuk profillerini, masalları ve kayıtları siler. Geri alınamaz.",
                 route: .account, routeTitle: "Giriş ve hesap sayfasını aç")
    ]

    var body: some View {
        ParentWorldPage("Yardım", prop: .mailbox, sky: .bear, onBack: onBack) {
            ParentSection(title: "Sık sorulanlar") {
                ForEach(Array(Self.questions.enumerated()), id: \.element.title) { index, question in
                    if index > 0 { MPRowDivider(area: .parent) }
                    row(question)
                }
            }
            ParentSection(title: "Bize ulaş") {
                ParentRowButton(systemImage: "message", tone: .lav, title: "Bize yaz",
                                subtitle: Self.email, action: write)
                MPRowDivider(area: .parent)
                ParentRowButton(systemImage: "doc.on.doc", tone: .sky, title: "Adresi kopyala",
                                action: copy)
                if let review = Self.reviewURL {
                    MPRowDivider(area: .parent)
                    ParentRowButton(systemImage: "star", tone: .yellow, title: "Uygulamayı değerlendir",
                                    subtitle: "App Store'da yorum sayfası açılır") { openURL(review) }
                }
            }
            Text(versionLine)
                .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                .frame(maxWidth: .infinity)
                .textSelection(.enabled)
        }
    }

    /// Soru satırın tamamı; dokununca cevap altında açılır.
    private func row(_ question: Question) -> some View {
        let isOpen = opened == question.title
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(MP.M.gated(MP.M.base)) { opened = isOpen ? nil : question.title }
            } label: {
                HStack(spacing: MPSpacing.sm) {
                    Text(LocalizedStringKey(question.title)).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    MPIcon("chevron.down", size: MP.G.sm, weight: .bold)
                        .foregroundStyle(MPColor.textSecondary)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .padding(.horizontal, MPSpacing.md)
                .padding(.vertical, MPSpacing.sm)
                .frame(minHeight: MPSize.minTouchParent)
                .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle(.highlight))
            .accessibilityValue(isOpen ? "Cevap açık" : "Cevap kapalı")
            if isOpen {
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    Text(LocalizedStringKey(question.answer)).mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let route = question.route, let title = question.routeTitle {
                        Button { app.router.parentRoute = route } label: {
                            Text(LocalizedStringKey(title)).mpText(.supporting).fontWeight(.heavy)
                                .foregroundStyle(MPColor.actionPrimary)
                                .multilineTextAlignment(.leading)
                                .frame(minHeight: MPSize.minTouchParent)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(MPPressStyle())
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, MPSpacing.md)
                .padding(.bottom, MPSpacing.sm)
            }
        }
    }

    /// "MagicPaper 1.2 (45) · iOS 18.2": destek yazışmasında ilk sorulan.
    private var versionLine: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "MagicPaper \(version) (\(build)) · iOS \(UIDevice.current.systemVersion)"
    }

    private func write() {
        let subject = "MagicPaper destek".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let body = versionLine.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: "mailto:\(Self.email)?subject=\(subject)&body=\(body)") else {
            copy()
            return
        }
        // Mail kurulu değilse açılmaz; o zaman adres kopyalanır.
        UIApplication.shared.open(url) { opened in
            if !opened { Task { @MainActor in copy() } }
        }
    }

    private func copy() {
        UIPasteboard.general.string = Self.email
        MPHaptics.success()
        app.showToast("Adres kopyalandı", symbol: "doc.on.doc")
    }
}
