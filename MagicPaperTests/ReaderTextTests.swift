import XCTest
import SwiftUI
@testable import MagicPaper

/// Masal metninin sayfada dizilişi (21 Ekim 2026): yaş bandı, nefes satırları,
/// cümle takibi, çocuğun adı ve ses kelimeleri.
final class ReaderTextTests: XCTestCase {

    func testAgeBandPicksLayout() {
        XCTAssertEqual(ReaderTextLayout(ageBand: "3-4"), .breath)
        XCTAssertEqual(ReaderTextLayout(ageBand: "5-6"), .breath)
        XCTAssertEqual(ReaderTextLayout(ageBand: "7-8"), .paragraphs)
        XCTAssertEqual(ReaderTextLayout(ageBand: "9-10"), .paragraphs)
        // Bandı olmayan eski masal paragraf düzeninde açılır.
        XCTAssertEqual(ReaderTextLayout(ageBand: nil), .paragraphs)
        XCTAssertEqual(ReaderTextLayout(ageBand: "bozuk"), .paragraphs)
    }

    func testBreathLinesPutEachSentenceOnItsOwnLine() {
        let lines = ReaderText.breathLines(of: ["Deniz pencerenin önünde oturuyordu. Ay ışığı odaya süzüldü."])
        XCTAssertEqual(lines, [["Deniz pencerenin önünde oturuyordu.", "Ay ışığı odaya süzüldü."]])
    }

    func testDialogueAttributionStaysOnTheSameLine() {
        let lines = ReaderText.breathLines(of: ["\u{201C}Gerçekten mi?\u{201D} dedi Deniz. Ragi geldi."])
        XCTAssertEqual(lines, [["\u{201C}Gerçekten mi?\u{201D} dedi Deniz.", "Ragi geldi."]])
    }

    func testBreathLinesKeepParagraphsApart() {
        let lines = ReaderText.breathLines(of: ["Bir.", "İki. Üç."])
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(lines[1].count, 2)
    }

    func testReadAlongFindsTheSpokenSentence() {
        let paragraphs = ["Deniz oturuyordu. Ragi geldi.", "Yıldızlar şarkı söyledi."]
        // "Ragi" ilk paragrafın 18. konumunda başlıyor; 19 onun içinde.
        let mark = ReaderText.readAlongMark(paragraphs: paragraphs, spokenLocation: 19)
        XCTAssertEqual(mark?.paragraph, 0)
        XCTAssertEqual(mark?.start, 18)
        XCTAssertEqual(mark?.end, ("Deniz oturuyordu. Ragi geldi." as NSString).length)
    }

    func testReadAlongCountsTheParagraphBreak() {
        let paragraphs = ["Bir iki.", "Üç dört."]
        // İkinci paragraf "\n\n" sonrasında başlar: 8 + 2 = 10.
        let mark = ReaderText.readAlongMark(paragraphs: paragraphs, spokenLocation: 10)
        XCTAssertEqual(mark?.paragraph, 1)
        XCTAssertEqual(mark?.start, 0)
        XCTAssertNil(ReaderText.readAlongMark(paragraphs: paragraphs, spokenLocation: 500))
    }

    func testNameMatchesWholeWordsOnly() {
        let text = "Can, Canavar'ı gördü. Can'ın sesi titredi."
        let ranges = ReaderText.nameRanges(of: "Can", in: text)
        XCTAssertEqual(ranges.map { String(text[$0]) }, ["Can", "Can"])
    }

    func testNameIsCaseInsensitiveInTurkish() {
        let text = "İREM gülümsedi."
        XCTAssertEqual(ReaderText.nameRanges(of: "İrem", in: text).count, 1)
        XCTAssertTrue(ReaderText.nameRanges(of: "  ", in: text).isEmpty)
    }

    func testSoundWordsAreMarkedOneByOne() {
        let text = "Yağmur pıt, pıt, pıt diye yağdı. Dere şırıl şırıl aktı."
        let found = ReaderText.soundRanges(in: text).map { String(text[$0]) }
        XCTAssertEqual(found, ["pıt", "pıt", "pıt", "şırıl", "şırıl"])
    }

