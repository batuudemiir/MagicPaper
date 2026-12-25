import XCTest
@testable import MagicPaper

/// Okuma sayfasının patikası (`ReaderPath`): ölçüler, bayrak ve arkadaşın yolu. Çizim yok.
final class ReaderPathTests: XCTestCase {

    private let phone = ReaderPath(size: CGSize(width: 393, height: 759), count: 8)
    private let art = ReaderArtSpot(base: CGPoint(x: 196, y: 300), height: 230)

    private var paths: [ReaderPath] {
        [CGSize(width: 320, height: 548), CGSize(width: 375, height: 647), CGSize(width: 393, height: 759),
         CGSize(width: 440, height: 860), CGSize(width: 834, height: 1150)].flatMap { size in
            [1, 2, 5, 8, 12, 24].map { ReaderPath(size: size, count: $0) }
        } + [ReaderPath(size: CGSize(width: 734, height: 372), count: 8, compact: true)]
    }

    // MARK: - Ölçüler

    func testStonesStayBetweenTheButtonsAndOnTheHill() {
        for path in paths {
            for page in 0..<path.count {
                let stone = path.stone(page)
                XCTAssertGreaterThan(stone.x, path.listenButton.x + 32 + path.stoneRadius, "\(path)")
                XCTAssertLessThan(stone.x, path.nextButton.x - 32 - path.stoneRadius, "\(path)")
                XCTAssertGreaterThan(stone.y, path.crest, "\(path)")
                XCTAssertLessThan(stone.y, path.size.height, "\(path)")
                XCTAssertEqual(path.page(at: stone.x), page, "\(path)")
            }
            if path.count > 1 {
                XCTAssertGreaterThan(path.spacing, path.stoneRadius * 2, "taşlar üst üste binmez: \(path)")
            }
        }
    }

    func testFriendNeverStandsOnTheText() {
        for path in paths {
            let textBottom = path.size.height - ReaderPath.clearance(compact: path.compact)
            for page in 0..<path.count {
                XCTAssertGreaterThanOrEqual(path.stone(page).y - path.friendHeight, textBottom, "\(path)")
            }
        }
    }

    func testTreesNeverReachTheText() {
        for compact in [false, true] {
            let below = ReaderPath.clearance(compact: compact) - ReaderPath.groundHeight(compact: compact)
            for open in stride(from: CGFloat(0), through: 700, by: 10) {
                XCTAssertLessThan(ReaderPath.tallestTree(open: open, compact: compact), below + open + 1, "\(open)")
            }
        }
        XCTAssertGreaterThan(ReaderPath.treeScale(open: 200), ReaderPath.treeScale(open: 0))
    }

    func testBalloonStaysOnScreen() {
        for path in paths {
            for page in 0..<path.count {
                let x = path.balloon(page).x
                XCTAssertTrue(x >= 24 && x <= path.size.width - 24, "\(path) \(page)")
            }
        }
    }

    func testDraggingClampsToThePath() {
        XCTAssertEqual(phone.onPath(-50), phone.x(0))
        XCTAssertEqual(phone.onPath(900), phone.x(7))
        XCTAssertEqual(phone.page(at: -50), 0)
        XCTAssertEqual(phone.page(at: 900), 7)
    }

    func testMoonRisesPageByPage() {
        var last = phone.moon(0).y
        for page in 1..<8 {
            let y = phone.moon(ReaderPath.progress(page: page, count: 8)).y
            XCTAssertLessThan(y, last)
            last = y
        }
    }

    func testPageLiftsOnlyWhenThePanelCoversTheText() {
        XCTAssertEqual(ReaderPath.lift(textTop: 130, textBottom: 300, panelTop: 500, topLimit: 100), 0)
        XCTAssertEqual(ReaderPath.lift(textTop: 200, textBottom: 520, panelTop: 500, topLimit: 100), 32)
        XCTAssertEqual(ReaderPath.lift(textTop: 130, textBottom: 700, panelTop: 500, topLimit: 100), 30,
                       "metnin başı Kapat'ın altına girmez")
    }

    // MARK: - Bayrak

