import Foundation

struct SpeechSegment: Equatable {
    let text: String
    let pause: TimeInterval
}

/// Spoken text is derived from a copy. The original references remain visible.
enum SpeechText {
    private static let books = [
        "Gen": "Genesis", "Ex": "Exodus", "Exod": "Exodus", "Lev": "Leviticus",
        "Num": "Numbers", "Deut": "Deuteronomy", "Josh": "Joshua", "Jg": "Judges",
        "Judg": "Judges", "Sam": "Samuel", "Ki": "Kings", "Chron": "Chronicles",
        "Neh": "Nehemiah", "Ps": "Psalm", "Psalms": "Psalm", "Prov": "Proverbs",
        "Eccl": "Ecclesiastes", "Song of Sol": "Song of Solomon", "Isa": "Isaiah",
        "Jer": "Jeremiah", "Lam": "Lamentations", "Ezek": "Ezekiel", "Dan": "Daniel",
        "Hos": "Hosea", "Obad": "Obadiah", "Mic": "Micah", "Nah": "Nahum",
        "Hab": "Habakkuk", "Zeph": "Zephaniah", "Hag": "Haggai", "Zech": "Zechariah",
        "Mal": "Malachi", "Matt": "Matthew", "Rom": "Romans", "Cor": "Corinthians",
        "Gal": "Galatians", "Eph": "Ephesians", "Phil": "Philippians", "Col": "Colossians",
        "Thess": "Thessalonians", "Tim": "Timothy", "Philem": "Philemon",
        "Heb": "Hebrews", "Jas": "James", "Pet": "Peter", "Rev": "Revelation"
    ]
    private static let bookPattern: String = {
        let names = Set(books.keys).union(books.values).union([
            "Ruth", "Ezra", "Esther", "Job", "Joel", "Amos", "Jonah", "Mark",
            "Luke", "John", "Acts", "Titus", "Jude"
        ])
        return #"\b(?:([123])\s+)?("# + names.sorted().joined(separator: "|") + #")\.?(?=\s+\d)"#
    }()

