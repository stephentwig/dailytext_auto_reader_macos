import Foundation

/// A Gregorian calendar day in the reader's time zone. WOL uses a nominal
/// midnight UTC as a day label, so never convert its data-date to local time.
struct ReadingDay: Codable, Equatable, Sendable {
    let key: String
    let heading: String
    let source: URL

    init(_ date: Date = Date(), timeZone: TimeZone = .current) {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.calendar = Calendar(identifier: .gregorian)
        format.timeZone = timeZone
        format.dateFormat = "yyyy-MM-dd"
        key = format.string(from: date)
        format.dateFormat = "EEEE, MMMM d"
        heading = format.string(from: date)
        format.dateFormat = "yyyy/M/d"
        source = URL(string: "https://wol.jw.org/en/wol/h/r1/lp-e/" + format.string(from: date))!
    }
}

struct DailyReading: Codable, Equatable, Sendable {
    let day: ReadingDay
    let scripture: String
    let commentary: String
    // nil identifies readings cached before article links were stored.
    var articles: [WatchtowerReference]?

    var verse: String {
        guard let index = scripture.lastIndex(of: "—") else { return scripture }
        return scripture[..<index].trimmingCharacters(in: .whitespaces)
    }

    var reference: String? {
        guard let index = scripture.lastIndex(of: "—") else { return nil }
        return scripture[scripture.index(after: index)...].trimmingCharacters(in: CharacterSet(charactersIn: " ."))
    }
}

struct WatchtowerReference: Codable, Equatable, Identifiable, Sendable {
    let citation: String
    let url: URL
    var id: URL { url }
}

enum LibraryURL {
    static func resolve(_ path: String?, relativeTo base: URL) -> URL? {
        guard let path, !path.isEmpty,
              let url = URL(string: path, relativeTo: base)?.absoluteURL,
              url.scheme == "https", url.host == "wol.jw.org",
              url.user == nil, url.password == nil, url.port == nil else { return nil }
        return url
    }
}

enum ReadingFailure: LocalizedError {
    case server
    case missingDay
    case invalidPage

    var errorDescription: String? {
        switch self {
        case .server: "The library didn’t return a reading. Please try again."
        case .missingDay: "Today’s date was missing from the library page."
        case .invalidPage: "The library page didn’t have a complete scripture and commentary."
        }
    }
}

enum ReadingParser {
    static func parse(_ data: Data, for day: ReadingDay) throws -> DailyReading {
        guard let html = String(data: data, encoding: .utf8),
              let document = try? XMLDocument(xmlString: html, options: [.documentTidyHTML, .nodeLoadExternalEntitiesNever]) else {
            throw ReadingFailure.invalidPage
        }
        let datedSections = try document.nodes(forXPath: "//*[@data-date]")
        let scope: XMLNode
        if datedSections.isEmpty {
            scope = document
        } else {
            guard let section = datedSections.first(where: { node in
                let stamp = (node as? XMLElement)?.attribute(forName: "data-date")?.stringValue
                return stamp?.hasPrefix(day.key) == true
            }) else { throw ReadingFailure.missingDay }
            scope = section
        }
        // Headers and paragraphs can be nested in different wrappers.
        let nodes = try scope.nodes(forXPath: ".//h2 | .//p").compactMap { $0 as? XMLElement }
        guard let header = nodes.firstIndex(where: { $0.name == "h2" && clean($0) == day.heading }) else {
            throw ReadingFailure.missingDay
        }

        var scripture = ""
        var paragraphs: [String] = []
        var references: [WatchtowerReference] = []
        for node in nodes.dropFirst(header + 1).prefix(while: { $0.name != "h2" }) {
            let classes = node.attribute(forName: "class")?.stringValue?.split(whereSeparator: \.isWhitespace) ?? []
            if classes.contains("themeScrp") {
                scripture = clean(node)
            } else if classes.contains("sb"), !scripture.isEmpty {
                let text = clean(node)
                if !text.isEmpty { paragraphs.append(text) }
                for case let link as XMLElement in try node.nodes(forXPath: ".//a[@href]") {
                    let citation = clean(link)
                    guard citation.range(of: #"^wp?\d{2}\b"#, options: [.caseInsensitive, .regularExpression]) != nil,
                          let url = LibraryURL.resolve(link.attribute(forName: "href")?.stringValue, relativeTo: day.source),
                          url.path.hasPrefix("/en/wol/pc/") || url.path.hasPrefix("/en/wol/d/"),
                          !references.contains(where: { $0.url == url }) else { continue }
                    references.append(WatchtowerReference(citation: citation, url: url))
                }
            }
        }
        guard !scripture.isEmpty, !paragraphs.isEmpty else { throw ReadingFailure.invalidPage }
        return DailyReading(day: day, scripture: scripture,
                            commentary: paragraphs.joined(separator: "\n\n"), articles: references)
    }

    static func clean(_ node: XMLNode) -> String {
        (node.stringValue ?? "")
            .replacingOccurrences(of: #"[\x{200B}-\x{200D}\x{FEFF}]"#, with: "", options: .regularExpression)
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

actor ReadingStore {
    static let shared = ReadingStore()

    private let cacheFile: URL
    private let download: @Sendable (ReadingDay) async throws -> Data

    init(directory: URL = URL.applicationSupportDirectory.appending(path: "DailyReader"),
         download: @escaping @Sendable (ReadingDay) async throws -> Data = { try await ReadingStore.fetch($0) }) {
        self.cacheFile = directory.appending(path: "reading.json")
        self.download = download
    }

    private static func fetch(_ day: ReadingDay) async throws -> Data {
        var request = URLRequest(url: day.source, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("text/html", forHTTPHeaderField: "Accept")
        request.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")
        request.setValue("https://wol.jw.org/", forHTTPHeaderField: "Referer")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
              http.url?.host == "wol.jw.org", data.count < 4_000_000 else { throw ReadingFailure.server }
        return data
    }

    func cached() -> DailyReading? {
        guard let data = try? Data(contentsOf: cacheFile) else { return nil }
        return try? JSONDecoder().decode(DailyReading.self, from: data)
    }

    func reading(for day: ReadingDay, refresh: Bool = false) async throws -> DailyReading {
        if !refresh, let existing = cached(), existing.day == day { return existing }
        let data = try await download(day)
        let reading = try ReadingParser.parse(data, for: day)
        try Task.checkCancellation()
        // A write failure shouldn't prevent a successful reading from being heard.
        do {
            try FileManager.default.createDirectory(at: cacheFile.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(reading).write(to: cacheFile, options: .atomic)
        } catch {
            NSLog("Daily Reader cache write failed: %@", error.localizedDescription)
        }
        return reading
    }
}