    func testOrdinaryWordsAreNotSounds() {
        XCTAssertTrue(ReaderText.soundRanges(in: "Yavaş yavaş eve döndü.").isEmpty)
    }

    func testDialogueStartsWithQuoteOrDash() {
        XCTAssertTrue(ReaderText.isDialogue("\u{201C}Gerçekten mi?\u{201D} dedi Deniz."))
        XCTAssertTrue(ReaderText.isDialogue("— Gel buraya!"))
        XCTAssertFalse(ReaderText.isDialogue("Deniz gülümsedi."))
    }

    func testNameUsesHeavyNunitoWithoutChangingBodyOrSoundTypography() throws {
        let text = "İREM gülümsedi, pıt diye duydu."
        let styled = ReaderWords.attributed(text, words: [], size: 26, ink: .primary,
                                            highlight: .purple, childName: "İrem")
        let name = try XCTUnwrap(styled.range(of: "İREM"))
        let body = try XCTUnwrap(styled.range(of: "gülümsedi"))
        let sound = try XCTUnwrap(styled.range(of: "pıt"))
        XCTAssertEqual(styled[name].font, MP.F.read(26).weight(.heavy))
        XCTAssertEqual(styled[name].foregroundColor, .purple)
        XCTAssertEqual(styled[body].font, MP.F.read(26))
        XCTAssertEqual(styled[sound].font, MP.F.sound(26))
    }

    // MARK: - Tek cümle (25 Aralık 2026)

    private let page = ["Tarçın durdu. Kulağını kaldırdı. Rüzgâr esti.", "“Geliyorum!” dedi. Koştu."]

    private func touched(_ x: CGFloat, _ y: CGFloat, height: CGFloat = 40) -> String? {
        ReaderText.sentence(page: 0, paragraphs: page, paragraph: 0, block: 0..<page[0].utf16.count,
                            at: CGPoint(x: x, y: y), size: CGSize(width: 300, height: height), pitch: 40)?.text
    }

    func testHeldPointPicksTheSentenceUnderTheFinger() {
        XCTAssertEqual(touched(5, 20)?.trimmingCharacters(in: .whitespaces), "Tarçın durdu.")
        XCTAssertEqual(touched(130, 20)?.trimmingCharacters(in: .whitespaces), "Kulağını kaldırdı.")
        XCTAssertEqual(touched(295, 20)?.trimmingCharacters(in: .whitespaces), "Rüzgâr esti.")
        XCTAssertEqual(touched(90, 60, height: 80)?.trimmingCharacters(in: .whitespaces), "Rüzgâr esti.")
    }

    func testPointOutsideTheBlockStaysInsideTheText() {
        XCTAssertEqual(touched(-40, -10)?.trimmingCharacters(in: .whitespaces), "Tarçın durdu.")
        XCTAssertEqual(touched(900, 900)?.trimmingCharacters(in: .whitespaces), "Rüzgâr esti.")
        XCTAssertNil(ReaderText.sentence(page: 0, paragraphs: page, paragraph: 5, block: 0..<3, at: .zero,
                                         size: CGSize(width: 10, height: 10), pitch: 10))
    }

    func testHeldSentenceIsHighlightedAtItsPlaceOnThePage() throws {
        let start = try XCTUnwrap(ReaderText.sentenceRanges(in: page[1]).last)
        let held = ReaderSentence(page: 0, paragraph: 1, start: start.lowerBound, end: start.upperBound, text: "Koştu.")
        let location = try XCTUnwrap(ReaderText.pageLocation(of: "Koştu.", at: 0, paragraphs: page, held: held))
        XCTAssertEqual(ReaderText.readAlongMark(paragraphs: page, spokenLocation: location)?.start, start.lowerBound)
        XCTAssertNil(ReaderText.pageLocation(of: "Başka bir şey.", at: 0, paragraphs: page, held: held))
        XCTAssertNil(ReaderText.pageLocation(of: "Koştu.", at: 0, paragraphs: page, held: nil))
        XCTAssertEqual(ReaderText.pageLocation(of: page.joined(separator: "\n\n"), at: 7, paragraphs: page, held: nil), 7)
    }
}
