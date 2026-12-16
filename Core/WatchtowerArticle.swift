import Foundation

struct ArticlePicture: Equatable, Identifiable, Sendable {
    let url: URL
    let caption: String
    let description: String
    var id: URL { url }
}

struct WatchtowerArticle: Equatable, Sendable {
    let title: String
    let pictures: [ArticlePicture]

    static func parse(_ data: Data, source: URL) throws -> WatchtowerArticle {
        guard var html = String(data: data, encoding: .utf8) else { throw ReadingFailure.invalidPage }
        // Foundation's HTML tidy pass discards these HTML5 tags. Keep their
        // boundaries so captions stay with their figure and site icons stay out.
        html = html.replacingOccurrences(of: #"<(article|figure|figcaption)(?=[\s>])"#,
                                         with: #"<div data-reader="$1""#, options: .regularExpression)
            .replacingOccurrences(of: #"</(?:article|figure|figcaption)>"#, with: "</div>", options: .regularExpression)
        let doc = try XMLDocument(xmlString: html, options: [.documentTidyHTML, .nodeLoadExternalEntitiesNever])
        guard let article = try doc.nodes(forXPath: "//*[@data-reader='article' or @id='article']").first else {
            throw ReadingFailure.invalidPage
        }
        let title = try article.nodes(forXPath: ".//h1").first.map(ReadingParser.clean) ?? ""
        var pictures: [ArticlePicture] = []
        var seen: Set<URL> = []
        for figure in try article.nodes(forXPath: ".//*[@data-reader='figure']") {
            let caption = try figure.nodes(forXPath: ".//*[@data-reader='figcaption']").first.map(ReadingParser.clean) ?? ""
            for case let image as XMLElement in try figure.nodes(forXPath: ".//img") {
                let path = image.attribute(forName: "data-src")?.stringValue ?? image.attribute(forName: "src")?.stringValue
                guard let url = LibraryURL.resolve(path, relativeTo: source),
                      url.path.hasPrefix("/en/wol/mp/"), seen.insert(url).inserted else { continue }
                let alt = image.attribute(forName: "alt")?.stringValue ?? ""
                pictures.append(ArticlePicture(url: url, caption: caption, description: alt))
            }
        }
        return WatchtowerArticle(title: title, pictures: pictures)
    }
}

enum ArticleLoader {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.urlCache = URLCache(memoryCapacity: 8_000_000, diskCapacity: 64_000_000,
                                   directory: URL.cachesDirectory.appending(path: "DailyReader/Articles"))
        config.httpMaximumConnectionsPerHost = 3
        config.timeoutIntervalForRequest = 15
        return URLSession(configuration: config)
    }()

    static func article(_ reference: WatchtowerReference, refresh: Bool) async throws -> WatchtowerArticle {
        let data = try await fetch(reference.url, image: false, refresh: refresh)
        return try WatchtowerArticle.parse(data, source: reference.url)
    }

    static func image(_ url: URL, refresh: Bool) async throws -> Data {
        try await fetch(url, image: true, refresh: refresh)
    }

    private static func fetch(_ url: URL, image: Bool, refresh: Bool) async throws -> Data {
        guard LibraryURL.resolve(url.absoluteString, relativeTo: url) != nil else { throw ReadingFailure.server }
        let request = URLRequest(url: url, cachePolicy: refresh ? .reloadIgnoringLocalCacheData : .returnCacheDataElseLoad)
        let (data, response) = try await session.data(for: request)
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
              http.url?.host == "wol.jw.org", http.url?.scheme == "https",
              http.mimeType?.hasPrefix(image ? "image/" : "text/html") == true,
              data.count <= (image ? 12_000_000 : 4_000_000) else { throw ReadingFailure.server }
        return data
    }
}
