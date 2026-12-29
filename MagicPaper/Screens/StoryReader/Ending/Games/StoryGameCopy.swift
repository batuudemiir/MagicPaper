/// Oyunların bütün sözleri. Kaydı olan söz kayıttan, olmayan cihazın masal sesinden okunur;
/// liste ve dosya adları `docs/SESLENDIRME.md`'de, testte karşılaştırılır.
enum StoryGameCopy {
    private static func line(_ key: String, _ text: String) -> MPVoiceLine { MPVoiceLine(key: "oyun_" + key, text: text) }

    static let cardTitle = "Sıra sende"

    static func cardDetail(_ game: StoryGame) -> String {
        switch game {
        case .sign: "İşareti sen tamamla"
        case .drop: "Damlayı sen bekle"
        case .twoSides: "Bir de öbür yana geç"
        case .steps: "Taşlara sen bas"
        case .retrace: "Dönüş yolunu sen bul"
        case .bells: "Zilleri sen çal"
        case .shadow: "Gölgeyi sen büyüt"
        case .butterfly: "Kelebeği sen boya"
        case .sharing: "Böğürtlenleri sen paylaştır"
        case .order: "Resimleri sen sırala"
        case .syllables: "Heceleri sen diz"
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

    // İki yandan bak
    static let sidesStart = line("yan_basla", "Dalın altında bir şey var. Çevir de bakalım.")
    static let sidesLeft = line("yan_ince", "Buradan ince bir uç görünüyor.")
    static let sidesRight = line("yan_kivrik", "Buradan yuvarlak bir kıvrım görünüyor.")
    static let sidesPair = line("yan_birlestir", "İki resmi yan yana getirsek?")
    static let sidesDone = line("yan_bitti", "İkisi de aynı yaprakmış!")

    // Adım adım
    static let stepsStart = line("adim_basla", "İleride bir ağaç var. Hangi taşa basayım?")
    static let stepsTook = [line("adim_kucuk", "Küçük adım. Bu da oldu."),
                            line("adim_orta", "Orta adım. Sırada ne var?"),
                            line("adim_uzun", "Hoop! Uzun adım.")]
    /// Üç, dört, beş, altı, yedi adımda.
    static let stepsDone = [line("adim_bitti_3", "Üç adımda geldim."),
                            line("adim_bitti_4", "Dört adımda geldim."),
                            line("adim_bitti_5", "Beş adımda geldim."),
                            line("adim_bitti_6", "Altı adımda geldim."),
                            line("adim_bitti_7", "Yedi adımda geldim.")]

    // Geldiğin yol
    static let wayStart = line("yol_basla", "Benimle yürür müsün? İlk işarete dokun.")
    static let wayRoot = line("yol_kok", "Çatallı bir kök. İki koluna bak.")
    static let wayStone = line("yol_tas", "Yuvarlak bir taş.")
    static let wayNest = line("yol_yuva", "Boş bir kuş yuvası.")
    static let wayLost = line("yol_mendil", "Aa, mendilim yok! Yolda düşmüş olmalı.")
    static let wayFork = line("yol_ayrim", "İki yol var. Gelirken hangisini gördük?")
    static let wayAgain = line("yol_ayrim_2", "Yine iki yol var. Hangisi tanıdık?")
    static let wayRight = line("yol_evet", "Evet, buradan geçtik.")
    static let wayOther = line("yol_oteki", "Burayı görmedik. Geri dönelim.")
    static let wayDone = line("yol_bitti", "Mendilim burada! Yolu sen buldun.")

    // Zil ezgisi
    static let bellsStart = line("zil_dinle", "Bu benim ezgim. Önce dinle.")
    static let bellsTurn = line("zil_sira", "Sıra sende.")
    static let bellsNext = [line("zil_uc", "Aynısı oldu! Şimdi üç ses var."),
                            line("zil_dort", "Bu da oldu! Sıradaki biraz daha uzun.")]
    static let bellsAgain = line("zil_tekrar", "Bir daha çalayım, dinle.")
    static let bellsOwn = line("zil_kendi", "Dört sesi de aklında tuttun. Şimdi sen uydur, ben dinleyeyim.")
    static let bellsEcho = line("zil_ben", "Dur, bunu ben de çalayım!")
    static let bellsDone = line("zil_bitti", "Senin ezgin bu! Dilime takıldı.")

    // Duvardaki gölge
    static let shadowBig = line("golge_buyut", "Feneri yaklaştır, gölge çizgiyi doldursun.")
    static let shadowSmall = line("golge_kucult", "Feneri uzaklaştır, gölge çizgiye sığsın.")
    static let shadowIsBig = line("golge_buyudu", "Kocaman oldu! Fener çok yakın.")
    static let shadowIsSmall = line("golge_kuculdu", "Minicik oldu! Fener uzakta kaldı.")
    static let shadowDone = line("golge_bitti", "Fener yakınsa gölge kocaman, uzaksa minicik.")

    // Kelebeğin kanadı
    static let wingStart = line("kelebek_basla", "Bir kanadı boya, öbürünü kâğıt yapsın.")
    static let wingSame = line("kelebek_ayni", "İki kanat aynı oldu!")
    static let wingFlies = line("kelebek_ucuyor", "Uçuyor!")
    static let wingDone = line("kelebek_bitti", "Başıma kondu! Hiç kıpırdamıyorum.")

    // Böğürtlen sofrası
    static let shareStart = line("sofra_basla", "Altı böğürtlen topladım. Hepimize eşit olsun.")
    /// Tabağa konan böğürtlenin sırası, birden altıya.
    static let counts = [line("sayi_1", "Bir tane."), line("sayi_2", "İki tane."), line("sayi_3", "Üç tane."),
                         line("sayi_4", "Dört tane."), line("sayi_5", "Beş tane."), line("sayi_6", "Altı tane.")]
    static let shareUneven = line("sofra_esit_degil", "Eşit olmadı. En az kimde var?")
    static let shareTwoEach = line("sofra_ikiser", "Herkese iki tane düştü. Afiyet olsun!")
    static let shareGuest = line("sofra_misafir", "Bir arkadaş daha geldi! Dört böğürtlen kaldı.")
    static let shareOneEach = line("sofra_birer", "Herkese bir tane düştü. Afiyet olsun!")
    static let shareDone = line("sofra_bitti", "Kâsede hiç kalmadı!")

    // Önce ne oldu?
    static let orderStart = line("sira_basla", "Resimler karışmış. Önce hangisi oldu?")
    static let orderThen = line("sira_sonra", "Peki sonra?")
    static let orderLast = line("sira_son", "Ya en sonunda?")
    static let orderMixed = line("sira_karisti", "Sıra karıştı. İnen resimleri yeniden as.")
    static let orderDone = line("sira_bitti", "Masalı baştan sona dizdin.")

    // Heceden köprü
    static let bridgeStart = line("hece_basla", "Heceleri sırayla suya koy, üstünden geçeyim.")
    static let bridgeOther = line("hece_oteki", "Kelimeye bak. Sırada hangi hece var?")
    static let bridgeCross = line("hece_gec", "Geçiyorum!")
    static let bridgeNext = line("hece_yeni", "Bir su daha var. Bu kelimeyle geçelim.")
    static let bridgeDone = line("hece_bitti", "Kelimenin üstünden yürüdüm!")

    /// Masalın kendi cümlesi ve kelimesi; kaydı olmaz, cihazın sesi okur.
    static func fromStory(_ sentence: String) -> MPVoiceLine { line("masaldan", sentence) }
    static func spoken(_ word: String) -> MPVoiceLine { line("kelime", word) }

    // Uykuda ses yok, yalnızca yazı.
    static let nightStars = "Beş yıldız uyumamış. Dokun, uyusunlar."
    static let nightStarsDone = "Beş yıldız da uyudu."
    static let nightBlanket = "Üstünü örter misin?"
    static let nightLamp = "Feneri de söndürelim."

    static let allLines: [MPVoiceLine] = {
        var lines = [signLine, signArrow, signTurn, signDone, dropStart, dropSeen, dropPaused] + dropFell
        lines += [stagePlace, stageWho] + stageQuestions + [stageDone]
        lines += [sidesStart, sidesLeft, sidesRight, sidesPair, sidesDone]
        lines += [stepsStart] + stepsTook + stepsDone
        lines += [wayStart, wayRoot, wayStone, wayNest, wayLost, wayFork, wayAgain, wayRight, wayOther, wayDone]
        lines += [bellsStart, bellsTurn] + bellsNext + [bellsAgain, bellsOwn, bellsEcho, bellsDone]
        lines += [shadowBig, shadowSmall, shadowIsBig, shadowIsSmall, shadowDone]
        lines += [wingStart, wingSame, wingFlies, wingDone]
        lines += [shareStart] + counts + [shareUneven, shareTwoEach, shareGuest, shareOneEach, shareDone]
        lines += [orderStart, orderThen, orderLast, orderMixed, orderDone]
        lines += [bridgeStart, bridgeOther, bridgeCross, bridgeNext, bridgeDone]
        return lines
    }()
}
