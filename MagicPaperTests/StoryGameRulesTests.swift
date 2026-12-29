import XCTest
@testable import MagicPaper

/// Masal oyunlarının kuralları; çizim yok (`Ending/Games`).
final class StoryGameRulesTests: XCTestCase {

    // MARK: - Ortak

    func testHelpComesInOrder() {
        XCTAssertEqual(StoryGameNudge.after(7.9, helps: true), .none)
        XCTAssertEqual(StoryGameNudge.after(8, helps: true), .wiggle)
        XCTAssertEqual(StoryGameNudge.after(16, helps: true), .say)
        XCTAssertEqual(StoryGameNudge.after(24, helps: true), .help)
        XCTAssertEqual(StoryGameNudge.after(24, helps: false), .say)
    }

    func testEveryLineHasItsOwnValidVoiceName() {
        let keys = StoryGameCopy.allLines.map(\.key)
        XCTAssertEqual(Set(keys).count, keys.count)
        for key in keys { XCTAssertTrue(MPVoiceClips.isValidKey(key), key) }
    }

    // MARK: - Yol işareti

    func testSignIsDoneByTapsAlone() {
        var game = SignGame(seed: 0)
        game.tap(.line)
        game.tap(.arrow)
        XCTAssertFalse(game.isDone, "ok ters gelir")
        game.tap(.arrow)
        XCTAssertTrue(game.isDone)
    }

    func testSignIsDoneByHelpAlone() {
        for seed in 0...1 {
            var game = SignGame(seed: seed)
            for _ in 0..<3 { game.help() }
            XCTAssertTrue(game.isDone)
        }
    }

    func testAPartOnlyFitsItsOwnSlot() {
        var game = SignGame(seed: 0)
        let right = SignGame.slot(.arrow), left = SignGame.slot(.line)
        XCTAssertFalse(game.drop(.line, x: right.x, y: right.y))
        XCTAssertFalse(game.drop(.line, x: (left.x + right.x) / 2 + 1, y: left.y))
        XCTAssertFalse(game.drop(.line, x: -400, y: 900))
        XCTAssertTrue(game.placed.isEmpty)
        XCTAssertTrue(game.drop(.line, x: left.x + 30, y: left.y - 20))
        XCTAssertEqual(game.placed, [.line])
    }

    func testTheArrowTurnsOnlyOnceItIsInPlace() {
        var game = SignGame(seed: 0)
        game.tap(.arrow)
        XCTAssertFalse(game.arrowFacesRight)
        game.tap(.arrow)
        XCTAssertTrue(game.arrowFacesRight)
    }

    func testNothingMovesAfterTheEnd() {
        var game = SignGame(seed: 0)
        for _ in 0..<3 { game.help() }
        let end = game
        game.tap(.arrow)
        game.tap(.line)
        XCTAssertEqual(game, end)
    }

    func testTheTrayChangesWithTheSeed() {
        XCTAssertNotEqual(SignGame(seed: 0).trayOrder, SignGame(seed: 1).trayOrder)
    }

    // MARK: - Damla

    private func wait(_ game: inout DropGame, _ seconds: Double) {
        for _ in 0..<Int(seconds * 60) { _ = game.advance(1.0 / 60) }
    }

    func testThreeDropsTakeAtLeastTwentyFourSeconds() {
        for seed in 0...3 {
            var game = DropGame(seed: seed)
            XCTAssertEqual(game.waits.reduce(0, +), 24)
            game.press(at: 0)
            wait(&game, 23.9)
            XCTAssertFalse(game.isDone)
            wait(&game, 6.1)
            XCTAssertTrue(game.isDone)
            XCTAssertFalse(game.isWaiting)
        }
    }

    func testLiftingTheFingerKeepsTheDrop() {
        var game = DropGame(seed: 0)
        game.press(at: 0)
        wait(&game, 3)
        game.release(at: 3)
        let growth = game.growth
        XCTAssertGreaterThan(growth, 0.4)
        wait(&game, 60)
        XCTAssertEqual(game.growth, growth)
    }

    func testAShortTapWaitsOnItsOwn() {
        var game = DropGame(seed: 0)
        game.press(at: 0)
        game.release(at: 0.2)
        XCTAssertTrue(game.isWaiting)
        game.press(at: 4)
        game.release(at: 4.2)
        XCTAssertFalse(game.isWaiting, "ikinci dokunuş kaldırır")
    }