    private static let abbreviations = [
        (#"\bB\.C\.E\."#, "B C E"), (#"\bC\.E\."#, "C E"),
        (#"(?i)\be\.g\.,?"#, "for example,"), (#"(?i)\bi\.e\.,?"#, "that is,"),
        (#"(?i)(?:,\s*)?\bftn\."#, ""), (#"(?i)\bpar(s?)\.(?=\s+\d)"#, "paragraph$1"),
        (#"(?i)\bchap(s?)\.(?=\s+\d)"#, "chapter$1"), (#"(?i)\bvs(s?)\.(?=\s+\d)"#, "verse$1")
    ]
    private static let names = [
        "Habakkuk": "Ha-bak-kuk", "Philemon": "Fy-lee-mon", "Sennacherib": "Sen-nak-er-ib",
        "Hezekiah": "Hez-eh-kye-ah", "Zephaniah": "Zef-ah-nye-ah", "Jehoshaphat": "Jeh-hosh-ah-fat",
        "Nebuchadnezzar": "Neb-yoo-kad-nez-zer", "Melchizedek": "Mel-kiz-eh-dek",
        "Epaphroditus": "Ee-paf-roh-dye-tus", "Onesimus": "Oh-nes-ih-mus",
        "Laodicea": "Lay-od-ih-see-ah", "Thessalonica": "Thes-ah-loh-nye-kah"
    ]

    static func segments(_ reading: DailyReading) -> [SpeechSegment] {
        var result = [SpeechSegment(text: "Daily text for \(reading.day.heading).", pause: 0.5),
                      SpeechSegment(text: normalize(reading.scripture), pause: 0.85)]
        let chunks = split(normalize(reading.commentary, commentary: true))
        for (index, chunk) in chunks.enumerated() {
            let longerPause = ["?", "?”", ".”", ".\""].contains(where: chunk.hasSuffix)
            result.append(SpeechSegment(text: chunk, pause: index == chunks.count - 1 ? 0 : (longerPause ? 0.26 : 0.18)))
        }
        return result
    }

    static func normalize(_ raw: String, commentary: Bool = false) -> String {
        var value = raw.sub(#"[\x{200B}-\x{200D}\x{FEFF}]"#, "").sub(#"\s+"#, " ")
        if commentary {
            value = value.sub(#"(?i)\s+(?:(?:wp?|g)\d{2}(?:\.\d{2})?|lff|cl|rr|it-\d|jy|lvs?|od|kr|ia|bhs?|cf|jr|jd|ip-\d|dp|re|si|ws|ypq|yp\d)\s+\d.*$"#, "")
        }
        value = value.mapMatches(#"\([^()]*\)|\[[^\[\]]*\]"#) { group in
            let citation = #"(?i)\b\d+:\d+|\b(?:vss?\.?|verses?|chaps?\.?|chapters?)\s+\d+|"# + bookPattern
            return group[0].range(of: citation, options: .regularExpression) == nil ? group[0] : ""
        }
        value = value.sub(#"…|\.{3,}"#, ", ")
            .sub(#"([.!?]["”’]?)\s*[—–]\s*"#, "$1 ")
            .sub(#"(?<=\d)\s*[–—]\s*(?=\d)"#, "-")
            .sub(#"\s*[—–]\s*"#, ", ")
            .mapMatches(bookPattern) { match in
                let prefix = ["1": "First ", "2": "Second ", "3": "Third "][match[1]] ?? ""
                return prefix + (books[match[2]] ?? match[2])
            }
        for (pattern, replacement) in abbreviations { value = value.sub(pattern, replacement) }
        value = value.mapMatches(#"\b(Psalm )?(\d+):(\d+)((?:\s*[-,]\s*\d+(?![\d:]))*)"#) { parts in
            let chapter = (parts[1].isEmpty ? "chapter " : "Psalm ") + parts[2]
            let verses = (parts[3] + parts[4]).sub(#"\s*-\s*"#, " through ").components(separatedBy: ",").map {
                $0.trimmingCharacters(in: .whitespaces)
            }
            let list = verses.count > 1 ? verses.dropLast().joined(separator: ", ") + " and " + verses.last! : verses[0]
            return chapter + (parts[4].isEmpty ? ", verse " : ", verses ") + list
        }
        for (name, sound) in names { value = value.sub("(?i)\\b\(name)\\b", sound) }
        return value.sub("¶", "paragraph ").sub(#"\s+([,.;:!?])"#, "$1")
            .sub(#"\s+"#, " ").trimmingCharacters(in: .whitespaces)
    }

    static func split(_ text: String, target: Int = 260, limit: Int = 420) -> [String] {
        let sentences = text.sub(#"([.!?]["”’]?)\s+"#, "$1\n").split(separator: "\n")
        var chunks: [String] = []
        var current = ""
        for sentence in sentences {
            if !current.isEmpty, current.count + sentence.count + 1 > target {
                chunks.append(current)
                current = ""
            }
            var remainder = sentence
            while remainder.count > limit {
                let head = remainder.prefix(limit)
                let split = head.lastIndex(of: " ") ?? head.endIndex
                chunks.append(String(head[..<split]))
                remainder = remainder[split...].drop(while: \.isWhitespace)
            }
            current += (current.isEmpty ? "" : " ") + remainder
        }
        if !current.isEmpty { chunks.append(current) }
        return chunks
    }
}

private extension String {
    func sub(_ pattern: String, _ replacement: String) -> String {
        replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
    }

    func mapMatches(_ pattern: String, transform: ([String]) -> String) -> String {
        let regex = try! NSRegularExpression(pattern: pattern)
        let source = self as NSString
        let output = NSMutableString(string: self)
        for match in regex.matches(in: self, range: NSRange(location: 0, length: source.length)).reversed() {
            let groups = (0..<match.numberOfRanges).map { index -> String in
                let range = match.range(at: index)
                return range.location == NSNotFound ? "" : source.substring(with: range)
            }
            output.replaceCharacters(in: match.range, with: transform(groups))
        }
        return output as String
    }
}
