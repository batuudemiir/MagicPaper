import SwiftUI

// MARK: - Renk yardımcısı

/// Paletin kurucusu. Ham `hex` değerleri YALNIZCA `MP.Palette` içinde
/// yazılır; bileşenler `MP.C` / `MP.Palette` token'larını kullanır.
extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

// MARK: - Tema

/// MagicPaper tasarım sistemi token'ları.
///
/// **Bu dosya token'ların tek kaynağıdır.** Daha önce buradaki yorum bir
/// `tokens/*.css` kümesine işaret ediyordu; öyle bir klasör depoda yok ve
/// hiç olmadı. Renk, tipografi, boşluk, yarıçap, gölge ve hareket
/// değerleri artık yalnızca burada tanımlanır — dışarıda bir kopya veya
/// üretim adımı yoktur.
///
/// Değer eklerken: önce `Palette`'e ham rengi, sonra `C`'ye anlamını yaz.
/// Bileşenler `Palette`'i değil `C`'yi okur; `Palette`'i doğrudan okuyan
/// tek yer marka dışı aksanlardır (`World`, `ReadTheme`, `C.avatarAccents`,
/// `C.avatarParts`).
enum MP {

    // MARK: Temel palet

    enum Palette {
        // Mor — eylem rengi (karar: 3 Ekim 2026). 500, 600 ve 900 İrem'in
        // canvas'ından; 400, 50 ve 100 türetildi ve onaylandı. Kontrastlar
        // `docs/MagicPaper_Design_System.md`'de. Degrade yok.
        static let mor50      = Color(hex: 0xF2EDFA)
        static let mor100     = Color(hex: 0xDCD0F1)
        static let mor400     = Color(hex: 0x7653C2)
        static let mor500     = Color(hex: 0x6A47B8)
        static let mor600     = Color(hex: 0x5C3A8F)
        static let mor900     = Color(hex: 0x3A2458)
        /// Kâğıtta 3.74:1 — metin ve ikon için yetersiz. Yalnızca
        /// `C.focusRing` ve `C.brandTrack` okur.
        static let morLavanta = Color(hex: 0x8F6BD6)

        // Gül — eski birincil marka; artık dünya ve avatar aksanı
        static let gul50  = Color(hex: 0xFDF0F4)
        static let gul100 = Color(hex: 0xF9D9E3)
        static let gul200 = Color(hex: 0xF0AEC3)
        static let gul300 = Color(hex: 0xE37E9E)
        static let gul400 = Color(hex: 0xD25C81)
        static let gul500 = Color(hex: 0xC1436B)
        static let gul600 = Color(hex: 0xA8355A)
        static let gul700 = Color(hex: 0x872844)
        static let gul800 = Color(hex: 0x5E1B2F)
        static let gul900 = Color(hex: 0x3B111E)

        // Hardal — sıcaklık, ödül
        static let hardal50  = Color(hex: 0xFDF6E7)
        static let hardal100 = Color(hex: 0xF9E8BF)
        static let hardal200 = Color(hex: 0xF2D183)
        static let hardal300 = Color(hex: 0xEABA4C)
        static let hardal400 = Color(hex: 0xE0A32E)
        static let hardal500 = Color(hex: 0xC98A1C)
        static let hardal600 = Color(hex: 0xA46E12)
        static let hardal700 = Color(hex: 0x754E0C)

        // Mercan — enerji, uyarı
        static let mercan50  = Color(hex: 0xFDF1EC)
        static let mercan100 = Color(hex: 0xF9DACE)
        static let mercan200 = Color(hex: 0xF2B49B)
        static let mercan300 = Color(hex: 0xEC8D69)
        static let mercan400 = Color(hex: 0xE4572E)
        static let mercan500 = Color(hex: 0xC74522)
        static let mercan600 = Color(hex: 0x9E3319)
        static let mercan700 = Color(hex: 0x6E2211)

        // Yeşim — sakinlik, başarı
        static let yesim50  = Color(hex: 0xEAF4F1)
        static let yesim100 = Color(hex: 0xC9E4DC)
        static let yesim200 = Color(hex: 0x94CBBC)
        static let yesim300 = Color(hex: 0x5CAF9B)
        static let yesim400 = Color(hex: 0x2E7D6B)
        static let yesim500 = Color(hex: 0x26685A)
        static let yesim600 = Color(hex: 0x1D5147)
        static let yesim700 = Color(hex: 0x133731)

        // Gece — okuma modu, derinlik
        // 25 ve 50, gece temasının metin mürekkepleridir: zemin koyu olduğu
        // için ramp burada ters çalışır, en açık ton en okunur olandır.
        static let gece25  = Color(hex: 0xE4E9F2)
        static let gece50  = Color(hex: 0xC6CFDD)
        static let gece100 = Color(hex: 0xD4DCEA)
        static let gece200 = Color(hex: 0x9BAAC6)
        static let gece300 = Color(hex: 0x5D719A)
        static let gece400 = Color(hex: 0x3A4E76)
        static let gece500 = Color(hex: 0x26385C)
        static let gece600 = Color(hex: 0x1B2A4A)
        static let gece700 = Color(hex: 0x121D34)
        static let gece800 = Color(hex: 0x0B1322)

        // Tepe dünyası (karar: 23 Aralık 2026, Batuhan: onboarding v2). Beş arkadaşın
        // gök rengi ve tepenin üstündeki basit şekiller; yalnızca `DesignSystem/World`.
        static let gokTarcin    = Color(hex: 0x8FD3C0)
        static let gokYildiz    = Color(hex: 0xF2C95E)
        static let gokBogurtlen = Color(hex: 0xF4A9C6)
        static let gokKestane   = Color(hex: 0x9CC4F0)
        static let gokSimit     = Color(hex: 0xF5B48A)
        static let tepeLila     = Color(hex: 0xB9A0EE)
        static let tepeGece     = Color(hex: 0x53358F)
        static let yaprak100 = Color(hex: 0x94D3A8)
        static let yaprak200 = Color(hex: 0x7CC7B4)
        static let yaprak300 = Color(hex: 0x5FB39F)
        static let govde     = Color(hex: 0xA9714B)
        static let mantarTuruncu = Color(hex: 0xE8794F)
        static let mantarPembe   = Color(hex: 0xEF8FB4)
        static let mantarSap     = Color(hex: 0xFFF3DF)
        static let tasLila       = Color(hex: 0xD9CFE8)
        static let tasLilaKoyu   = Color(hex: 0xC3BACF)

        // Okuma sayfasının patikası (karar: 25 Aralık 2026, Batuhan). Tepe metnin
        // altında durur; dünyadakinden açık. Yalnızca `C.Trail` okur.
        static let patikaTepe   = Color(hex: 0x8ED0A0)
        static let patikaUzak   = Color(hex: 0xDCEFDD)
        static let patikaIz     = Color(hex: 0x6FB887)
        static let patikaTepeSepya = Color(hex: 0xA9C493)
        static let patikaUzakSepya = Color(hex: 0xDFE0BD)
        static let patikaIzSepya   = Color(hex: 0x8FAE78)
        static let patikaTepeGece  = Color(hex: 0x4B4080)
        static let patikaUzakGece  = Color(hex: 0x352E58)
        static let patikaIzGece    = Color(hex: 0x5D5296)
        static let patikaTasGece   = Color(hex: 0x8A7FC0)
        static let morSoluk        = Color(hex: 0xA78FDC)
        static let morSolukKoyu    = Color(hex: 0x7F68B8)
        static let dugmeGece       = Color(hex: 0x4A4264)
        static let dugmeGeceKoyu   = Color(hex: 0x2A2440)

        // Masal oluşturma dünyası (karar: 23 Aralık 2026, Batuhan): seçilen masal
        // türünün göğü ve yazılırkenki tepesi. Yalnızca `C.Creation` okur.
        static let gokFiliz     = Color(hex: 0xA9D8AE)
        static let gokYazMacera = Color(hex: 0xCF5F36)
        static let tepeYazMacera = Color(hex: 0x96401F)
        static let filizSap     = Color(hex: 0x5FA35C)
        static let filizYaprak  = Color(hex: 0x6CB868)
        static let cadirIc      = Color(hex: 0x6B3D25)

        // Ana sayfanın çayırı (karar: 26 Aralık 2026, Batuhan): günün dört saatinde gök,
        // çayır ve kâğıt; Buluşma Ağacı'nın üç yaprağı. Yalnızca `C.Meadow` okur.
        static let cayirGok   = [Color(hex: 0xFBD3C4), Color(hex: 0xA9D3F5), Color(hex: 0xF5A67C), Color(hex: 0x33205A)]
        static let cayirCimen = [Color(hex: 0xC3E5C6), Color(hex: 0xB5E0BD), Color(hex: 0xDCD08F), Color(hex: 0x4D3589)]
        static let cayirKagitAksam = Color(hex: 0xFFF4E4)
        static let cayirKagitGece  = Color(hex: 0x3F2672)
        static let cayirKartGece   = Color(hex: 0x55388F)
        static let cayirYaprak      = [yaprak300, Color(hex: 0x6CC08B), Color(hex: 0x8FD3A0)]
        static let cayirYaprakAksam = [Color(hex: 0x8A9A4E), Color(hex: 0xA3AB55), Color(hex: 0xC0BD66)]
        static let cayirYaprakGece  = [Color(hex: 0x46307C), Color(hex: 0x5A3F9C), Color(hex: 0x7354BA)]
        static let cayirGunes      = Color(hex: 0xFFD970)
        static let cayirGunesAksam = Color(hex: 0xFFE2A0)
        static let cayirKovuk      = Color(hex: 0x6B4027)

        /// Çocuk sayfalarının gökleri (26 Aralık 2026): her sayfa kendi rengiyle açılır.
        static let sayfaPembe   = Color(hex: 0xF6BFD2)
        static let sayfaNane    = Color(hex: 0xA5DCCB)
        static let sayfaSari    = Color(hex: 0xF8DD97)
        static let sayfaMor     = Color(hex: 0xCDBDF0)
        static let sayfaSeftali = Color(hex: 0xF7C9A2)
        static let sayfaYesil   = Color(hex: 0xB8DFC4)
        static let sayfaLila    = Color(hex: 0xBCA6EE)
        // Masallar'ın rafları (29 Aralık 2026): her rafın göğü. Kalanı yukarıdaki sayfa renkleri.
        static let rafGul       = Color(hex: 0xF3C3B0)
        static let rafMavi      = Color(hex: 0xB9D7F4)
        static let rafHardal    = Color(hex: 0xF6D79A)
        static let rafLeylak    = Color(hex: 0xC3B4EE)
        static let rafKayisi    = Color(hex: 0xF7CFA6)
        static let rafEflatun   = Color(hex: 0xD3C6F0)
        static let evSoluk      = Color(hex: 0xE6DCF2)
        static let evSolukCati  = Color(hex: 0xCBBFE0)
        static let yolKum       = Color(hex: 0xF0DFC4)