    func testFlagWaitsWhereReadingStopped() {
        var flag = ReaderReturnFlag()
        flag.leave(2, to: 6)
        XCTAssertEqual(flag.page, 2)
        flag.leave(6, to: 4)
        XCTAssertEqual(flag.page, 2, "ikinci gezinme bayrağı taşımaz")
        flag.leave(4, to: 2)
        XCTAssertNil(flag.page, "yerine dönünce kalkar")
    }

    func testFlagGoesAwayAfterTwoPagesOrOnArrival() {
        var flag = ReaderReturnFlag()
        flag.leave(1, to: 4)
        flag.turned(to: 5)
        XCTAssertEqual(flag.page, 1)
        flag.turned(to: 6)
        XCTAssertNil(flag.page)

        flag.leave(3, to: 4)
        flag.turned(to: 3)
        XCTAssertNil(flag.page)

        flag.leave(3, to: 3)
        XCTAssertNil(flag.page)
        flag.turned(to: 4)
        XCTAssertNil(flag.page, "okurken bayrak dikilmez")
    }

    // MARK: - Arkadaşın yolu

    func testFriendIsNeverInTwoPlaces() {
        let inArt: Set<Int> = [2, 3]
        let between = { (a: Int, b: Int) in ReaderWalk.between(a, b, path: self.phone, inArt: inArt) }
        XCTAssertEqual(between(0, 1), .walk(fromX: phone.x(0), page: 1, hops: 1))
        XCTAssertEqual(between(1, 2), .leapIn(fromX: phone.x(1), page: 2))
        XCTAssertEqual(between(2, 3), .rest(page: 3, inArt: true))
        XCTAssertEqual(between(3, 4), .climbOut(artPage: 3, page: 4))
        for (a, b) in [(1, 2), (2, 3)] {
            for night in [false, true] {
                let walk = between(a, b)
                XCTAssertNil(walk.pose(walk.duration(night: night), path: phone, art: art, night: night),
                             "resimdeyken taşta durmaz")
            }
        }
    }

    func testDroppedFriendContinuesFromTheFinger() {
        let walk = ReaderWalk.between(3, 6, path: phone, inArt: [3], fromX: 250)
        XCTAssertEqual(walk, .walk(fromX: 250, page: 6, hops: 1))
    }

    func testEveryMoveEndsStandingOnTheStone() throws {
        for path in paths where path.count > 4 {
            for night in [false, true] {
                for walk in [ReaderWalk.walk(fromX: path.x(0), page: 3, hops: 3), .climbOut(artPage: 1, page: 2),
                             .rest(page: 4, inArt: false)] {
                    let end = try XCTUnwrap(walk.pose(walk.duration(night: night), path: path, art: art, night: night))
                    let page = switch walk {
                    case .walk(_, let page, _), .climbOut(_, let page), .leapIn(_, let page), .rest(let page, _): page
                    }
                    XCTAssertEqual(end, ReaderFriendPose(foot: path.stone(page), height: path.friendHeight), "\(walk)")
                }
            }
        }
    }

    func testMotionIsSmooth() {
        for night in [false, true] {
            for walk in [ReaderWalk.walk(fromX: phone.x(0), page: 4, hops: 4), .leapIn(fromX: phone.x(1), page: 2),
                         .climbOut(artPage: 3, page: 4)] {
                var last: ReaderFriendPose?
                for step in 0...Int(walk.duration(night: night) * 120) {
                    let pose = walk.pose(Double(step) / 120, path: phone, art: art, night: night)
                    if let last, let pose {
                        XCTAssertLessThan(hypot(pose.foot.x - last.foot.x, pose.foot.y - last.foot.y), 24, "\(walk) \(step)")
                        XCTAssertLessThan(abs(pose.stretch - last.stretch), 0.12, "\(walk) \(step)")
                    }
                    last = pose
                }
            }
        }
    }

    /// Uyku masalında zıplama yok: resme girerken yerinde solar.
    func testNightNeverLeaps() throws {
        let walk = ReaderWalk.leapIn(fromX: phone.x(1), page: 2)
        for t in stride(from: 0.0, to: MP.M.ReaderBeat.nightFade - 0.02, by: 0.05) {
            let pose = try XCTUnwrap(walk.pose(t, path: phone, art: art, night: true))
            XCTAssertEqual(pose.foot, phone.stone(1))
        }
    }
}