    func testALateFrameDoesNotSkipADrop() {
        var game = DropGame(seed: 0)
        game.press(at: 0)
        XCTAssertTrue(game.advance(20))
        XCTAssertEqual(game.fallen, 1)
        XCTAssertEqual(game.growth, 0)
    }

    // MARK: - Kâğıt sahne

    func testTheStorysOwnPlaceComesFirst() {
        XCTAssertEqual(PaperStageGame(settingID: "setting_river_001", seed: 0).places.first, "setting_river_001")
        XCTAssertEqual(PaperStageGame(settingID: "setting_whispering_forest_001", seed: 0).places.first, "setting_forest_001")
        for id in [nil, "", "setting_yok_001", "setting_castle_001"] {
            let places = PaperStageGame(settingID: id, seed: 0).places
            XCTAssertEqual(places.count, 5)
            XCTAssertEqual(Set(places).count, 5)
        }
    }

    func testAnEmptyStageCannotBeTold() {
        var game = PaperStageGame(settingID: nil, seed: 0)
        game.tell()
        XCTAssertFalse(game.isTelling)
    }

    func testTellingTakesThreeQuestions() {
        var game = PaperStageGame(settingID: nil, seed: 0)
        game.put("tarcin", at: nil)
        game.tell()
        game.takeBack("tarcin")
        XCTAssertEqual(game.onStage.count, 1, "anlatırken sahne bozulmaz")
        for _ in 0..<3 {
            XCTAssertFalse(game.isDone)
            game.next()
        }
        XCTAssertTrue(game.isDone)
    }

    func testAPieceDroppedOutsideGoesBack() {
        var game = PaperStageGame(settingID: nil, seed: 0)
        game.put("simit", at: CGPoint(x: 140, y: 280))
        XCTAssertNotNil(game.onStage["simit"])
        game.put("simit", at: CGPoint(x: 140, y: 470))
        XCTAssertNil(game.onStage["simit"])
        game.put("simit", at: CGPoint(x: -90, y: 200))
        XCTAssertNil(game.onStage["simit"])
    }

    func testTappedPiecesDoNotHideEachOther() {
        var game = PaperStageGame(settingID: nil, seed: 3)
        for piece in game.pieces { game.put(piece.id, at: nil) }
        let spots = Array(game.onStage.values)
        XCTAssertEqual(spots.count, 11)
        for i in spots.indices {
            for j in spots.indices where j > i {
                XCTAssertGreaterThan(hypot(spots[i].x - spots[j].x, spots[i].y - spots[j].y), 10)
            }
        }
    }

    func testRagiIsNeverAPieceAndPiecesAreDifferent() {
        for seed in 0...12 {
            let ids = PaperStageGame(settingID: nil, seed: seed).pieces.map(\.id)
            XCTAssertEqual(Set(ids).count, 11)
            XCTAssertFalse(ids.contains { $0.contains("ragi") })
        }
    }

    // MARK: - Yorganı ört

    func testTheLampWaitsForTheBlanket() {
        var game = NightGame()
        game.putOutLamp()
        XCTAssertFalse(game.isLampOut)
        game.tapBlanket()
        game.putOutLamp()
        XCTAssertTrue(game.isLampOut)
    }

    func testHelpNeverPutsOutTheLamp() {
        var game = NightGame()
        for _ in 0..<5 { game.help() }
        XCTAssertTrue(game.isCovered)
        XCTAssertFalse(game.isLampOut)
    }

    func testAHalfPullFallsBack() {
        var game = NightGame()
        game.release(pulled: 0.2)
        XCTAssertFalse(game.isCovered)
        game.release(pulled: 0.35)
        XCTAssertTrue(game.isCovered)
    }