        // Mürekkep — tüm metin
        static let murekkep900 = Color(hex: 0x2E1E3E)
        /// Ragi'nin göz bandı ve kirpiği (karakter sayfası).
        static let ragiBand = Color(hex: 0x65306E)
        static let ragiLash = Color(hex: 0x8F6BD6)
        static let murekkep700 = Color(hex: 0x4A3640)
        static let murekkep500 = Color(hex: 0x6E5964)
        static let murekkep300 = Color(hex: 0x9B8892)

        // Kağıt — nötrler (sistemde soğuk gri yoktur)
        static let kagit0   = Color(hex: 0xFFFFFF)
        static let kagit50  = Color(hex: 0xFFFBF6)
        static let kagit100 = Color(hex: 0xFFF8EE)
        static let kagit200 = Color(hex: 0xF7EDE1)
        static let kagit300 = Color(hex: 0xEEDFCF)
        static let kagit400 = Color(hex: 0xDFCBB6)
        static let kagit500 = Color(hex: 0xC3AB93)

        // Tepenin içindeki oda (karar: 23 Aralık 2026, Batuhan: "Büyükler için"):
        // kapı, kilit, fener, haftanın evleri ve akşam göğü. Yalnızca `C.Room` okur.
        static let geceDerin     = Color(hex: 0x2A1741)
        static let kapiCerceve   = Color(hex: 0xC79A4B)
        static let kapiCerceveKoyu = Color(hex: 0x8A6330)
        static let kapiTahta     = Color(hex: 0xE0703F)
        static let kapiTahtaKoyu = Color(hex: 0xC25A2D)
        static let kapiArka      = Color(hex: 0xA94D27)
        static let kilitGovde    = Color(hex: 0xF3EEFB)
        static let isikSicak     = Color(hex: 0xFFE6A3)
        static let odaZemin      = Color(hex: 0xF6CF7C)
        static let gunBatimi     = Color(hex: 0xF5A86C)
        static let alacaMor      = Color(hex: 0xA2508F)
        static let agacGece      = Color(hex: 0x7A57C9)
        static let evBal         = Color(hex: 0xF2B45E)
        static let evMavi        = Color(hex: 0x7FB0EA)
        static let evMor         = Color(hex: 0x9B7BE0)

        // Rozetlerin on beş yeri (karar: 25 Aralık 2026, Batuhan): kumaş, kenar,
        // zemin; altında küçük resimlerin ek tonları. Yalnızca `C.Badge` okur.
        static let rozetKule    = [Color(hex: 0xEFE3FF), mor500, mor100]
        static let rozetAgac    = [Color(hex: 0xDFF3E4), Color(hex: 0x3F8F6C), Color(hex: 0xCDEADB)]
        static let rozetBahce   = [Color(hex: 0xD8F0E8), Color(hex: 0x2F8F7F), Color(hex: 0xC5E8DE)]
        static let rozetKamp    = [Color(hex: 0xFDE5D6), kapiTahtaKoyu, Color(hex: 0xF9D2B5)]
        static let rozetBalon   = [Color(hex: 0xDCEBFB), Color(hex: 0x3F7BC4), Color(hex: 0xC3DCF7)]
        static let rozetTren    = [Color(hex: 0xFFF0CF), Color(hex: 0xB9791B), Color(hex: 0xF6DD9B)]
        static let rozetPatika  = [Color(hex: 0xFFE3EC), Color(hex: 0xC94F7C), Color(hex: 0xF6C6D6)]
        static let rozetDost    = [Color(hex: 0xFFE6E0), Color(hex: 0xD0574A), Color(hex: 0xF8CFC6)]
        static let rozetEv      = [Color(hex: 0xFFE9D2), Color(hex: 0xC9652F), Color(hex: 0xF9D2B5)]
        static let rozetFener   = [Color(hex: 0xFFF3D3), Color(hex: 0xB8860B), Color(hex: 0xF8E3A4)]
        static let rozetSahne   = [Color(hex: 0xFBE0EA), Color(hex: 0xB34F7A), Color(hex: 0xF3C3D5)]
        static let rozetTabela  = [Color(hex: 0xE3E0FB), Color(hex: 0x5B55B5), Color(hex: 0xCFCAF3)]
        static let rozetAy      = [Color(hex: 0xDCD6F7), Color(hex: 0x4B3B95), tepeGece]
        static let rozetGizli   = [Color(hex: 0xE6DCFF), Color(hex: 0x6F58B0), tepeGece]
        static let rozetGun     = [Color(hex: 0xFFE3EC), Color(hex: 0xC94F7C), tepeGece]
        static let rozetTepe    = [Color(hex: 0xC4E6D4), Color(hex: 0xF9D2B5), Color(hex: 0xF3BFD2),
                                   Color(hex: 0xB79AF0), Color(hex: 0x4B2F86)]
        static let rozetGok     = Color(hex: 0xCFE2FB)
        static let rozetElma    = Color(hex: 0xEF6F7F)
        static let rozetYaprak  = Color(hex: 0x6CC08B)
        static let rozetTen     = Color(hex: 0xF7C08A)
        static let rozetGeceDal = Color(hex: 0x7D66C2)

        // Sepya — yalnızca okuma temasının kağıdı ve mürekkebi.
        // Kağıt ailesinden ayrı durur: `kagit` arayüzün zeminidir, `sepya`
        // kitabın kendi kağıdıdır ve arayüzde kullanılmaz.
        static let sepya50  = Color(hex: 0xF7EFDE)
        static let sepya300 = Color(hex: 0xB49A78)
        static let sepya500 = Color(hex: 0x7A6248)
        static let sepya700 = Color(hex: 0x503A22)
        static let sepya900 = Color(hex: 0x3B2A18)

        // Okuyucunun iki ek kâğıdı (21 Ekim 2026). Krem gündüzle sepya arası
        // sıcak beyaz; Akşam geceden önceki yumuşak mor-gri. Yalnızca
        // `ReadTheme` okur. Kontrast: mürekkep ve ikincil yazı ≥ 4.5:1.
        static let krem100  = Color(hex: 0xFBF3E4)
        static let aksam25  = Color(hex: 0xEDE6F4)
        static let aksam200 = Color(hex: 0xC2B8D3)
        static let aksam300 = Color(hex: 0xD4C2F2)
        static let aksam700 = Color(hex: 0x3B3450)

        // Dünya aksanları — gül/hardal/mercan/yeşim/gece'nin karşılamadığı
        // masal dünyaları. Tüketicileri: `MP.World.accent` ve ondan türeyen
        // kategori eşlemeleri. Marka rengi değillerdir, arayüzde tek
        // başlarına kullanılmazlar.
        static let deniz400 = Color(hex: 0x2A7A94)
        static let fosil400 = Color(hex: 0x7A6A3A)
        static let lila400  = Color(hex: 0xB265A8)
        static let kahve400 = Color(hex: 0x8A5A32)
        static let buz400   = Color(hex: 0x6E93B8)
        static let cimen400 = Color(hex: 0x8AA23C)
        static let metal400 = Color(hex: 0x5C6B7A)

        // Kitap karakteri (B2) — ten ve saç. Sıcak, boyanmış tonlar; arayüz
        // rengi değildir. Tek tüketicisi `C.avatarParts`. Yer tutucu değerler:
        // nihai liste Zehra'nın kararı (docs/B2_SCENE_LIBRARY_PLAN.md §9).
        static let tenAcik   = Color(hex: 0xF3D2B8)
        static let tenBugday = Color(hex: 0xD9A77C)
        static let tenEsmer  = Color(hex: 0xA86B45)
        static let tenKoyu   = Color(hex: 0x6B4029)
        static let sacSiyah  = Color(hex: 0x2E2426)
        static let sacKahve  = Color(hex: 0x5E3B26)
        static let sacKumral = Color(hex: 0x8A4B2A)
        static let sacSari   = Color(hex: 0xD9B26A)
        static let sacKizil  = Color(hex: 0xB5502E)

        // Kahraman (Faz 9, Duolingo dili): düz renkler, kontur yok. Sıra sabit:
        // seçim `HeroLook`'ta indeks olarak saklanır; yeni renk yalnızca sona.
        static let heroSkin: [Color] = [Color(hex: 0xFBE3D0), tenAcik, tenBugday,
                                        Color(hex: 0xC08A5E), tenEsmer, tenKoyu]
        static let heroHair: [Color] = [sacSiyah, sacKahve, sacKumral, sacSari, sacKizil,
                                        Color(hex: 0xF0DCAE), Color(hex: 0x8F6BD6), Color(hex: 0x4F7FD8)]
        static let heroFur: [Color] = [Color(hex: 0xF2A65A), Color(hex: 0xB9A999), Color(hex: 0x9A6A44),
                                       Color(hex: 0xF6EFE6), Color(hex: 0xE9CDA6), Color(hex: 0x8F6BD6)]
        static let heroCloth: [Color] = [deniz400, yesim400, hardal300, mercan400, lila400, gul500,
                                         Color(hex: 0x6A47B8), Color(hex: 0x3E6FB5)]
        static let heroCheek = Color(hex: 0xF29BA8)
        static let heroMouth = Color(hex: 0x7A2E3B)
        static let heroTongue = Color(hex: 0xE8707E)
        static let heroGold = Color(hex: 0xF4B735)
    }

    // MARK: Semantik renkler — bileşenlerde YALNIZCA bunları kullan

    /// Geçiş köprüsü (FAZ 17): semantik adlar Pastel Masal asset'lerine
    /// (`MPColor`) yönlenir. Taşınan ekranlar doğrudan `MPColor` okur.
    enum C {
        static let brand      = MPColor.actionPrimary
        static let brandHover = Palette.mor400
        static let brandPress = MPColor.brandPurple
        static let brandEdge  = MPColor.brandNight
        static let brandSoft  = MPColor.actionSoft
        /// `brandSoft` yüzeyin süs kenarı ve sönük veri çubuğu. Metin taşımaz.
        static let brandSoftEdge = MPColor.borderOutline
        /// `brandSoft` üstünde metin ve ikon (7.44:1).
        static let brandInk   = MPColor.brandPurple
        /// Tamamlanmış adım noktası. Metin dışı öğe (3.74:1 ≥ 3:1).
        static let brandTrack = MPColor.brandLavender
        static let textOnBrand = MPColor.textOnAction

        static let reward     = MPColor.brandStar
        static let rewardEdge = Palette.hardal600
        static let rewardSoft = MPColor.statusWarningSoft
        static let premiumInk = Palette.hardal700

        static let play     = MPColor.brandCoral
        static let playEdge = Palette.mercan600
        static let playSoft = MPColor.worldPeachSoft

        static let calm     = MPColor.statusSuccess
        static let calmEdge = Palette.yesim600
        static let calmSoft = MPColor.statusSuccessSoft

        /// Ana sayfa zemini (22 Kasım 2026, İrem): başlık sahnesinin boyanmış alt
        /// kenarı (23 Kasım, GPT "Gunduz-Gece-v2") tam olarak bu renge (#FFF8EE)
        /// erir; kodla geçiş gerekmez.
        static let homePaper = Palette.kagit100

