import UIKit
import XCTest
@testable import MagicPaper

/// 26 Aralık 2026'da eklenen oyunların kuralları; çizim yok.
final class StoryGameNewRulesTests: XCTestCase {

    // MARK: - Zil ezgisi

    private func play(_ game: inout BellsGame) {
        game.listened()
        for bell in game.tune { _ = game.ring(bell) }
    }

    func testTunesGrowFromTwoToFour() {
        for seed in 0...1 {
            let tunes = BellsGame(seed: seed).tunes
            XCTAssertEqual(tunes.map(\.count), [2, 3, 4])
            XCTAssertTrue(tunes.joined().allSatisfy { (0..<BellsGame.bells).contains($0) })
        }
        XCTAssertNotEqual(BellsGame(seed: 0).tunes, BellsGame(seed: 1).tunes)
    }

    func testThreeTunesThenTheChildsOwn() {
        var game = BellsGame(seed: 0)
        for _ in 0..<3 { play(&game) }
        XCTAssertEqual(game.phase, .own)
        for _ in 0..<5 { XCTAssertEqual(game.ring(1), .note) }
        XCTAssertEqual(game.ring(2), .ownDone)
        XCTAssertTrue(game.isDone)
        XCTAssertEqual(game.ring(0), .ignored)
    }

    func testAnotherBellPlaysTheSameTuneAgain() {
        var game = BellsGame(seed: 0)
        XCTAssertEqual(game.ring(0), .ignored, "arkadaş çalarken sıra çocukta değil")
        game.listened()
        XCTAssertEqual(game.ring(1), .again)
        XCTAssertEqual(game.round, 0)
        XCTAssertTrue(game.showsNext)
        play(&game)
        XCTAssertEqual(game.round, 1)
        XCTAssertFalse(game.showsNext)
    }

    func testAnEmptyTuneIsNotEndedForTheChild() {
        var game = BellsGame(seed: 0)
        for _ in 0..<3 { play(&game) }
        XCTAssertFalse(game.endOwn())
        _ = game.ring(0)
        XCTAssertTrue(game.endOwn())
        XCTAssertTrue(game.isDone)
    }

    // MARK: - Duvardaki gölge