    func testCoverMovesSmoothlyAndStillnessJumpsToTheEnd() {
        let now = Date(timeIntervalSince1970: 0)
        var cover = EndingCover()
        cover.held = 0.5
        XCTAssertEqual(cover.value(at: now, lively: true), 0.5)
        cover.settle(covered: true, at: now)
        XCTAssertEqual(cover.value(at: now, lively: false), 1)
        var last = cover.value(at: now, lively: true)
        XCTAssertEqual(last, 0.5)
        for frame in 1...90 {
            let value = cover.value(at: now.addingTimeInterval(Double(frame) / 60), lively: true)
            XCTAssertGreaterThanOrEqual(value, last)
            XCTAssertLessThan(value - last, 0.05)
            last = value
        }
        XCTAssertEqual(last, 1)
        cover.settle(covered: false, at: now.addingTimeInterval(9))
        XCTAssertEqual(cover.value(at: now, lively: false), 0)
    }

    // MARK: - Paket ve belgeler

    /// `docs/SESLENDIRME.md` kaydı yapacak kişinin elindeki liste; koddan ayrı düşmez.
    func testVoiceListMatchesTheDocument() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let doc = try String(contentsOf: root.appendingPathComponent("docs/SESLENDIRME.md"), encoding: .utf8)
        for line in StoryGameCopy.allLines {
            XCTAssertTrue(doc.contains("`\(line.key)`"), line.key)
            XCTAssertTrue(doc.contains("| \(line.text) |"), line.text)
        }
    }

    @MainActor
    func testGamesAreOnByDefault() throws {
        let name = "story-games-\(UUID().uuidString)"
        let empty = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { empty.removePersistentDomain(forName: name) }
        XCTAssertTrue(MPRemoteFlags.value(.storyGames, default: true, defaults: empty))
        if UserDefaults.standard.object(forKey: "mp_storyGames") == nil {
            XCTAssertTrue(MPSettingsStore.shared.storyGames)
        }
    }

    func testEveryPieceHasArtInTheBundle() {
        for name in ["game_stump_r1", "game_stump_done_r1", "game_plank_line_r1", "game_plank_arrow_r1",
                     "v4_a2_tamamlanmis_isaret_r1", "v4_green_leaf_r1", "v4_round_stopping_stone_r1",
                     "mp-story-spot-old-lantern-r1", "mp-story-spot-paper-kite-r1", "mp-story-spot-silver-bell-r1",
                     "mp-story-spot-fallen-nest-r1", "v4_l2_dal_yaprak_ucu_r1", "v4_l2_kivrik_yaprak_arka_r1",
                     "v4_a1_toprak_siniri_r1", "v4_forked_root_r1", "v4_leaflike_handkerchief_r1",
                     "v4_bare_low_branch_r1", "v4_blackberry_fruit_r1"] {
            XCTAssertNotNil(StoryGameArt.url(name), name)
        }
        for name in StoryGame.allCases.compactMap(StoryGameCard.artName) {
            XCTAssertNotNil(StoryGameArt.url(name), name)
        }
        for seed in 0...11 {
            for piece in PaperStageGame(settingID: nil, seed: seed).pieces {
                if piece.isFriend {
                    XCTAssertNotNil(WorldFriend(rawValue: piece.id).flatMap { UIImage(named: $0.assetName) }, piece.id)
                } else {
                    XCTAssertNotNil(StoryGameArt.url(piece.id), piece.id)
                }
            }
        }
        for place in PaperStageGame.drawnPlaces.union(PaperStageGame.usualPlaces) {
            XCTAssertNotNil(UIImage(named: "story_map_\(place)"), place)
        }
    }

    @MainActor
    func testTrimmingKeepsOnlyTheDrawnPart() {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: CGSize(width: 320, height: 320), format: format).image {
            UIColor.red.setFill()
            $0.fill(CGRect(x: 160, y: 40, width: 80, height: 40))
        }
        let cut = StoryGameArt.trimmed(image, side: 400)
        XCTAssertEqual(cut.size.width, 80, accuracy: 6)
        XCTAssertEqual(cut.size.height, 40, accuracy: 6)
    }

    /// Oyun kapanınca bekleyen iş söz söylemez, bitiş de vermez.
    @MainActor
    func testAClosedGameStaysSilent() {
        let host = StoryGameHost()
        host.speaks = false
        host.say(StoryGameCopy.signLine)
        host.close()
        host.say(StoryGameCopy.signDone)
        host.finish()
        XCTAssertEqual(host.line, StoryGameCopy.signLine)
        XCTAssertFalse(host.isDone)
    }
}