        /// Ana sayfa başlığının göğü (23 Kasım 2026, İrem; yeni ana sayfa):
        /// mordan beyaza inen geçiş. Tasarım yasası arayüz yüzeyinde gradient
        /// istemiyor; İrem'in kararı, Batuhan onayladı (24 Kasım 2026).
        /// Duraklar: selam ve alt satır koyu morun üstünde kalsın (beyaz yazı
        /// 4.5:1), lavanta bilgi kartlarının arkasında başlasın.
        static let homeSky: [Gradient.Stop] = [
            .init(color: Palette.mor600, location: 0),
            .init(color: Palette.mor400, location: 0.45),
            .init(color: Palette.mor100, location: 0.75),
            .init(color: Palette.mor50, location: 0.9),
            .init(color: Palette.kagit0, location: 1)
        ]
        /// Ana sayfa başlığı iki kat (24 Kasım 2026): selamın oturduğu koyu gök ve
        /// altında beyaza inen geçiş. Tek `homeSky` başlığın yüksekliğine göre
        /// yayıldığı için bilgi kartları gizlenince (Küçük kademe) selam açık
        /// morun üstüne düşüyordu. `textOnArt` ve `textOnArtMuted` her durakta ≥ 4.5:1
        /// (`HomeTonightCopyTests`).
        static let homeSkyTop: [Gradient.Stop] = [
            .init(color: Palette.mor600, location: 0),
            .init(color: Palette.mor500, location: 1)
        ]
        /// Selamın altından kâğıda iniş; bilgi kartları varsa arkasında.
        static let homeSkyFade: [Gradient.Stop] = [
            .init(color: Palette.mor500, location: 0),
            .init(color: Palette.mor400, location: 0.2),
            .init(color: Palette.mor100, location: 0.6),
            .init(color: Palette.mor50, location: 0.82),
            .init(color: Palette.kagit0, location: 1)
        ]

        static let textTitle = MPColor.textPrimary
        static let textBody  = MPColor.textPrimary
        static let textMuted = MPColor.textSecondary
        static let textFaint = MPColor.textTertiary
        static let textLink  = MPColor.actionPrimary

        static let surfaceApp     = MPColor.backgroundKid
        static let surfaceCard    = MPColor.backgroundSurface
        static let surfaceSunken  = MPColor.backgroundSunken
        static let surfaceRaised  = MPColor.backgroundSurface
        static let surfaceInverse = Palette.gece600

        static let borderHairline = MPColor.borderKid
        static let borderStrong   = MPColor.borderDashed
        static let edgeCard       = MPColor.borderKid
        static let edgeInverse    = Palette.gece800

        static let success = MPColor.statusSuccess
        static let warning = MPColor.statusWarning
        static let danger  = MPColor.statusDanger

        static let focusRing = Palette.morLavanta
        static let scrim     = Palette.murekkep900.opacity(0.44)
        static let ragiLid   = Palette.ragiBand
        // Kahraman (`HeroAvatarView`).
        static let heroSkin = Palette.heroSkin
        static let heroHair = Palette.heroHair
        static let heroFur = Palette.heroFur
        static let heroCloth = Palette.heroCloth
        static let heroCheek = Palette.heroCheek
        static let heroMouth = Palette.heroMouth
        static let heroTongue = Palette.heroTongue
        static let heroGold = Palette.heroGold
        static let heroInk = Palette.murekkep900
        static let heroWhite = Palette.kagit0
        static let ragiLash  = Palette.ragiLash

        /// Dairesel öğelerin sert alt kenarı — `mpEdge`'in yuvarlak karşılığı.
        /// Dikdörtgen kenarlar dolu renk kullanır; daire altında çalışan tek
        /// çözüm yarı saydam mürekkep olduğu için ayrı token.
        static let edgeCircle = Palette.murekkep900.opacity(0.18)

        /// Renkli zemin üstündeki kenar (toast gibi). `edgeCard` kağıt
        /// üstünde çalışır; renk üstünde aynı tonu vermediği için ayrı.
        static let edgeOnColor = Palette.murekkep900.opacity(0.22)

        /// Yarı saydam (`.ultraThinMaterial`) yüzeylerin kenarı.
        static let edgeGlass = Palette.murekkep900.opacity(0.12)

        /// İllüstrasyonun üstündeki metin — yalnızca `MP.Scrim.art` üstünde.
        /// Kontrastı `StoryArtKitTests` en kötü duruma (beyaz resim) karşı ölçer.
        static let textOnArt      = Palette.gece25
        static let textOnArtMuted = Palette.gece100
        /// Görseli henüz gelmemiş bir sanat setinin gece zemini.
        static let surfaceNight   = Palette.gece700

        /// İlk açılışın düz, doygun sayfa zeminleri (karar: 12 Aralık 2026, Batuhan:
        /// App Store'daki startup uygulamaları gibi cesur renk, dev yazı, büyük Ragi).
        /// Degrade yok; her sayfa tek renk, sayfa değişince renk renge döner.
        /// Yazı: mor ve gece zeminde beyaz (≥ 6:1), sarı ve lila zeminde mürekkep (≥ 9:1).
        static let introPurple = Palette.mor500
        static let introYellow = Palette.hardal300
        static let introLilac  = Palette.mor100
        static let introNight  = Palette.mor900
        static let introInk    = Palette.murekkep900
        static let introPaper  = Palette.kagit0
        /// Ay ve yıldız çıkartmaları.
        static let introMoon   = Palette.hardal200
        static let introStar   = Palette.hardal300

        /// Tepe dünyası (`DesignSystem/World`; karar: 23 Aralık 2026, Batuhan).
        /// Sayfa yok: tek bir tepe döner, zemin soruyla renk değiştirir. Yazı bütün
        /// gündüz zeminlerinde mürekkep (≥ 6:1), gece zemininde beyaz.
        enum World {
            static let lilac     = Palette.tepeLila
            static let hillPaper = Palette.kagit50
            static let hillNight = Palette.tepeGece
            static let foxSky      = Palette.gokTarcin
            static let owlSky      = Palette.gokYildiz
            static let bearSky     = Palette.gokBogurtlen
            static let hedgehogSky = Palette.gokKestane
            static let catSky      = Palette.gokSimit
            static let leaves      = [Palette.yaprak200, Palette.yaprak300, Palette.yaprak100]
            static let leavesNight = [Palette.mor400, Palette.morLavanta, Palette.yesim300]
            static let trunk       = Palette.govde
            static let trunkNight  = Palette.mor600
            static let caps        = [Palette.mantarTuruncu, Palette.mantarPembe]
            static let stem        = Palette.mantarSap
            static let stone       = Palette.tasLila
            static let stoneNight  = Palette.mor500
            /// Kalın alt kenarlar: lila kart, sarı seçili kart, devre dışı düğme.
            static let edgeLilac   = Palette.mor100
            static let edgeYellow  = Palette.hardal600
            static let edgeOff     = Palette.tasLilaKoyu
            static let candle      = Palette.mantarPembe
            /// Yarı saydam bulut, yaprak ve şapka ışığı.
            static let cloud       = Palette.kagit0.opacity(0.36)
            static let shine       = Palette.kagit0.opacity(0.25)
            static let ground      = Palette.murekkep900.opacity(0.14)
        }

        /// Okuma sayfasının patikası (`ReaderHill`, `ReaderChrome`).
        struct Trail {
            let hill, far, trail, stone: Color
            /// Kabarık düğmenin yüzü ve kalın alt kenarı; çekilmişken `rest`.
            let face, faceEdge, rest, restEdge: Color

            static let next = Palette.mor500
            static let nextEdge = Palette.mor600
            static let star = Palette.hardal200
            static let leaf = Palette.hardal400
            static let flag = Palette.mercan400
            static let flagLast = Palette.hardal200
            static let pole = Palette.govde
            static let onNext = Palette.kagit0
            /// Uyku masalında Gece kâğıdının ilk sayfadaki rengi.
            static let dusk = Palette.aksam700

            static func of(_ theme: ReadTheme) -> Trail {
                switch theme {
                case .light, .cream:
                    Trail(hill: Palette.patikaTepe, far: Palette.patikaUzak, trail: Palette.patikaIz,
                         stone: Palette.kagit0, face: Palette.kagit0, faceEdge: Palette.tasLila,
                         rest: Palette.morSoluk, restEdge: Palette.morSolukKoyu)
                case .sepia:
                    Trail(hill: Palette.patikaTepeSepya, far: Palette.patikaUzakSepya, trail: Palette.patikaIzSepya,
                         stone: Palette.kagit50, face: Palette.kagit50, faceEdge: Palette.kagit400,
                         rest: Palette.morSoluk, restEdge: Palette.morSolukKoyu)
                case .dusk, .night:
                    Trail(hill: Palette.patikaTepeGece, far: Palette.patikaUzakGece, trail: Palette.patikaIzGece,
                         stone: Palette.patikaTasGece, face: Palette.dugmeGece, faceEdge: Palette.dugmeGeceKoyu,
                         rest: Palette.patikaIzGece, restEdge: Palette.dugmeGeceKoyu)
                }
            }
        }

        /// Ebeveyn odası (`Screens/Parent/World`; karar: 23 Aralık 2026, Batuhan).
        /// Yazı gündüz göğünde mürekkep, gece göğünde beyaz; içerik kâğıt tepede.
        enum Room {
            static let paper = Palette.kagit50
            static let night = Palette.mor900
            static let hillNight = Palette.mor500
            /// Kartın ve tuşun kalın alt kenarı: kâğıtta lila, gecede koyu mor.
            static let edge = Palette.tasLila
            static let edgeNight = Palette.geceDerin
            static let light = Palette.isikSicak
            static let lightSoft = Palette.isikSicak.opacity(0.2)

            static let frame = Palette.kapiCerceve
            static let frameDark = Palette.kapiCerceveKoyu
            static let door = Palette.kapiTahta
            static let doorLine = Palette.kapiTahtaKoyu
            static let doorBack = Palette.kapiArka
            static let knob = Palette.hardal300
            static let floor = Palette.odaZemin
            static let shelf = Palette.govde
            static let books = [Palette.mantarTuruncu, Palette.mor500, Palette.yaprak300, Palette.mantarPembe]
            static let chair = [Palette.mor600, Palette.agacGece, Palette.morLavanta]
            static let lock = Palette.kilitGovde
            static let shackle = Palette.tasLila
            static let open = Palette.yaprak300
            static let stone = Palette.morLavanta
            static let string = Palette.morLavanta
            static let lanternOff = Palette.tepeGece
            static let flame = Palette.mantarTuruncu

            static let treesNight = [Palette.agacGece, Palette.morLavanta]
            static let trunkNight = Palette.mor600
            static let houses = [Palette.mantarPembe, Palette.yaprak300, Palette.evBal, Palette.evMavi,
                                 Palette.mantarTuruncu, Palette.evMor, Palette.filizYaprak]
            static let roofs = [Palette.kapiTahta, Palette.mor500, Palette.yesim400, Palette.mercan500]
            static let window = Palette.isikSicak
            static let windowOff = Palette.murekkep900.opacity(0.33)
            static let wood = Palette.govde
            static let metal = Palette.tasLilaKoyu
            static let white = Palette.kagit0
            static let ink = Palette.murekkep900
            static let accent = Palette.mor500

