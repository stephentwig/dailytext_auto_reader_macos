import XCTest

final class ArticleTests: XCTestCase {
    let day = ReadingDay()

    func testReadsOnlyWatchtowerReferencesInMatchingCommentary() throws {
        let html = """
        <html><body><h2>\(day.heading)</h2>
        <p class="themeScrp">A passage.—Ps. 119:105.</p>
        <p class="sb">Some commentary. (<a href="/en/wol/bc/r1/lp-e/1">Jas. 1:19</a>)
        <a href="/en/wol/pc/r1/lp-e/123/4/0"><em>w24.06</em> 12-13 ¶17-18</a>
        <a href="https://example.org/en/wol/d/bad">w25.01 5 ¶1</a>
        <a href="/en/wol/pc/r1/lp-e/123/4/0">w24.06 12-13 ¶17-18</a>
        <a href="/en/wol/d/r1/lp-e/456">w25.02 7 ¶1</a></p>
        <h2>Tomorrow</h2><p class="sb"><a href="/en/wol/pc/other">w26.03 5 ¶6</a></p>
        </body></html>
        """
        let reading = try ReadingParser.parse(Data(html.utf8), for: day)
        XCTAssertEqual(reading.articles?.map(\.citation), ["w24.06 12-13 ¶17-18", "w25.02 7 ¶1"])
        XCTAssertEqual(reading.articles?.first?.url.absoluteString, "https://wol.jw.org/en/wol/pc/r1/lp-e/123/4/0")
        XCTAssertTrue(reading.commentary.contains("w24.06"))
        XCTAssertFalse(SpeechText.segments(reading).contains { $0.text.contains("w24") })
    }

    func testArticlePicturesAndCaptionsStayTogether() throws {
        let html = """
        <html><body><figure><img src="/en/wol/mp/nav"></figure>
        <article id="article"><h1><strong>Study &amp; Discussion</strong></h1>
        <img src="/en/wol/mp/icon">
        <figure><img src="/en/wol/mp/r1/lp-e/w24/2024/101" data-img-small-src="/en/wol/mp/tiny" alt="A path">
        <figcaption class="figcaption"><p>A <b>path</b> (See paragraph&nbsp;4)</p></figcaption></figure>
        <figure><img src="/en/wol/mp/r1/lp-e/w24/2024/101"></figure>
        <figure><img src="https://example.org/en/wol/mp/other"></figure>
        <figure><img data-src="/en/wol/mp/102" alt="A book"></figure>
        </article></body></html>
        """
        let article = try WatchtowerArticle.parse(Data(html.utf8), source: day.source)
        XCTAssertEqual(article.title, "Study & Discussion")
        XCTAssertEqual(article.pictures.map(\.url.lastPathComponent), ["101", "102"])
        XCTAssertEqual(article.pictures.map(\.caption), ["A path (See paragraph 4)", ""])
        XCTAssertEqual(article.pictures.map(\.description), ["A path", "A book"])
    }

    func testArticleWithoutPicturesStillHasTitle() throws {
        let html = "<html><body><article><h1>Text only</h1></article></body></html>"
        let article = try WatchtowerArticle.parse(Data(html.utf8), source: day.source)
        XCTAssertEqual(article.title, "Text only")
        XCTAssertTrue(article.pictures.isEmpty)
    }

    func testOlderCacheStillDecodesAndNewCacheRetainsLinks() throws {
        var item = DailyReading(day: day, scripture: "A verse", commentary: "An explanation")
        let json = JSONEncoder()
        let old = try JSONDecoder().decode(DailyReading.self, from: json.encode(item))
        XCTAssertNil(old.articles)
        item.articles = [WatchtowerReference(citation: "w24.06 7 ¶3", url: day.source)]
        let new = try JSONDecoder().decode(DailyReading.self, from: json.encode(item))
        XCTAssertEqual(new, item)
        XCTAssertEqual(SpeechText.segments(new), SpeechText.segments(old))
    }
}
