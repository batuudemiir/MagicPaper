/// Oyunların bütün sözleri. Kaydı olan söz kayıttan, olmayan cihazın masal sesinden okunur;
/// liste ve dosya adları `docs/SESLENDIRME.md`'de, testte karşılaştırılır.
enum StoryGameCopy {
    private static func line(_ key: String, _ text: String) -> MPVoiceLine { MPVoiceLine(key: "oyun_" + key, text: text) }

    static let cardTitle = "Sıra sende"

    static func cardDetail(_ game: StoryGame) -> String {
        switch game {
        case .sign: "İşareti sen tamamla"
        case .drop: "Damlayı sen bekle"
        default: "Masalı sen anlat"
        }
    }

    // Yol işareti
    static let signLine = line("isaret_cizgili", "Önce çizgili tahta. Soldaki yuvaya koy.")
    static let signArrow = line("isaret_ok", "Şimdi ok uçlu tahta.")
    static let signTurn = line("isaret_cevir", "Ok ters bakıyor. Dokun, çevir.")
    static let signDone = line("isaret_bitti", "Ok bu yanı gösteriyor!")

    // Damla
    static let dropStart = line("damla_basla", "Parmağını taşın üstünde tut, damlayı bekleyelim.")
    static let dropSeen = line("damla_goruldu", "Bak, uçta bir damla var.")
    static let dropPaused = line("damla_durdu", "Damla bizi bekliyor. Taşa geri dönelim.")
    static let dropFell = [line("damla_pit_1", "Pıt!"),
                           line("damla_pit_2", "Pıt! Topraktan bir şey çıktı."),
                           line("damla_pit_3", "Pıt! Çiçek açtı.")]

    // Kâğıt sahne
    static let stagePlace = line("sahne_nerede", "Masal nerede geçsin?")
    static let stageWho = line("sahne_kim", "Masalda kim var?")
    static let stageQuestions = [line("sahne_once", "Önce ne oldu?"),
                                 line("sahne_sonra", "Sonra ne yaptılar?"),
                                 line("sahne_son", "Masal nasıl bitti?")]
    static let stageDone = line("sahne_bitti", "Bu masalı sen kurdun.")
    static let stageHint = "Yüksek sesle anlat, hazır olunca dokun."

    // Yorganı ört: gecede ses yok, yalnızca yazı.
    static let nightBlanket = "Üstünü örter misin?"
    static let nightLamp = "Feneri de söndürelim."

    static let allLines = [signLine, signArrow, signTurn, signDone, dropStart, dropSeen, dropPaused] + dropFell
        + [stagePlace, stageWho] + stageQuestions + [stageDone]
}