            /// Uyku saati göğü: gün batımı, alaca, gece.
            static let sunset = Palette.gunBatimi
            static let dusk = Palette.alacaMor
            static let lateNight = Palette.geceDerin
        }

        /// Rozetlerin dünyası (`Screens/Badges`; karar: 25 Aralık 2026, Batuhan). Resimler
        /// süstür; adı ve durumu her zaman yanındaki yazı söyler.
        enum Badge {
            /// Bir yerin renkleri: madalyonun kumaşı ve kenarı, sayfasının göğü.
            struct Tone { let face: Color, edge: Color, sky: Color }
            private static func tone(_ c: [Color]) -> Tone { Tone(face: c[0], edge: c[1], sky: c[2]) }
            static let tower = tone(Palette.rozetKule)
            static let tree = tone(Palette.rozetAgac)
            static let garden = tone(Palette.rozetBahce)
            static let camp = tone(Palette.rozetKamp)
            static let balloon = tone(Palette.rozetBalon)
            static let train = tone(Palette.rozetTren)
            static let pals = tone(Palette.rozetPatika)
            static let hearts = tone(Palette.rozetDost)
            static let house = tone(Palette.rozetEv)
            static let lighthouse = tone(Palette.rozetFener)
            static let stage = tone(Palette.rozetSahne)
            static let signpost = tone(Palette.rozetTabela)
            static let moon = tone(Palette.rozetAy)
            static let secret = tone(Palette.rozetGizli)
            static let special = tone(Palette.rozetGun)

            /// Sayfadaki beş tepe, gündüzden geceye.
            static let hills = Palette.rozetTepe
            static let sky = Palette.rozetGok
            static let paper = Palette.kagit50

            static let ink = Palette.murekkep900
            static let white = Palette.kagit0
            static let cream = Palette.kagit100
            static let gold = Palette.hardal300
            static let goldSoft = Palette.hardal200
            static let light = Palette.isikSicak
            static let purple = Palette.mor500
            static let violet = Palette.morLavanta
            static let plum = Palette.tepeGece
            static let night = Palette.mor900
            static let nightDeep = Palette.geceDerin
            static let orange = Palette.mantarTuruncu
            static let teal = Palette.yaprak300
            static let pink = Palette.mantarPembe
            static let blue = Palette.evMavi
            static let blueSoft = Palette.rozetBalon[0]
            static let red = Palette.rozetElma
            static let rose = Palette.gul400
            static let berry = Palette.rozetSahne[1]
            static let fez = Palette.mercan500
            static let leaf = Palette.rozetYaprak
            static let stem = Palette.yesim300
            static let skin = Palette.rozetTen
            static let trunk = Palette.govde
            static let wood = Palette.kapiCerceveKoyu
            static let brick = Palette.kapiArka
            static let roof = Palette.kapiTahta
            static let door = Palette.cadirIc
            static let shut = Palette.kahve400
            static let branch = Palette.rozetGeceDal
            static let branchDark = Palette.rozetGizli[1]
            static let faded = Palette.tasLila
            static let fadedDeep = Palette.tasLilaKoyu
            static let stitch = Palette.murekkep300
            static let shine = Palette.kagit0.opacity(0.25)
            static let books = [purple, orange, teal, pink, gold, blue]
        }

        /// Ana sayfanın çayırı (`Screens/Home/HomeMeadow`; karar: 26 Aralık 2026, Batuhan).
        /// Diziler `HomeScenePhase` sırasıyla: sabah, gündüz, akşam, gece. Yazı gündüz
        /// mürekkep, gece beyaz (her zeminde ≥ 4.5:1, `HomeMeadowRulesTests`).
        enum Meadow {
            static let sky   = Palette.cayirGok
            static let grass = Palette.cayirCimen
            static let paper = [Palette.kagit50, Palette.kagit50, Palette.cayirKagitAksam, Palette.cayirKagitGece]
            static let ink = Palette.murekkep900
            static let inkNight = Palette.kagit0
            /// Başlığın üstündeki küçük yazı.
            static let accent = Palette.mor600
            static let accentNight = Palette.mor100
            /// Kâğıttaki ikinci satır.
            static let muted = MPColor.textSecondary
            static let mutedNight = Palette.mor100
            static let card = Palette.kagit0
            static let cardNight = Palette.cayirKartGece
            static let cardEdge = Palette.mor100
            static let cardEdgeNight = Palette.geceDerin
            static let track = Palette.mor50
            static let trackNight = Palette.cayirKagitGece

            static let sun = Palette.cayirGunes
            static let sunEvening = Palette.cayirGunesAksam
            static let halo = Palette.kagit0.opacity(0.28)
            static let cloud = Palette.kagit0.opacity(0.85)
            static let star = Palette.hardal300
            static let trunk = Palette.govde
            static let trunkNight = Palette.mor900
            static let leaves = Palette.cayirYaprak
            static let leavesEvening = Palette.cayirYaprakAksam
            static let leavesNight = Palette.cayirYaprakGece
            static let shine = Palette.kagit0.opacity(0.14)
            static let hollow = Palette.cayirKovuk
            static let lamp = Palette.isikSicak
            static let books = [Palette.gul400, Palette.yaprak300, Palette.mor500]

            /// Kitabın arka kapağı ve sayfaları.
            static let bookBack = Palette.mor900
            static let bookPages = Palette.kagit100
            static let spine = Palette.murekkep900.opacity(0.19)
            static let spineShine = Palette.kagit0.opacity(0.16)
            static let ribbon = Palette.mercan400
            static let bubble = Palette.kagit0
        }

        /// Masallar'ın raf işaretleri (`ShelfMark`; karar: 29 Aralık 2026, Batuhan).
        enum Shelves {
            static let original  = Palette.rafGul
            static let classics  = Palette.rafMavi
            static let anatolia  = Palette.rafHardal
            static let fables    = Palette.sayfaYesil
            static let bedtime   = Palette.rafLeylak
            static let series    = Palette.sayfaPembe
            static let short     = Palette.sayfaNane
            static let animals   = Palette.rafKayisi
            static let voiced    = Palette.gokKestane
            static let all       = Palette.rafEflatun
            static let search    = Palette.rafGul

            static let wall      = Palette.kilitGovde
            static let wallEdge  = Palette.tasLila
            static let roof      = Palette.morLavanta
            static let gate      = Palette.mor600
            static let pane      = Palette.aksam200
            static let plaster   = Palette.kagit100
            static let tile      = Palette.mercan500
            static let wood      = Palette.govde
            static let sail      = Palette.kagit50
            static let flag      = Palette.mercan400
            static let gold      = Palette.hardal300
            static let shell     = Palette.filizSap
            static let shellSpot = Palette.filizYaprak
            static let skin      = Palette.yaprak100
            static let belly     = Palette.sacSari
            static let moon      = Palette.hardal200
            static let moonLine  = Palette.hardal600
            static let cheek     = Palette.mercan200
            static let paper     = Palette.kagit0
            static let ink       = Palette.murekkep900
            static let light     = Palette.isikSicak
            static let glow      = Palette.isikSicak.opacity(0.33)
            static let bird      = Palette.evMavi
            static let birdWing  = Palette.gokKestane
            static let spines    = [Palette.evMavi, Palette.mantarPembe, Palette.yaprak300, Palette.evBal]
            static let done      = Palette.yaprak300
            /// Gece işaretin üstüne binen renk; ışıklar üstünde kalır.
            static let veil      = Palette.mor600.opacity(0.5)
        }

        /// Menü sayfalarının ve sekmelerin tepesi (`Screens/Hills`; karar: 26 Aralık 2026,
        /// Batuhan). Uyku vaktinde hepsi aynı gece: gök, kâğıt ve yazı `Meadow`'dan.
        enum Pages {
            static let journey  = Palette.cayirGok[1]
            static let stickers = Palette.sayfaPembe
            static let map      = Palette.sayfaNane
            static let words    = Palette.sayfaSari
            static let family   = Palette.sayfaMor
            static let library  = Palette.sayfaSeftali
            static let tales    = Palette.sayfaYesil
            static let profile  = Palette.sayfaLila
            static let skies    = [journey, stickers, map, words, family, library, tales, profile]

            static let roof = Palette.mor600
            static let roofNight = Palette.geceDerin
            /// Akşam evin duvarına binen renk.
            static let wallNight = Palette.mor500.opacity(0.55)
            /// Sırası gelmemiş günün evi: duvar, çatı.
            static let restHouse = [Palette.evSoluk, Palette.evSolukCati]
            static let restHouseNight = [Palette.cayirYaprakGece[1], Palette.cayirYaprakGece[0]]
            static let door = Palette.cayirKovuk
            static let smoke = Palette.kagit0

            static let album = Palette.gul300
            static let albumEdge = Palette.gul500
            static let albumPage = Palette.kagit50
            static let slot = Palette.tasLila

            static let road = Palette.yolKum
            static let roadNight = Palette.cayirYaprakGece[1]
            static let dash = Palette.kagit0
            static let dashNight = Palette.morLavanta
            static let wood = Palette.govde
            static let woodNight = Palette.mor600
            static let board = Palette.hardal100
            static let signEmpty = Palette.yesim100
            static let signMark = Palette.yesim400
            static let signMarkNight = Palette.mor100
            static let pin = Palette.mercan400
            /// Gece boyalı resmin üstüne binen renk.
            static let veil = Palette.geceDerin.opacity(0.35)

            static let leaf = Palette.kagit50
            static let leafNight = Palette.mor100
            static let leafOn = Palette.hardal300
            static let bud = Palette.kagit50
            /// Kelime ağacının tacı.
            static let crown = [Palette.yaprak300, Palette.cayirYaprak[1], Palette.yaprak200]
            static let white = Palette.kagit0
        }

        /// Masal ailem kuklaları (karar: 23 Aralık 2026, Batuhan): her görünümün
        /// kendi giysisi, saçı ve tüyü. Yüz ahşap rengidir, ten seçimi değildir.
        enum Doll {
            static let outfit      = [Palette.mor500, Palette.yesim400, Palette.mercan400, Palette.deniz400]
            static let outfitShade = [Palette.mor600, Palette.yesim500, Palette.mercan500, Palette.gece400]
            static let hair        = [Palette.gul500, Palette.sacKahve, Palette.sacSiyah, Palette.sacKizil]
            static let fur         = [Palette.kagit500, Palette.tasLilaKoyu, Palette.mantarSap, Palette.tenBugday]
            static let furShade    = [Palette.kahve400, Palette.murekkep300, Palette.kagit400, Palette.govde]
            static let bright      = [Palette.yesim300, Palette.mercan300, Palette.hardal400, Palette.gece300]
            static let brightShade = [Palette.yesim400, Palette.mercan400, Palette.hardal500, Palette.gece400]
            static let dream       = [Palette.morLavanta, Palette.yesim200, Palette.gul200, Palette.gokKestane]
            static let dreamShade  = [Palette.mor400, Palette.yesim300, Palette.gul300, Palette.gece300]
            static let shell       = [Palette.yesim400, Palette.govde, Palette.mor500, Palette.deniz400]
            static let shellShade  = [Palette.yesim300, Palette.mantarTuruncu, Palette.morLavanta, Palette.gokKestane]

