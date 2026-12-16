import XCTest

final class ReadingTests: XCTestCase {
    private let day = ReadingDay(ISO8601DateFormatter().date(from: "2026-12-15T12:00:00Z")!,
                                 timeZone: TimeZone(secondsFromGMT: 0)!)

    private let page = """
        <!doctype html><html><head><meta charset="utf-8"></head><body><article>
        <div data-date="2026-12-14T00:00:00.000Z">
          <h2>Monday, December 14</h2><p class="themeScrp">Wrong.</p><p class="sb">Wrong.</p>
        </div>
        <div data-date="2026-12-15T00:00:00.000Z">
          <header><h2><span></span>Tuesday, December&nbsp;15</h2></header>
          <p class="text themeScrp"><em>Hope &amp; trust.&#8203;—</em><a><em>Ps. 73:24</em></a>.</p>
          <div><p class="sb">A <b>comment</b> with a link. (<a>John 3:16</a>)</p>
          <p class="sb">More text.</p></div>
        </div>
        <div data-date="2026-12-16T00:00:00.000Z">
          <h2>Wednesday, December 16</h2><p class="sb">Tomorrow.</p>
        </div></article></body></html>
        """

    func testReadsOnlyToday() throws {
        let item = try ReadingParser.parse(Data(page.utf8), for: day)
        XCTAssertEqual(item.verse, "Hope & trust.")
        XCTAssertEqual(item.reference, "Ps. 73:24")
        XCTAssertEqual(item.commentary, "A comment with a link. (John 3:16)\n\nMore text.")
        XCTAssertEqual(day.source.absoluteString, "https://wol.jw.org/en/wol/h/r1/lp-e/2026/12/15")
    }

    func testFallbackToHeadingWhenDateAttributesMissing() throws {
        let html = page.replacingOccurrences(of: "data-date", with: "data-previous")
        let item = try ReadingParser.parse(Data(html.utf8), for: day)
        XCTAssertTrue(item.commentary.hasSuffix("More text."))
    }

    func testMissingOrInconsistentSectionFails() {
        for bad in [
            page.replacingOccurrences(of: "Tuesday", with: "Monday"),
            page.replacingOccurrences(of: "2026-12-15", with: "2025-12-15"),
            page.replacingOccurrences(of: "class=\"sb\"", with: "class=\"other\""),
            "<html><body>No reading</body></html>"
        ] {
            XCTAssertThrowsError(try ReadingParser.parse(Data(bad.utf8), for: day))
        }
    }

    func testCalendarUsesLocalDay() {
        let midnight = ISO8601DateFormatter().date(from: "2026-01-01T01:00:00Z")!
        let westernDay = ReadingDay(midnight, timeZone: TimeZone(identifier: "America/New_York")!)
        XCTAssertEqual(westernDay.key, "2025-12-31")
        XCTAssertEqual(westernDay.heading, "Wednesday, December 31")
    }

    func testCacheSurvivesRefreshFailureAndCannotMasqueradeAsAnotherDate() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let data = Data(page.utf8)
        let online = ReadingStore(directory: folder, download: { _ in data })
        let offline = ReadingStore(directory: folder, download: { _ in throw URLError(.notConnectedToInternet) })
        let first = try await online.reading(for: day)
        let cached = try await offline.reading(for: day)
        XCTAssertEqual(first, cached)
        do {
            _ = try await offline.reading(for: day, refresh: true)
            XCTFail("Forced refresh must request new content")
        } catch {}
        do {
            _ = try await offline.reading(for: ReadingDay(.distantPast))
            XCTFail("Never pass an older reading off as today's")
        } catch {}
        let saved = await offline.cached()
        XCTAssertEqual(saved, first)
    }
}
