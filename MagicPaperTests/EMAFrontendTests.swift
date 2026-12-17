import XCTest
@testable import MagicPaper

/// EMA Lightning metin tarafı, `Tools/ema-tts/reference_infer.py` çıktısıyla
/// karşılaştırılır (değerler 17 Aralık 2026'da Python referansından alındı).
final class EMAFrontendTests: XCTestCase {
    func testAlphabetMatchesReference() {
        XCTAssertEqual(EMAFrontend.alphabet("“Ay dede, sen de uyuyor musun?” diye fısıldadı… İyi geceler, IŞIK!"), "\"ay dede, sen de uyuyor musun?\" diye fısıldadı... iyi geceler, ışık!")
        XCTAssertEqual(EMAFrontend.alphabet("Café’de naïve Âlim — “süper”"), "cafe'de naive alim - \"süper\"")
        XCTAssertEqual(EMAFrontend.alphabet("Zıpzıp kulaklarını oynattı."), "zıpzıp kulaklarını oynattı.")
    }

    func testNumbersAreSpelledOut() {
        XCTAssertEqual(TurkishNumbers.spellOut("3 kitap"), "üç kitap")
        XCTAssertEqual(TurkishNumbers.spellOut("%50 indirim"), "yüzde elli indirim")
        XCTAssertEqual(TurkishNumbers.spellOut("Saat 14:30"), "Saat on dört otuz")
        XCTAssertEqual(TurkishNumbers.spellOut("1.250 yıldız"), "bin iki yüz elli yıldız")
        XCTAssertEqual(TurkishNumbers.spellOut("2,5 elma"), "iki virgül beş elma")
        XCTAssertEqual(TurkishNumbers.words(2026), "iki bin yirmi altı")
        XCTAssertEqual(TurkishNumbers.words(0), "sıfır")
    }

    func testChunkMatchesReference() {
        let text = "yeliz o akşam pencereden dışarı baktı. gökyüzünde kocaman, yuvarlak bir ay vardı. ay dede, sen de uyuyor musun diye fısıldadı. zıpzıp kulaklarını oynattı. çok hafifçe, usul usul gülümsedi. ikisi birlikte üç yıldız saydılar, bir iki üç"
        XCTAssertEqual(EMAFrontend.chunk(text, speed: 0.8), [
            .init(text: "yeliz o akşam pencereden dışarı baktı. gökyüzünde kocaman, yuvarlak bir ay vardı. ay dede, sen de uyuyor musun diye fısıldadı.", pause: 0.25),
            .init(text: "zıpzıp kulaklarını oynattı. çok hafifçe, usul usul gülümsedi. ikisi birlikte üç yıldız saydılar, bir iki üç.", pause: 0.0),
        ])
    }