            static let wood  = Palette.hardal100
            static let belly = Palette.kagit50
            static let ink   = Palette.murekkep900
            static let white = Palette.kagit0
            static let cheek = Palette.mantarPembe.opacity(0.8)
            static let beak  = Palette.mantarTuruncu
            static let skin  = Palette.yesim200
            static let water = Palette.gokKestane.opacity(0.75)
            static let glass = Palette.kagit0.opacity(0.42)
            static let glow  = Palette.hardal300
        }

        /// Masal oluşturma adımları ve Masal yazılıyor (karar: 23 Aralık 2026,
        /// Batuhan). Gündüz göğünde yazı mürekkep, yazılırken ve gece beyaz.
        enum Creation {
            static let learningSky   = Palette.gokFiliz
            static let adventureSky  = Palette.gokSimit
            static let learningWriting      = Palette.yesim500
            static let learningWritingHill  = Palette.yesim600
            static let adventureWriting     = Palette.gokYazMacera
            static let adventureWritingHill = Palette.tepeYazMacera
            static let adventureReady       = Palette.gokYildiz
            /// Sürpriz paketi: gövde, kapak, kurdele ve içi.
            static let box       = Palette.mantarPembe
            static let boxLid    = Palette.gul300
            static let boxRibbon = Palette.hardal300
            static let boxBow    = Palette.hardal500
            static let boxInside = Palette.mor900
            /// Seçime cevap: filiz ve çadır.
            static let sproutStem = Palette.filizSap
            static let sproutLeaf = Palette.filizYaprak
            static let tent       = Palette.mantarSap
            static let tentStripe = Palette.mantarTuruncu
            static let tentInside = Palette.cadirIc
            static let tentPole   = Palette.govde
            /// Tepeden kopan harfler ve açık sayfanın satırları.
            static let letters  = [Palette.kagit0, Palette.hardal200, Palette.gokBogurtlen]
            static let pageLine = Palette.tasLila
            static let halo     = Palette.kagit0.opacity(0.08)
            static let ray      = Palette.kagit0.opacity(0.32)
        }
        /// Markanın kalemi kâğıt zeminde yazarken logodaki "Paper"ın rengi
        /// (`MPWordmarkTone.onPaper`): sarı beyazda kaybolur, koyu hardal okunur.
        static let wordmarkPaperOnLight = Palette.hardal500

        /// Avatar madalyonunun renk kümesi.
        ///
        /// Sıra ve uzunluk sabittir: seçilen renk `UserDefaults`'ta *indeks*
        /// olarak saklanıyor (`mp_avatarColor_<uuid>`), bu yüzden araya renk
        /// eklemek kayıtlı profillerin rengini kaydırır. Yeni renk yalnızca
        /// sona eklenir.
        static let avatarAccents: [Color] = [
            Palette.gul400, Palette.hardal400, Palette.yesim400,
            Palette.mercan400, Palette.gece400, Palette.lila400
        ]

        /// Kitap karakterinin parça renkleri (B2), `avatar_kit.json`'daki
        /// `colorToken` adıyla. Kit hex yazmaz; adı buradan çözülür.
        /// `AvatarKitTests` kitteki her token'ın burada olduğunu denetler.
        static let avatarParts: [String: Color] = [
            "avatarSkinLight": Palette.tenAcik,
            "avatarSkinOlive": Palette.tenBugday,
            "avatarSkinBrown": Palette.tenEsmer,
            "avatarSkinDark":  Palette.tenKoyu,
            "avatarHairBlack":  Palette.sacSiyah,
            "avatarHairBrown":  Palette.sacKahve,
            "avatarHairAuburn": Palette.sacKumral,
            "avatarHairBlonde": Palette.sacSari,
            "avatarHairRed":    Palette.sacKizil,
            "avatarOutfitBlue":   Palette.deniz400,
            "avatarOutfitGreen":  Palette.yesim400,
            "avatarOutfitYellow": Palette.hardal300,
            "avatarOutfitOrange": Palette.mercan400,
            "avatarOutfitPurple": Palette.lila400,
            "avatarOutfitRed":    Palette.gul500,
        ]
        /// Yer tutucu avatarın yüz çizgisi ve gözlüğü.
        static let avatarInk = Palette.murekkep900
        /// Yer tutucu avatarın yüzü ve giysisi — ebeveynin seçmediği sabit
        /// parçalar. Hepsi mevcut paletten; yeni ham renk yok.
        static let avatarEyeWhite = Palette.kagit0
        static let avatarIris     = Palette.kahve400
        static let avatarCheek    = Palette.gul300
        static let avatarMouth    = Palette.gul800
        static let avatarTongue   = Palette.gul400
        static let avatarShade    = Palette.murekkep900.opacity(0.14)
        static let avatarHighlight = Palette.kagit0
        static let avatarPants    = Palette.gece300
        static let avatarShoe     = Palette.murekkep700
        static let avatarBag      = Palette.kahve400

        /// Yer tutucu yol arkadaşlarının (B2) renkleri. Gerçek çizim gelince
        /// kullanılmaz.
        static let companionFox         = Palette.mercan400
        static let companionFoxLight    = Palette.kagit50
        static let companionHedgehog    = Palette.kahve400
        static let companionHedgehogFace = Palette.hardal100
        static let companionRabbit      = Palette.kagit50
        static let companionRabbitInner = Palette.gul200
        static let companionOwl         = Palette.murekkep300
        static let companionOwlBelly    = Palette.kagit200
        static let companionBeak        = Palette.hardal400

        /// Yer tutucu sahne arka planlarının tonları (B2), `scene_library.json`
        /// → `placeholderArt.tone` adıyla. Düz renk; gradient yok.
        static let sceneTones: [String: SceneTone] = [
            "forest": SceneTone(sky: Palette.kagit50, far: Palette.yesim100, near: Palette.yesim300,
                                ground: Palette.yesim200, path: Palette.kagit300, accent: Palette.kahve400),
            "meadow": SceneTone(sky: Palette.hardal50, far: Palette.yesim100, near: Palette.cimen400,
                                ground: Palette.yesim100, path: Palette.kagit200, accent: Palette.gul300),
            "garden": SceneTone(sky: Palette.gece600, far: Palette.gece500, near: Palette.gece400,
                                ground: Palette.gece300, path: Palette.gece200, accent: Palette.hardal200),
        ]
    }

    /// Bir yer tutucu sahnenin renkleri: gökyüzü, uzak sıra, yakın sıra, zemin,
    /// patika ve küçük vurgular (gövde, ay, çiçek).
    struct SceneTone {
        let sky: Color
        let far: Color
        let near: Color
        let ground: Color
        let path: Color
        let accent: Color
    }

    // MARK: Okuma temaları — uygulamadaki tek tema anahtarı

    enum ReadTheme: String, CaseIterable, Identifiable {
        case light, cream, sepia, dusk, night
        public var id: String { rawValue }

        var label: String {
            switch self {
            case .light: return "Gündüz"
            case .cream: return "Krem"
            case .sepia: return "Sepya"
            case .dusk:  return "Akşam"
            case .night: return "Gece"
            }
        }
        /// Koyu kâğıt: üstündeki cam ve kontroller koyu tona geçer.
        var isDark: Bool { self == .dusk || self == .night }

        var background: Color {
            switch self {
            case .light: return Palette.kagit0
            case .cream: return Palette.krem100
            case .sepia: return MPColor.readerSepiaBackground
            case .dusk:  return Palette.aksam700
            case .night: return MPColor.readerNightBackground
            }
        }
        var foreground: Color {
            switch self {
            case .light, .cream: return MPColor.readerDayText
            case .sepia: return MPColor.readerSepiaText
            case .dusk:  return Palette.aksam25
            case .night: return MPColor.readerNightText
            }
        }
        var body: Color { foreground }
        var muted: Color {
            switch self {
            case .light, .cream: return MPColor.readerDaySecondary
            case .sepia: return MPColor.readerSepiaSecondary
            case .dusk:  return Palette.aksam200
            case .night: return MPColor.readerNightSecondary
            }
        }
        /// Sesli okumada okunan cümlenin altındaki sıcak fosforlu kalem.
        /// Mürekkep üstünde kalır; okunurluğu bozmaz.
        var readAlong: Color {
            switch self {
            case .light, .cream: return Palette.hardal100
            case .sepia: return Palette.hardal200.opacity(0.55)
            case .dusk, .night: return Palette.hardal400.opacity(0.28)
            }
        }
        /// Yeni kelime ve vurgu rengi: kahraman adı tonu, kâğıda karşı okunur.
        var highlight: Color {
            switch self {
            case .light, .cream: return MPColor.readerDayHeroName
            case .sepia: return MPColor.readerSepiaHeroName
            case .dusk:  return Palette.aksam300
            case .night: return MPColor.readerNightHeroName
            }
        }

        /// Kitap sayfasının kendi yüzeyi.
        ///
        /// Gündüz beyazdır; sıcak kâğıt isteyen okur Krem ya da Sepya'yı
        /// seçebilir. Diğer temalar ve kayıtlı tema tercihleri değişmez.
        /// Baskı kâğıdının tonu okuyucudan bağımsızdır.
        var paper: Color { background }

        /// Cilt payı — sayfanın iç kenarındaki ince gölge.
        /// Sistemdeki derinlik `mpEdge`'tir; bu onun kitaba özgü karşılığı.
        var spine: Color {
            switch self {
            case .light, .cream: return Palette.kagit500.opacity(0.22)
            case .sepia: return Palette.sepya300.opacity(0.22)
            case .dusk:  return Palette.gece800.opacity(0.30)
            case .night: return Palette.gece800.opacity(0.38)
            }
        }
    }

    // MARK: Masal dünyası aksanları

    enum World: String, CaseIterable, Identifiable {
        case krallik, uzay, orman, kahraman, deniz, dinozor
        case peri, korsan, kar, ciftlik, robot, sirk
        case araba

        public var id: String { rawValue }

