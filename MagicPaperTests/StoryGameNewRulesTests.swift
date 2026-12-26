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
}
