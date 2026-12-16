import XCTest

final class SpeechTests: XCTestCase {
    func testSpokenScripture() {
        XCTAssertEqual(SpeechText.normalize("“Keep going.”\u{200B}—Matt. 5:3."),
                       "“Keep going.” Matthew chapter 5, verse 3.")
        XCTAssertEqual(SpeechText.normalize("“Keep going.”—Ps. 145:18."),
                       "“Keep going.” Psalm 145, verse 18.")
        XCTAssertEqual(SpeechText.normalize("Love at 1 Cor. 13:4-7 and faith at 2 Tim. 3:16, 17."),
                       "Love at First Corinthians chapter 13, verses 4 through 7 and faith at Second Timothy chapter 3, verses 16 and 17.")
        XCTAssertEqual(SpeechText.normalize("Read Ps. 3:1–4, 6, 8."),
                       "Read Psalm 3, verses 1 through 4, 6 and 8.")
    }

    func testParentheticalReferencesAndExplanations() {
        let text = "Love (1 Cor. 13:4-7; 2 Tim. 3:16), trust (active faith). (Ps. 37:5) Stay faithful (Read Matt. 6:33.) and remember Jude’s counsel (Jude 3) [Compare Prov. 3:5, 6] (vs. 4)."
        XCTAssertEqual(SpeechText.normalize(text), "Love, trust (active faith). Stay faithful and remember Jude’s counsel.")
    }

    func testPronunciationAndReferences() {
        XCTAssertEqual(SpeechText.normalize("In 607 B.C.E., e.g., Habakkuk and Hezekiah stayed loyal, ftn."),
                       "In 607 B C E, for example, Ha-bak-kuk and Hez-eh-kye-ah stayed loyal")
        XCTAssertEqual(SpeechText.normalize("The end. w24.06 12 ¶8", commentary: true), "The end.")
        XCTAssertEqual(SpeechText.normalize("The end. w24.06 12-13 ¶17-18", commentary: true), "The end.")
    }

    func testPausesAndCommentary() {
        let item = DailyReading(day: ReadingDay(), scripture: "A verse.—Ps. 23:1.",
                                commentary: "A thought (Ps. 37:5). Another sentence. w25.02 18 ¶14")
        XCTAssertEqual(SpeechText.segments(item), [
            SpeechSegment(text: "Daily text for \(item.day.heading).", pause: 0.5),
            SpeechSegment(text: "A verse. Psalm 23, verse 1.", pause: 0.85),
            SpeechSegment(text: "A thought. Another sentence.", pause: 0)
        ])
    }

    func testSentenceBoundariesAndHardLimit() {
        let original = (0..<10).map { "Sentence number \($0) reminds us to stay joyful and patient in daily life." }.joined(separator: " ")
        let chunks = SpeechText.split(original, target: 220, limit: 400)
        XCTAssertGreaterThanOrEqual(chunks.count, 3)
        XCTAssertTrue(chunks.allSatisfy { $0.count <= 220 && $0.hasSuffix(".") })
        XCTAssertEqual(chunks.joined(separator: " "), original)
        let long = String(repeating: "Some text ", count: 100)
        XCTAssertTrue(SpeechText.split(long).allSatisfy { $0.count <= 420 })
    }
}