        var name: String {
            switch self {
            case .krallik:  return "Sihirli Krallık"
            case .uzay:     return "Uzay Macerası"
            case .orman:    return "Orman Macerası"
            case .kahraman: return "Süper Kahraman"
            case .deniz:    return "Deniz Altı"
            case .dinozor:  return "Dinozorlar"
            case .peri:     return "Peri Masalı"
            case .korsan:   return "Korsanlar"
            case .kar:      return "Kar Diyarı"
            case .ciftlik:  return "Çiftlik"
            case .robot:    return "Robotlar"
            case .sirk:     return "Sirk"
            case .araba:    return "Arabalar"
            }
        }
        /// SF Symbol karşılıkları — 05-SWIFTUI-MAPPING.md ile aynı liste.
        var symbol: String {
            switch self {
            case .krallik:  return "building.columns"
            case .uzay:     return "airplane.departure"
            case .orman:    return "tree"
            case .kahraman: return "bolt.fill"
            case .deniz:    return "fish"
            case .dinozor:  return "pawprint"
            case .peri:     return "sparkles"
            case .korsan:   return "sailboat"
            case .kar:      return "snowflake"
            case .ciftlik:  return "leaf"
            case .robot:    return "cpu"
            case .sirk:     return "tent"
            case .araba:    return "car"
            }
        }
        var accent: Color {
            switch self {
            case .krallik:  return Palette.gul400
            case .uzay:     return Palette.gece400
            case .orman:    return Palette.yesim400
            case .kahraman: return Palette.hardal400
            case .deniz:    return Palette.deniz400
            case .dinozor:  return Palette.fosil400
            case .peri:     return Palette.lila400
            case .korsan:   return Palette.kahve400
            case .kar:      return Palette.buz400
            case .ciftlik:  return Palette.cimen400
            case .robot:    return Palette.metal400
            case .sirk:     return Palette.mercan400
            case .araba:    return Palette.mercan400
            }
        }
        var isPremium: Bool {
            switch self {
            case .peri, .korsan, .kar, .ciftlik, .robot, .sirk: return true
            default: return false
            }
        }

        /// İçeriğin mekân etiketlerinden kapak dünyası.
        ///
        /// Etiketlerden türetilir çünkü etiketler içerikte yazılıdır; id listesi
        /// tutmak, her yeni mekânda güncellenmesi gereken ikinci bir kaynak
        /// olurdu. Tanınmayan etiket `nil` döner ve çağıran eski haritaya düşer
        /// — sessizce yanlış bir kapak vermektense bilinen davranışa dönmek.
        static func from(settingTags tags: [String]) -> World? {
            let set = Set(tags)
            // 26 Aralık 2026: dört yeni konu.
            if set.contains("dinosaur")                                  { return .dinozor }
            if set.contains("pirate")                                    { return .korsan }
            if set.contains("car")                                       { return .araba }
            if set.contains("palace")                                    { return .krallik }
            if !set.isDisjoint(with: ["sea", "ocean", "water", "reef"])  { return .deniz }
            if !set.isDisjoint(with: ["mountain", "snow", "peak"])       { return .kar }
            if !set.isDisjoint(with: ["meadow", "festival"])             { return .sirk }
            if !set.isDisjoint(with: ["garden", "orchard", "farm"])      { return .ciftlik }
            if !set.isDisjoint(with: ["forest", "jungle", "woods"])      { return .orman }
            if !set.isDisjoint(with: ["space", "sky", "moon"])           { return .uzay }
            if !set.isDisjoint(with: ["castle", "kingdom"])              { return .krallik }
            return nil
        }
    }

    // MARK: Tipografi

    enum F {
        static let display = "Baloo 2"
        static let body    = "Nunito"

        // Display: Baloo 2 (karar: 7 Kasım 2026, `docs/MARKA.md`)
        static func displayXL() -> Font { .custom(display, size: 34).weight(.bold) }
        static func displayLG() -> Font { .custom(display, size: 28).weight(.bold) }
        static func displayMD() -> Font { .custom(display, size: 28).weight(.bold) }
        static func displaySM() -> Font { .custom(display, size: 21).weight(.semibold) }
        /// StatCard / PlanCard fiyatı gibi ağır (800) display kullanımları
        static func displayHeavy(_ size: CGFloat) -> Font { .custom(display, size: size).weight(.heavy) }
        /// İlk açılışın dev başlığı ("Kahramanı o."; karar: 12 Aralık 2026, Batuhan).
        /// Ölçeğin dışında tek rol; bugün yalnızca "Masal yazılıyor"da (`StoryPreparationView`).
        /// Dynamic Type'la büyür, ekran onu `accessibility1`'de durdurur.
        static func introDisplay(_ compact: Bool = false) -> Font {
            .custom(display, size: compact ? 44 : 54, relativeTo: .largeTitle).weight(.heavy)
        }

        // Body — Nunito
        static func bodyLG(_ w: Font.Weight = .regular) -> Font { .custom(body, size: 17).weight(w) }
        static func bodyMD(_ w: Font.Weight = .regular) -> Font { .custom(body, size: 17).weight(w) }
        static func bodySM(_ w: Font.Weight = .regular) -> Font { .custom(body, size: 15).weight(w) }
        static func labelMD(_ w: Font.Weight = .bold) -> Font { .custom(body, size: 15).weight(w) }
        static func labelSM(_ w: Font.Weight = .bold) -> Font { .custom(body, size: 13).weight(w) }
        static func caption(_ w: Font.Weight = .bold) -> Font { .custom(body, size: 13).weight(w) }

        /// Masal metni. Satır yüksekliği 1.72 → lineSpacing = size * 0.72
        static func read(_ size: CGFloat) -> Font { .custom(body, size: size).weight(.semibold) }
        /// Masal metnindeki ses kelimeleri ("pıt pıt", 21 Ekim 2026): okuma
        /// boyutunun bir tık büyüğü, başlık ailesinin en kalın kesiminde.
        static func sound(_ size: CGFloat) -> Font { .custom(display, size: size * 1.12).weight(.black) }

        /// Glyph (SF Symbol / emoji) boyutu.
        ///
        /// Sistemdeki tek meşru `.system(...)` kullanımı budur: semboller
        /// sistem fontunun metriklerine bağlıdır, Nunito ile
        /// çizilemezler. Bu fonksiyonun amacı `.system`'i yasaklamak değil,
        /// sembol boyutlarının `MP.G` ölçeğinden gelmesini sağlamak.
        static func glyph(_ size: CGFloat, _ w: Font.Weight = .regular) -> Font {
            .system(size: size, weight: w)
        }
    }

    // MARK: Glyph ölçeği

    /// İkon ve emoji boyutları.
    ///
    /// Daha önce merkezi bir ikon ölçeği yoktu: 54 `MPIcon` çağrısı 17 ayrı
    /// boyut kullanıyor. Bu ölçek o boyutları emekliye ayırmak için var;
    /// mevcut çağrıların buraya taşınması görsel bir karar olduğu için
    /// ayrı bir turda yapılmalı (bkz. docs/MagicPaper_Design_System.md).
    enum G {
        static let xs: CGFloat = 12
        static let sm: CGFloat = 14
        static let md: CGFloat = 18
        static let lg: CGFloat = 22   // MPIcon varsayılanı
        static let xl: CGFloat = 26
        static let xxl: CGFloat = 34
        static let hero: CGFloat = 52
        static let display: CGFloat = 64
    }

    /// Display metinlerde tracking -0.01em karşılığı.
    static func tightTracking(_ size: CGFloat) -> CGFloat { -0.01 * size }

    /// Okuma boyutu ayarı
    enum ReadSize: String, CaseIterable, Identifiable {
        case kucuk = "Küçük", normal = "Normal", buyuk = "Büyük", cokBuyuk = "Çok büyük"
        public var id: String { rawValue }
        var points: CGFloat {
            switch self {
            case .kucuk: return 17
            case .normal: return 19
            case .buyuk: return 22
            case .cokBuyuk: return 26
            }
        }
        /// line-height 1.72
        var lineSpacing: CGFloat { points * 0.72 }
        /// Yaşa göre varsayılan (Faz 5; Katzir 2013: küçük okurda büyük yazı).
        /// Ebeveyn boyutu kendisi seçtiyse o kalır (`MPSettingsStore.readSizeChosen`).
        static func standard(forAge age: Int?) -> ReadSize {
            guard let age else { return .normal }
            switch age {
            case ...6: return .cokBuyuk
            case 7...8: return .buyuk
            default: return .normal
            }
        }
        /// Bir üst boyut (en büyükte kendisi): 3-6 yaşın nefes satırları
        /// seçilen boyutun bir üstünde dizilir.
        var larger: ReadSize {
            let all = ReadSize.allCases
            let i = all.firstIndex(of: self) ?? 0
            return all[min(i + 1, all.count - 1)]
        }
    }

    /// Satır aralığı ayarı (karar: 21 Ekim 2026). Masal metninin satır arası
    /// `points × factor`; Normal eski sabit 0.72.
    enum ReadSpacing: String, CaseIterable, Identifiable {
        case normal, rahat, genis
        public var id: String { rawValue }
        var label: String {
            switch self {
            case .normal: return "Normal"
            case .rahat:  return "Rahat"
            case .genis:  return "Geniş"
            }
        }
        var factor: CGFloat {
            switch self {
            case .normal: return 0.18
            case .rahat:  return 0.30
            case .genis:  return 0.42
            }
        }
    }

    // MARK: Boşluk

    enum S {
        static let x1: CGFloat = 4
        static let x2: CGFloat = 8
        static let x3: CGFloat = 12
        static let x4: CGFloat = 16
        static let x5: CGFloat = 20
        static let x6: CGFloat = 24
        static let x7: CGFloat = 32
        static let x8: CGFloat = 40
        static let x9: CGFloat = 48
        static let x10: CGFloat = 64

        static let screenGutter: CGFloat = 20
        static let sectionGap: CGFloat = 28
        static let stackGap: CGFloat = 12
        static let tapMin: CGFloat = 48
        static let tabBarHeight: CGFloat = 76
        static let navBarHeight: CGFloat = 56
    }

    // MARK: Köşe yarıçapı

    enum R {
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 22
        static let xl: CGFloat = 28
        static let xxl: CGFloat = 34
        static let pill: CGFloat = 999

        static let card: CGFloat = 22
        static let button: CGFloat = 20
        static let tile: CGFloat = 22
        static let sheet: CGFloat = 32
        static let input: CGFloat = 16
    }

    // MARK: Derinlik — sert alt kenar, bulanıklık değil

    enum E {
        static let width: CGFloat = 3
        static let widthLG: CGFloat = 4
        /// Beyaz kâğıdın üstündeki beyaz yüzün çevre çizgisi (26 Aralık 2026).
        static let line: CGFloat = 1.5
    }

    // MARK: Hareket