    /// Duvardaki gölge renkli çizim değil, tek renk: boya resmin kendisine işler.
    func testTheShadowIsPaintedInOneColor() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let art = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4), format: format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }
        let shade = StoryGameArt.silhouette(art, color: .blue)
        let pixel = try XCTUnwrap(shade.cgImage)
        var rgba = [UInt8](repeating: 0, count: 4)
        rgba.withUnsafeMutableBytes { bytes in
            let context = CGContext(data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            context?.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        XCTAssertLessThan(rgba[0], 60)
        XCTAssertGreaterThan(rgba[2], 200)
    }

    func testACloserLampMakesABiggerShadow() {
        let sizes = stride(from: 0, through: 1, by: 0.1).map(ShadowGame.size(lamp:))
        XCTAssertEqual(sizes, sizes.sorted())
        for target in ShadowGame(seed: 0).targets {
            let lamp = ShadowGame.lamp(for: target)
            XCTAssertTrue((0...1).contains(lamp))
            XCTAssertEqual(ShadowGame.size(lamp: lamp), target, accuracy: 0.001)
        }
    }

    func testTheShadowSettlesOnlyWhenLetGoNearTheLine() {
        var game = ShadowGame(seed: 0)
        XCTAssertFalse(game.release())
        game.move(to: ShadowGame.lamp(for: game.target) + 0.02)
        XCTAssertFalse(game.isSettled, "sürüklerken oturmaz")
        XCTAssertTrue(game.release())
        game.move(to: 0)
        XCTAssertEqual(game.size, 2.35, accuracy: 0.001)
        game.advance()
        XCTAssertEqual(game.round, 1)
        XCTAssertFalse(game.isDone)
        game.help()
        game.advance()
        XCTAssertTrue(game.isDone)
    }

    func testSmallStepsNeverJumpOverTheLine() {
        for seed in 0...1 {
            var game = ShadowGame(seed: seed)
            var count = 0
            while !game.isDone, count < 40 {
                if game.step(game.lamp < ShadowGame.lamp(for: game.target) ? 0.2 : -0.2) { game.advance() }
                count += 1
            }
            XCTAssertTrue(game.isDone)
        }
    }

    // MARK: - İki yandan bak

    func testBothSidesThenOneLeaf() {
        var game = TwoSidesGame()
        game.join()
        XCTAssertFalse(game.isDone)
        XCTAssertNil(game.turn(to: 0.5))
        XCTAssertEqual(game.turn(to: 3), .left)
        XCTAssertNil(game.turn(to: 1), "aynı yan bir kez görülür")
        game.pair()
        XCTAssertFalse(game.isPairing)
        XCTAssertEqual(game.look(game.next), .right)
        game.pair()
        game.join()
        XCTAssertTrue(game.isDone)
    }

    // MARK: - Adım adım

    func testEveryStepLengthArrives() {
        for (long, steps) in [(1, 7), (2, 4), (3, 3)] {
            var game = StepsGame()
            while !game.isDone { XCTAssertNotNil(game.step(to: min(game.at + long, StepsGame.stones))) }
            XCTAssertEqual(game.steps, steps)
            XCTAssertNil(game.help())
        }
    }

    func testStonesOutOfReachDoNothing() {
        var game = StepsGame()
        for stone in [-1, 0, 4, 9] { XCTAssertNil(game.step(to: stone)) }
        XCTAssertEqual(game, StepsGame())
    }

    // MARK: - Geldiğin yol

    private func walked(seed: Int, age: Int?) -> RetraceGame {
        var game = RetraceGame(seed: seed, age: age)
        for mark in RetraceGame.seen { XCTAssertEqual(game.walk(), mark) }
        XCTAssertNil(game.walk())
        game.turnBack()
        return game
    }

    func testTheSeenMarksLeadBack() {
        for (age, forks) in [(3, 1), (4, 1), (5, 2), (9, 2), (nil, 2)] as [(Int?, Int)] {
            for seed in 0...1 {
                var game = walked(seed: seed, age: age)
                XCTAssertEqual(game.forks.count, forks)
                for fork in game.forks { XCTAssertEqual(fork.filter(RetraceGame.seen.contains).count, 1) }
                while let mark = game.right { XCTAssertEqual(game.choose(mark), true) }
                XCTAssertTrue(game.isDone)
            }
        }
    }

    func testAnUnseenMarkOnlyTurnsBack() throws {
        var game = walked(seed: 0, age: 7)
        let other = try XCTUnwrap(game.forks[0].first { !RetraceGame.seen.contains($0) })
        XCTAssertEqual(game.choose(other), false)
        XCTAssertNil(game.choose(other), "bir kez bakılan yola yeniden sapılmaz")
        XCTAssertEqual(game.fork, 0)
        XCTAssertEqual(game.choose(try XCTUnwrap(game.right)), true)
        XCTAssertNil(game.tried)
    }

    // MARK: - Heceleme

    func testSyllablesFollowTheTurkishRule() {
        let written = ["böğürtlen": "bö-ğürt-len", "fener": "fe-ner", "pusula": "pu-su-la", "saat": "sa-at",
                       "kurdele": "kur-de-le", "ihtimal": "ih-ti-mal", "karıncalanmak": "ka-rın-ca-lan-mak", "usulca": "u-sul-ca",
                       "apaçık": "a-pa-çık", "sapasağlam": "sa-pa-sağ-lam", "parıltı": "pa-rıl-tı", "ışıldamak": "ı-şıl-da-mak",
                       "sabır": "sa-bır", "bölüşmek": "bö-lüş-mek", "kaynaşmak": "kay-naş-mak", "fısıldamak": "fı-sıl-da-mak",
                       "ürkütmek": "ür-küt-mek", "vazgeçmek": "vaz-geç-mek", "çömelmek": "çö-mel-mek", "yanılmak": "ya-nıl-mak",
                       "serin": "se-rin", "yumuşacık": "yu-mu-şa-cık", "yorgan": "yor-gan", "sarılmak": "sa-rıl-mak",
                       "sıcacık": "sı-ca-cık", "yavaşça": "ya-vaş-ça", "sessiz": "ses-siz", "yöntem": "yön-tem",
                       "ayrıntı": "ay-rın-tı", "ipucu": "i-pu-cu", "tahmin": "tah-min", "düzen": "dü-zen", "gözlem": "göz-lem",
                       "kanıt": "ka-nıt", "harçlık": "harç-lık", "kaplumbağa": "kap-lum-ba-ğa", "gaga": "ga-ga"]
        for (word, split) in written { XCTAssertEqual(TurkishSyllables.split(word).joined(separator: "-"), split) }
        XCTAssertFalse(TurkishSyllables.fits("siper etmek"))
        XCTAssertFalse(TurkishSyllables.fits("süt"))
        XCTAssertFalse(TurkishSyllables.fits("karıncalanmak"))
        XCTAssertTrue(TurkishSyllables.fits("fener"))
        XCTAssertEqual(TurkishSyllables.split(""), [])
    }

    // MARK: - Heceden köprü

    func testStonesGoInTheOrderOfTheWord() {
        for seed in 0...5 {
            var game = SyllableGame(words: ["pusula", "fener"], seed: seed)
            XCTAssertEqual(game.syllables, ["fe", "ner"], "kısa kelime önce")
            XCTAssertNotEqual(game.tray, Array(game.syllables.indices))
            XCTAssertEqual(game.put(1), false)
            XCTAssertEqual(game.placed, [])
            while let next = game.next { XCTAssertEqual(game.put(next), true) }
            XCTAssertNil(game.put(0))
            XCTAssertFalse(game.isDone)
            game.nextWord()
            XCTAssertEqual(Set(game.tray), [0, 1, 2])
            XCTAssertNotEqual(game.tray, [0, 1, 2])
            while let next = game.next { _ = game.put(next) }
            XCTAssertTrue(game.isDone)
            game.nextWord()
            XCTAssertTrue(game.isDone)
        }
    }

    func testEqualSyllablesFitEitherPlace() {
        var game = SyllableGame(words: ["gaga"], seed: 0)
        XCTAssertEqual(game.put(1), true)
        XCTAssertEqual(game.next, 0)
        XCTAssertEqual(game.put(0), true)
        XCTAssertTrue(game.isDone)
    }

    // MARK: - Kelebeğin kanadı

    func testFoldingPrintsTheOtherWing() {
        var game = ButterflyGame()
        game.fold()
        game.fly()
        XCTAssertFalse(game.isFlying, "boyasız kelebek uçmaz")
        game.paint = 2
        game.draw(at: CGPoint(x: 40, y: -30))
        game.draw(at: CGPoint(x: 41, y: -30))
        game.draw(at: CGPoint(x: 60, y: -30))
        game.lift()
        XCTAssertEqual(game.strokes.map(\.points.count), [2], "çok yakın nokta yazılmaz")
        XCTAssertTrue(game.hasFreshPaint)
        game.fold()
        XCTAssertEqual(game.strokes.count, 2)
        XCTAssertEqual(game.strokes[0].points.map(\.x), [-40, -60])
        XCTAssertEqual(game.strokes[0].paint, 2)
        game.fold()
        XCTAssertEqual(game.strokes.count, 2, "aynı boya iki kez basılmaz")
        game.dab(1)
        XCTAssertFalse(game.canFly)
        game.fold()
        XCTAssertEqual(game.strokes.count, 4)
        game.fly()
        XCTAssertTrue(game.isFlying)
        game.draw(at: .zero)
        XCTAssertEqual(game.strokes.count, 4)
    }

    // MARK: - Böğürtlen sofrası

    func testSharingAsksUntilThePlatesAreEqual() {
        var game = SharingGame()
        XCTAssertEqual(game.put(0, on: 0), .placed(1))
        XCTAssertEqual(game.put(1, on: 0), .placed(2))
        XCTAssertEqual(game.put(2, on: 0), .placed(3))
        _ = game.put(3, on: 1); _ = game.put(4, on: 1)
        XCTAssertEqual(game.put(5, on: 2), .uneven(least: 2))
        XCTAssertFalse(game.isEqual)
        XCTAssertEqual(game.put(0, on: 2), .equal)
        XCTAssertNil(game.put(1, on: 2), "eşit sofra bozulmaz")
        XCTAssertFalse(game.takeBack(1))
        game.nextRound()
        XCTAssertEqual(game.seats, 4)
        XCTAssertTrue(game.takeBack(0) == false && game.top == 3)
    }

    func testSharingEndsWithHelpAlone() {
        var game = SharingGame()
        for berry in 0..<6 { _ = game.put(berry, on: 0) }
        for _ in 0..<4 { _ = game.help() }
        XCTAssertTrue(game.isEqual)
        game.nextRound()
        for _ in 0..<4 { _ = game.help() }
        XCTAssertTrue(game.isDone)
        XCTAssertNil(game.help())
    }

    // MARK: - Önce ne oldu?

    func testMixedPicturesComeDownAndRightOnesStay() {
        var game = OrderGame(seed: 0)
        XCTAssertEqual(game.hang(0, at: 0), .hung)
        XCTAssertEqual(game.hang(2, at: 1), .hung)
        XCTAssertEqual(game.hang(1, at: 2), .mixed)
        XCTAssertNil(game.hang(1, at: 1), "sıraya bakılırken kart oynamaz")
        game.dropMisplaced()
        XCTAssertEqual(game.line, [0, nil, nil])
        XCTAssertEqual(game.help(), .hung)
        XCTAssertEqual(game.help(), .done)
        XCTAssertNil(game.help())
    }

    func testHangingOnATakenPlaceSwaps() {
        var game = OrderGame(seed: 1)
        _ = game.hang(1, at: 0)
        _ = game.hang(0, at: 0)
        XCTAssertEqual(game.line, [0, nil, nil])
        _ = game.hang(1, at: 2)
        _ = game.hang(0, at: 2)
        XCTAssertEqual(game.line, [1, nil, 0])
        XCTAssertEqual(game.help(), .hung)
        XCTAssertEqual(game.line, [0, nil, 1])
        for seed in -3...8 {
            let tray = OrderGame(seed: seed).tray
            XCTAssertEqual(Set(tray), [0, 1, 2])
            XCTAssertNotEqual(tray, [0, 1, 2])
        }
    }

    func testPicturesComeFromTheWholeStory() {
        XCTAssertEqual(OrderGame.pages(from: ["a", "a", nil, "b", "c", "a", "d"]), [0, 4, 6])
        XCTAssertEqual(OrderGame.pages(from: ["a", "b", "a", nil]), [])
        XCTAssertEqual(OrderGame.pages(from: ["a", "b", "c"]), [0, 1, 2])
    }

    // MARK: - Yıldızları uyut

    func testFiveStarsFallAsleepOnce() {
        var game = StarsGame()
        game.close(3); game.close(3); game.close(9)
        XCTAssertEqual(game.asleep, [3])
        XCTAssertEqual(game.order(of: 3), 1)
        for _ in 0..<4 { game.help() }
        XCTAssertTrue(game.isDone)
        game.help()
        XCTAssertEqual(game.asleep.count, 5)
    }
}