    func testPlanMatchesReference() {
        let piece = "yeliz o akşam pencereden dışarı baktı."
        XCTAssertEqual(EMAFrontend.ids(for: piece), [41, 21, 28, 25, 42, 2, 31, 2, 17, 27, 48, 17, 29, 2, 32, 21, 30, 19, 21, 34, 21, 20, 21, 30, 2, 20, 47, 48, 17, 34, 47, 2, 18, 17, 27, 36, 47, 12])
        let (cw, wstart) = EMAFrontend.words(piece)
        XCTAssertEqual(cw, [0, 0, 0, 0, 0, 0, 1, 1, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 4, 5, 5, 5, 5, 5, 5])
        XCTAssertEqual(wstart, [0, 0, 0, 0, 0, 0, 6, 6, 8, 8, 8, 8, 8, 8, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 25, 25, 25, 25, 25, 25, 25, 32, 32, 32, 32, 32, 32])
        let dur: [Float] = [1.3639984130859375, 1.3277795314788818, 1.3579611778259277, 1.374044418334961, 1.3583059310913086, 1.406867265701294, 1.3578896522521973, 1.3351950645446777, 1.5501823425292969, 1.462578296661377, 1.4578311443328857, 1.4534449577331543, 1.4824738502502441, 1.4774785041809082, 1.3687233924865723, 1.390120506286621, 1.3876843452453613, 1.376819372177124, 1.385066032409668, 1.4036304950714111, 1.4239764213562012, 1.4074110984802246, 1.383164405822754, 1.3480429649353027, 1.3444204330444336, 1.2215030193328857, 1.2483582496643066, 1.2390730381011963, 1.2467291355133057, 1.2326805591583252, 1.2205657958984375, 1.2523324489593506, 2.0647361278533936, 2.006913900375366, 2.0323092937469482, 1.9994490146636963, 2.0655276775360107, 2.017005443572998]
        let plan = EMAFrontend.plan(cw: cw, wstart: wstart, dur: dur, speed: 0.8)
        XCTAssertEqual(plan.frames, 69)
        XCTAssertEqual(plan.fw, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5])
        let cg: [Float] = [0.4996967911720276, 1.4858217239379883, 2.4697346687316895, 3.470597267150879, 4.471585273742676, 5.484598159790039, 6.504213333129883, 7.504213333129883, 8.52347469329834, 9.540842056274414, 10.527023315429688, 11.51012134552002, 12.501541137695312, 13.501075744628906, 14.49464225769043, 15.491657257080078, 16.495525360107422, 17.494586944580078, 18.492700576782227, 19.500505447387695, 20.52237319946289, 21.545604705810547, 22.55408477783203, 23.541114807128906, 24.514141082763672, 25.493608474731445, 26.491676330566406, 27.496843338012695, 28.501354217529297, 29.50328254699707, 30.49463653564453, 31.49393081665039, 32.50830841064453, 33.51068878173828, 34.505088806152344, 35.49764633178711, 36.498382568359375, 37.503440856933594]
        let fg: [Float] = [0.0, 0.6000000238418579, 1.2000000476837158, 1.8000000715255737, 2.4000000953674316, 3.0, 3.6000001430511475, 4.199999809265137, 4.800000190734863, 5.399999618530273, 6.0, 6.666666507720947, 7.333333492279053, 8.0, 8.545454978942871, 9.090909004211426, 9.636363983154297, 10.181818008422852, 10.727272987365723, 11.272727966308594, 11.818181991577148, 12.363636016845703, 12.909090995788574, 13.454545974731445, 14.0, 14.578947067260742, 15.1578950881958, 15.736842155456543, 16.3157901763916, 16.894737243652344, 17.473684310913086, 18.052631378173828, 18.63157844543457, 19.210525512695312, 19.789474487304688, 20.36842155456543, 20.947368621826172, 21.526315689086914, 22.105262756347656, 22.68421173095703, 23.26315689086914, 23.842105865478516, 24.421052932739258, 25.0, 25.636363983154297, 26.272727966308594, 26.90909194946289, 27.545454025268555, 28.18181800842285, 28.81818199157715, 29.454545974731445, 30.09090805053711, 30.727272033691406, 31.363636016845703, 32.0, 32.400001525878906, 32.79999923706055, 33.20000076293945, 33.599998474121094, 34.0, 34.400001525878906, 34.79999923706055, 35.20000076293945, 35.599998474121094, 36.0, 36.400001525878906, 36.79999923706055, 37.20000076293945, 37.599998474121094]
        for (a, b) in zip(plan.cg, cg) { XCTAssertEqual(a, b, accuracy: 1e-3) }
        for (a, b) in zip(plan.fg, fg) { XCTAssertEqual(a, b, accuracy: 1e-3) }
        XCTAssertEqual(plan.wordStartFrames.first, 0)
    }

    func testGaussianMatchesReference() {
        let expected: [Float] = [0.9253279566764832, 0.8500562310218811, -0.10943709313869476, 1.5825040340423584, -1.5003132820129395, -0.5993638634681702]
        let noise = EMAFrontend.gaussian(seed: 1_000_003 * 2 + 1, count: 6)
        for (a, b) in zip(noise, expected) { XCTAssertEqual(a, b, accuracy: 1e-5) }
    }

    func testSentencesKeepQuotedSpeechTogetherAndMapWords() {
        let page = "Yeliz pencereden baktı. \"Ay dede, uyuyor musun?\" diye fısıldadı.\nİyi geceler, Yeliz. 3 yıldız saydı."
        let sentences = EMAFrontend.sentences(in: page)
        XCTAssertEqual(sentences.map(\.text), [
            "Yeliz pencereden baktı.",
            "\"Ay dede, uyuyor musun?\" diye fısıldadı.",
            // Sonraki kelime büyük harfle başlamıyor: tek cümle.
            "İyi geceler, Yeliz. 3 yıldız saydı.",
        ])
        XCTAssertEqual(sentences.map(\.pauseAfter), [0.5, 0.8, 0])
        let ns = page as NSString
        XCTAssertEqual(sentences[0].wordRanges.map { ns.substring(with: $0) }, ["Yeliz", "pencereden", "baktı."])
        // Kelime sayısı modelin parçalarındakiyle aynı olmalı ki vurgu yürüsün.
        for sentence in sentences {
            let words = EMAFrontend.chunk(EMAFrontend.normalize(sentence.text), speed: 0.8)
                .map { EMAFrontend.words($0.text).cw.last.map { Int($0) + 1 } ?? 0 }
                .reduce(0, +)
            XCTAssertEqual(words, sentence.wordRanges.count, sentence.text)
        }
    }
}