    enum M {
        static let easeOut = Animation.timingCurve(0.2, 0.8, 0.3, 1, duration: 0.18)
        static let press   = Animation.timingCurve(0.2, 0.8, 0.3, 1, duration: 0.11)
        static let base    = Animation.timingCurve(0.2, 0.8, 0.3, 1, duration: 0.26)
        static let slow    = Animation.timingCurve(0.2, 0.8, 0.3, 1, duration: 0.42)
        static let page    = Animation.timingCurve(0.2, 0.8, 0.3, 1, duration: 0.52)
        static let spring  = Animation.spring(response: 0.32, dampingFraction: 0.62)
        /// Okuyucuda resmin sayfadan kalkışı (25 Aralık 2026).
        static let artRise = Animation.spring(response: 0.44, dampingFraction: 0.46)
        /// İlk açılışta çıkartmaların ve Ragi'nin sahneye yaylanarak girişi: biraz
        /// taşar, yerine oturur. Yalnızca `OnboardingView`; Reduce Motion'da çapraz geçiş.
        static let pop     = Animation.spring(response: 0.5, dampingFraction: 0.64)
        /// Jöle: kâğıdın ve Ragi'nin iki kez salınıp oturması (karar: 23 Aralık
        /// 2026, Batuhan; `docs/HAREKET_SETI.md`). Bırakılan düğmede ve kazanılan
        /// şeyin yerine konmasında. Metin satırı, sayfa ve ebeveyn listesi taşımaz.
        static let jelly   = Animation.spring(response: jellyResponse, dampingFraction: jellyDamping)
        static let jellyResponse: Double = 0.4
        static let jellyDamping: Double = 0.4
        /// Ortam hareketi: ana sayfa bulutlarının birkaç noktalık gidip gelişi.
        /// Bir tepki değil, bir dekor; yalnızca Reduce Motion kapalıyken başlar.
        static let ambient = Animation.easeInOut(duration: 14).repeatForever(autoreverses: true)
        /// Sahnedeki Ragi'nin nefes alışı: birkaç noktalık, yavaş, sürekli.
        static let idle = Animation.easeInOut(duration: 2.6).repeatForever(autoreverses: true)
        /// Masal atölyesi: bir cümlenin mürekkeple yazılma süresi, saniye
        /// (karar 16 Ekim 2026). Harf harf ilerler; bir eğri değil, bir tempo.
        static let inkDuration: Double = 2.8
        /// Markanın kalemi (`MPPenWriting`): yavaş başlar, harflerde hızlanır,
        /// son harfte yumuşakça durur. Açılış perdesi ve yükleme yazısı.
        static func pen(_ duration: Double) -> Animation {
            .timingCurve(0.42, 0.05, 0.5, 0.97, duration: duration)
        }

        /// Tepe dünyasının yayları (karar: 23 Aralık 2026, Batuhan). Yalnızca
        /// `DesignSystem/World`, ilk açılış ve masal oluşturma; Reduce Motion'da `base` çapraz geçiş.
        enum Hill {
            /// Tepe tekerlek gibi döner: ağır başlar, hafif taşar, oturur.
            static let roll   = Animation.spring(response: 0.78, dampingFraction: 0.72)
            /// Intro filminin üstüne karşılamanın yükselişi; taşmaz, altındaki film açılmasın.
            static let rise   = Animation.timingCurve(0.5, 0, 0.2, 1, duration: 0.6)
            /// Küçük parçaların jöle oturuşu.
            static let jelly  = Animation.spring(response: 0.4, dampingFraction: 0.4)
            /// Arkadaş çarkının parmaktan sonra oturuşu.
            static let settle = Animation.spring(response: 0.62, dampingFraction: 0.66)
        }

        /// Ragi'nin temposu, saniye (`RagiMotion`). Ağır: Ragi kıpır kıpır değil, sakin.
        enum RagiBeat {
            static let frame: Double = 1.0 / 30
            static let breath: Double = 3.4
            static let sleepBreath: Double = 5.2
            static let head: Double = 5.6
            static let tail: Double = 3.1
            static let read: Double = 4.2
            static let write: Double = 0.8
            static let step: Double = 1.1
            static let blink: Double = 0.16
            static let blinkEvery: Double = 4.4
            static let waveSwing: Double = 0.56
            static let waveLength: Double = 1.7
            static let waveEvery: Double = 11
            static let hop: Double = 0.46
            /// Zıplamadan önceki çömelme ve yere indikten sonraki kuyruk
            /// salınımı (Faz 13: hazırlık ve takip).
            static let anticipate: Double = 0.14
            static let settle: Double = 0.7
            /// Masal sonunda kazanılanların arası ve geceye kararış.
            static let reveal: Double = 0.34
            static let nightFade: Double = 0.9
            /// Masal sonundaki kâğıt patlamasının ömrü.
            static let burst: Double = 2.4
            /// Kutlama ve dokunma tepkisi oynarken kare aralığı; sakin Ragi `frame`'de kalır.
            static let fluid: Double = 1.0 / 60
            /// Dokunma tepkileri: havada kalma ve gıdıklanma süresi.
            static let leapAir: Double = 0.56
            static let flipAir: Double = 0.64
            static let tickle: Double = 0.9
        }

        /// Harf harf gelen başlık (`MPPopText`), saniye.
        enum SealBeat {
            static let letterGap: Double = 0.026
        }

        // Yapışan çıkartma, iğne ve açılan kapak (`MPBigMotion`), saniye.

        /// Çıkartma albüme yapışır.
        enum StickBeat {
            static let start: Double = 0.35
            static let hit: Double = 0.75
            static let shine: Double = 1.0
            static let total: Double = 1.7
        }

        /// Haritada yeni yer: yol çizilir, iğne saplanır, yer renklenir.
        enum PinBeat {
            static let start: Double = 0.3
            static let drop: Double = 0.85
            static let hit: Double = 1.1
            static let fade: Double = 1.7
            static let total: Double = 2.1
        }

        /// Kapağın açılışı; akşam daha yavaş. `hold` anın payı: büyüyen
        /// geçiş bitene kadar kapak kapalı bekler.
        enum CoverOpenBeat {
            static let hold: Double = 0.3
            static let day: Double = 1.15
            static let evening: Double = 1.9
        }

        /// Bırakılan sayfanın kalan yolu; az kaldıysa kısa sürer.
        static func pageFinish(from progress: Double) -> Animation {
            .timingCurve(0.2, 0.8, 0.3, 1, duration: 0.14 + 0.3 * (1 - min(max(progress, 0), 1)))
        }

        // Küçük anlar (`MPMoment`, 2. aşama), saniye. Hiçbiri 1,5 sn'yi geçmez.

        /// Seçilen karonun damgası; dokunuşun eylemi `hit` anında gelir.
        enum StampBeat {
            static let rise: Double = 0.09
            static let hit: Double = 0.18
            static let total: Double = 0.9
        }
        /// Alt çubukta seçilen simgenin zıplaması; `height` punto.
        enum HopBeat {
            static let crouch: Double = 0.08
            static let land: Double = 0.36
            static let total: Double = 0.85
            static let height: Double = 7
        }
        /// Seçim yastığının uzayarak kayması.
        enum StretchBeat {
            static let slide: Double = 0.24
            static let total: Double = 0.8
        }
        /// Kazanılmış armanın bir turu; `height` punto.
        enum SpinBeat {
            static let turn: Double = 0.7
            static let total: Double = 1.3
            static let height: Double = 10
        }
        /// Dolapta giyilen parçanın inişi ve kahramanın sevinci (`HeroDressMotion`).
        enum DressBeat {
            static let crouch: Double = 0.1
            static let hit: Double = 0.36
            static let jump: Double = 0.5
            static let land: Double = 0.86
            static let total: Double = 1.4
        }
        /// Öğelerin sırayla gelişi: ilk öğeler tek tek, gerisi birlikte.
        enum ArrivalBeat {
            static let start: Double = 0.05
            static let gap: Double = 0.06
            static let lastStep = 8
            /// Bu süreden sonra beliren öğe (kaydırınca gelen) artık oynamaz.
            static let window: Double = 1
            static func delay(_ index: Int) -> Double { start + Double(min(max(index, 0), lastStep)) * gap }
        }
        static let bellRing: Double = 1.2
        static let cardSettle: Double = 0.9
        /// Kalemin bir kelimenin altını çizmesi.
        static let underline: Double = 0.45

        // Diğer ekranların anları (`MPScenes`, 4. aşama), saniye.

        /// Seçilen yüzün çömelip zıplaması; `height` punto.
        enum FaceBeat {
            static let crouch: Double = 0.1
            static let land: Double = 0.46
            static let total: Double = 1.1
            static let height: Double = 22
        }
        /// "Kim okuyor?": seçilen yüz zıplar, ana sayfadaki yerine uçar, orada solar.
        enum PickBeat {
            static let leave: Double = 0.3
            static let settle: Double = 0.34
            static let fade: Double = 0.24
        }
        /// Madalyona yukarıdan düşen harf.
        enum DropBeat {
            static let hit: Double = 0.2
            static let total: Double = 0.85
            static let height: Double = 40
        }
        /// Menü simgelerinin sırayla kıpırdaması, satırlar yerleşince.
        static func menuIcon(_ index: Int) -> Double { 0.5 + Double(index) * 0.09 }
        /// Kitaplığın boyanması: kova tepeden fırlar, yıldız `hit` anında içine düşer,
        /// kova eğilip kitapların üstünden soldan sağa dökerek geçer, tepenin ardına iner.
        enum PaintBeat {
            static let hit: Double = 0.55
            static let tip: Double = 0.62
            static let pour: Double = 0.78
            static let pourEnd: Double = 1.6
            static let gone: Double = 2.0
            static let total: Double = 2.4
            /// Seçilen rengin göğe yayılması.
            static let sky: Double = 0.45
        }
        static let skySpread = Animation.easeInOut(duration: PaintBeat.sky)
        /// Rozet avuca gelir: öne sıçrar, iki tur dönüp durur (sn).
        enum BadgeCardBeat {
            static let land: Double = 0.54
            static let spin: Double = 1.2
        }
        /// Yıldız katlarının birleşmesi (sn).
        enum BadgeSkyBeat {
            static let draw: Double = 0.45
            static let drawFor: Double = 1.5
            static let land: Double = 1.95
        }
        /// Serim: onay basılır, çizgi uzar, kilit açılıp düşer, Oku düğmesi gelir.
        enum LockBeat {
            static let check: Double = 0.25
            static let line: Double = 0.45
            static let lineEnd: Double = 0.95
            static let open: Double = 1.0
            static let fall: Double = 1.2
            static let button: Double = 1.4
            static let total: Double = 2.3
        }
        /// Okuyucudan dönünce ayraç iner ve sallanır, çizgi okunan yere uzar.
        enum RibbonBeat {
            static let drop: Double = 0.15
            static let line: Double = 0.35
            static let lineEnd: Double = 0.85
            static let total: Double = 1.5
        }
        /// İlk kitabın boş kitaplığa konması.
        enum FirstBookBeat {
            static let start: Double = 0.35
            static let hit: Double = 1.0
            static let ragi: Double = 1.1
            static let total: Double = 1.9
        }
        /// İthaf sayfasının kalemi: açılış sözü, ithaf, tarih.
        enum DedicationBeat {
            static let start: Double = 0.3
            static let opening: Double = 1.2
            static let gap: Double = 0.1
            static let line: Double = 1.4
        }
        /// "Kim okuyor?"da seçilen yüzün ana sayfaya varışı.
        static let faceFlight = 0.6
        /// Profili düzenle (`ProfileEditMotion`), saniye: tuval çevrilir, arkadaş
        /// tepeyle gelir, resim Profil'deki yerine uçar, ev boyanır ve büyür.
        enum ProfileBeat {
            static let flip: Double = 0.42
            static let flipTotal: Double = 1.1
            static let friendMove: Double = 0.5
            static let lift: Double = 0.1
            static let land: Double = 0.72
            static let flightTotal: Double = 1.3
            static let paint: Double = 0.75
            static let grow: Double = 1.1
            /// Kaydedince evin sevinci; sayfa bundan sonra kapanır.
            static let cheer: Double = 0.7
        }
        /// Akşam sırasında gökyüzünün koyulaşması ve ayın doğuşu.
        static let nightRise = Animation.easeInOut(duration: 1.2)
        /// Masal türü karosu: resim derinleşir, sayfa bu anda açılır.
        static let modeOpen: Double = 0.3
        /// Ana sayfada konuğun balonu bu kadar durur, sn.
        static let guestTalk: Double = 7
        /// Tepe sayfasında dokunulan şeyin balonu, sn.
        static let sceneTalk: Double = 4.6
        /// Masallar'ın rafları (29 Aralık 2026): işarete dokunuş, işaretten çıkan kitap,
        /// raftan masalın tepesine uçan kitap. Saniye; `arc` 282'lik tasarımda.
        enum ShelfBeat {
            static let mark: Double = 2.7
            static let wait: Double = 0.25
            static let pickFlight = Animation.easeInOut(duration: 0.55).delay(0.25)
            static let flight: Double = 0.6
            static let flightNight: Double = 0.82
            /// Hedefini bulamayan kitap bu kadar bekler, sonra yerinde belirir.
            static let lost: Double = 1.6
            static let arc: Double = 60
        }
        /// Profil'deki kapının kilidi sallanır, sonra kapı büyür; sn.
        static let doorRattle: Double = 0.7
        static let doorWait: Double = 0.3
        /// Masal ailem'e yeni gelenin sıraya girişi, sn.
        static let joinTotal: Double = 1.4
        /// Kelime ağacının sallanışı, sn.
        static let treeShake: Double = 1.6
        /// Açık sayfa uyku vaktini bu aralıkla yoklar, sn.
        static let nightCheck: Double = 30

        static let sink: CGFloat = 2
        static let scale: CGFloat = 0.96
        /// Yerinden kıpırdamayan basmanın sönme oranı (`MPPressStyle.highlight`).
        static let pressDim: Double = 0.62
    }

    // MARK: Gölgeler

    struct ShadowSpec {
        let color: Color, radius: CGFloat, x: CGFloat, y: CGFloat
    }

    enum Sh {
        static let soft    = ShadowSpec(color: Palette.murekkep900.opacity(0.05), radius: 3,  x: 0, y: 2)
        static let card    = ShadowSpec(color: Palette.murekkep900.opacity(0.06), radius: 7,  x: 0, y: 4)
        static let lifted  = ShadowSpec(color: Palette.murekkep900.opacity(0.10), radius: 13, x: 0, y: 10)
        static let sheet   = ShadowSpec(color: Palette.murekkep900.opacity(0.16), radius: 17, x: 0, y: -8)
        static let brand   = ShadowSpec(color: Palette.mor500.opacity(0.22),      radius: 9,  x: 0, y: 6)

        /// Tek başına duran görsel: logo, boş durum illüstrasyonu.
        /// Kart gölgesinden ayrıdır — kartın derinliği `mpEdge`'ten gelir,
        /// burada kenarı olmayan bir görseli zeminden ayırmak gerekir.
        static let art     = ShadowSpec(color: Palette.murekkep900.opacity(0.12), radius: 9,  x: 0, y: 8)

        /// Anahtar/topuz gibi küçük hareketli parçalar.
        static let knob    = ShadowSpec(color: Palette.murekkep900.opacity(0.20), radius: 1.5, x: 0, y: 1)
    }

    // MARK: Cam

    /// Liquid Glass (iOS 26+). Yalnızca içeriğin üstünde yüzen gezinme
    /// kontrollerinde: alt sekme çubuğu ve okuyucu kontrolleri
    /// (`ReaderChrome`) (CLAUDE.md, Derinlik).
    /// Yüzey `mpGlassSurface(in:)` ile kurulur; bileşenler satır içi cam kurmaz.
    enum Glass {
        /// Yüzen gezinme kontrolü. Etkileşimli değil: dokununca cam esnemez,
        /// zıplamaz (karar: 15 Ekim 2026). Ton hafif; okunurluğu altındaki
        /// kaydırma kenarı efekti taşır
        /// (`mpFloatingBar`), cam kâğıda dönüşmez.
        @available(iOS 26.0, *)
        static var bar: SwiftUI.Glass { .regular.tint(C.surfaceCard.opacity(0.25)) }

        /// Gece kâğıdının üstünde: cam koyu zeminde kendi koyu tonuna döner, sekme adları
        /// okunmaz olurdu (29 Aralık 2026). Tonu iOS 26 öncesi yüzeyinki kadar.
        @available(iOS 26.0, *)
        static var barAtNight: SwiftUI.Glass { .regular.tint(fallbackFill) }

        /// Yüzen eylem dairesi (Masal yaz): marka renginde tonlu ve
        /// etkileşimli; dokununca sistem camı gibi esner (karar: 21 Ekim 2026,
        /// yalnızca bu daire; çubuk esnemez).
        @available(iOS 26.0, *)
        static var action: SwiftUI.Glass { .regular.tint(C.brand).interactive() }

        /// iOS 26 öncesi yüzeyin dolgusu (malzemenin üstünde) ve kenarı.
        static let fallbackFill = C.surfaceCard.opacity(0.72)
        static let fallbackEdge = C.edgeGlass
    }

    // MARK: Görsel üstü karartma

    /// İllüstrasyonun üstüne metin binen tek yer için karartma.
    ///
    /// Design law'daki gradient istisnası buna dayanır: arayüz yüzeyi değil,
    /// resmin içinde metni okunur kılan bir malzeme. Yalnızca `MPArtHero`
    /// kullanır. `peak` değiştirilirse `StoryArtKitTests`'teki kontrast testi
    /// yeniden koşmalı — `textOnArt` beyaz bir resim üstünde bile 4.5:1 kalmalı.
    ///
    /// Karartma kadrajın bir oranına değil metin bloğuna bağlıdır: metin
    /// Dynamic Type ile uzadıkça tam koyu bölge de uzar, metin hiçbir boyutta
    /// resmin açık kısmına taşmaz.
    enum Scrim {
        static let ink  = Palette.gece800
        static let peak: Double = 0.78
        /// Metnin üstünde karartmanın sıfırdan tam koyuya çıktığı mesafe.
        static let featherHeight: CGFloat = S.x10

        /// En koyu nokta — metin bloğunun dibi.
        static var solid: Color { ink.opacity(peak) }
        /// Metnin ilk satırının arkası: resim hâlâ görünür, beyaz yazı okunur.
        static var mid: Color { ink.opacity(peak * 0.5) }
        /// Metnin üstündeki geçiş — saydamdan `mid`'e.
        static var feather: LinearGradient {
            LinearGradient(colors: [ink.opacity(0), mid], startPoint: .top, endPoint: .bottom)
        }
        /// Metnin arkası — `mid`'den `solid`'e. Düz koyu blok değil: boyalı
        /// sahne altta da seçilsin (Günlük vitrini, 14 Ekim onayı; 23 Ekim 2026).
        static var body: LinearGradient {
            LinearGradient(colors: [mid, solid], startPoint: .top, endPoint: .bottom)
        }
    }
}

// MARK: - Sistemin imzası: sert alt kenar

extension View {
    /// CSS'teki `border-bottom: Npx solid <edge>` karşılığı.
    /// Derinlik bu modifier'dan gelir — gölge ile taklit edilmemeli.
    func mpEdge(fill: Color, edge: Color, radius: CGFloat, width: CGFloat = MP.E.width) -> some View {
        // Sistemin imzası (Design law, Derinlik): sert alt kenar, gölge yok.
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background {
            ZStack {
                shape.fill(edge).offset(y: width)
                shape.fill(fill)
            }
        }
    }

    func mpShadow(_ s: MP.ShadowSpec) -> some View {
        self.shadow(color: s.color, radius: s.radius, x: s.x, y: s.y)
    }

    /// Display metinlerin varsayılan sıkı harf aralığı.
    func mpTightTracking(_ size: CGFloat) -> some View {
        self.tracking(MP.tightTracking(size))
    }
}

// MARK: - Basma davranışı (tüm sistemde aynı)

/// Basma davranışı — sistemdeki tek kaynak.
///
/// Üç his var:
/// - `onEdge`: birincil düğme. Yüzü, yerinde duran sert kenarın üstüne iner.
/// - `sink`: öğe kendi alt kenarının üzerine çöker. 2px aşağı, 0.985 ölçek,
///   biraz koyulaşma. Kenarı (`mpEdge`) olan kartlar içindir.
/// - `highlight`: yerinden kıpırdamaz, yalnızca söner. Liste satırları,
///   sekmeler ve metin bağlantıları içindir. Bunlar hareket ettiğinde
///   satırlar birbirine çarpıyormuş gibi durur.
///
/// "Hareketi Azalt" açıkken `sink` da yerinden kıpırdamaz ve söner. Önceden
/// hiç tepki vermiyordu, yani basıldığını gösteren bir işaret kalmıyordu.
struct MPPressStyle: ButtonStyle {
    enum Feel: Equatable { case onEdge(Color), sink, sinkFlat, highlight }

    var feel: Feel = .sink
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(_ feel: Feel = .sink) { self.feel = feel }

    /// Eski çağrı biçimi: `scales: false` ölçeksiz çökme.
    init(scales: Bool) { self.feel = scales ? .sink : .sinkFlat }

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let moves = feel != .highlight && !reduceMotion
        let held = pressed && moves
        let dims = pressed && !moves
        let edge: Color? = if case .onEdge(let color) = feel { color } else { nil }
        // Basınca kendi alt kenarına çöker (kısa eğri), bırakınca yaylanarak
        // geri gelir (tek spring): "dokundum" hissi yalnızca küçülmeden gelmez.
        // Bırakınca jöle eğrisi (23 Aralık 2026): kâğıt düğme bir kez salınır.
        return configuration.label
            .scaleEffect(held && feel == .sink ? MP.M.scale : 1)
            .scaleEffect(x: held && edge != nil ? 1.012 : 1, y: held && edge != nil ? 0.97 : 1, anchor: .bottom)
            .offset(y: held ? (edge == nil ? MP.M.sink : MP.E.widthLG) : 0)
            .brightness(held ? -0.03 : 0)
            .opacity(dims ? MP.M.pressDim : 1)
            .animation(pressed ? MP.M.press : (moves ? MP.M.jelly : MP.M.easeOut), value: pressed)
            // Kenar kaymanın dışında: yüz iner, kenar yerinde kalır.
            .background { if let edge { Capsule().fill(edge).offset(y: MP.E.widthLG) } }
    }
}
