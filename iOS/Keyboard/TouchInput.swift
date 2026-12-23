import Foundation

/// Keep unfinished text in the extension. Only a confirmed string crosses into the host.
final class TouchInput {
    static let rows = [
        ("ㄅㄉˇˋㄓˊ˙ㄚㄞㄢㄦ", "1234567890-"),
        ("ㄆㄊㄍㄐㄔㄗㄧㄛㄟㄣ", "qwertyuiop"),
        ("ㄇㄋㄎㄑㄕㄘㄨㄜㄠㄤ", "asdfghjkl;"),
        ("ㄈㄌㄏㄒㄖㄙㄩㄝㄡㄥ", "zxcvbnm,./")
    ]
    static let keys = Dictionary(uniqueKeysWithValues: rows.flatMap { row in
        zip(row.0, row.1).map { (String($0.0), String($0.1)) }
    })

    private let output: (String, Bool) -> String
    private let lex: ReadingIndex
    private(set) var raw = ""
    private(set) var words = [String]()
    private var best = ""
    private var personal = [String: [String]]()
    var simplified: Bool
    var preview: String { best.isEmpty ? raw : best + "  ·  " + raw }
    var marked: String { best.isEmpty ? raw : best }
    var candidates: [String] { Array(words.dropFirst((page-1)*9).prefix(9)) }
    var pages: Int { (words.count + 8) / 9 }
    private(set) var page = 1
    var pending: Bool { raw.last.map { !ReadingIndex.tones.contains($0) } ?? false }

    init?(session: Session, simplified: Bool, folder: String) {
        guard let lex = ReadingIndex(folder) else { return nil }
        self.lex = lex
        self.output = session.output
        self.simplified = simplified
    }

    // The Mac adapter owns this pad. Capture only the converter, not the adapter.
    init?(folder: String, output: @escaping (String, Bool) -> String, phrases: String?) {
        guard let lex = ReadingIndex(folder) else { return nil }
        self.lex = lex
        self.output = output
        simplified = false
        for line in (phrases ?? "").split(separator: "\n") {
            let fields = line.split(whereSeparator: { $0.isWhitespace })
            guard fields.count >= 2, !fields[0].hasPrefix("#") else { continue }
            let sounds = fields[1].split(separator: "-").map { part in
                ReadingIndex.tones.contains(part.last!) ? String(part) : String(part) + "ˉ"
            }
            let key = sounds.joined().filter { !ReadingIndex.tones.contains($0) }
            if !key.isEmpty { userWords[key, default: []].append((sounds, String(fields[0]))) }
        }
    }

    private var userWords = [String: [([String], String)]]()
    private func matchingPhrases() -> [String] {
        let key = raw.filter { !ReadingIndex.tones.contains($0) }
        return (userWords[key] ?? []).compactMap { sounds, word in
            var rest = raw[...]
            for sound in sounds {
                guard rest.hasPrefix(sound.dropLast()) else { return nil }
                rest = rest.dropFirst(sound.count - 1)
                if let tone = rest.first, ReadingIndex.tones.contains(tone) {
                    guard tone == sound.last else { return nil }
                    rest = rest.dropFirst()
                }
            }
            return rest.isEmpty ? word : nil
        }
    }

    enum Tap {
        case character(String), candidate(Int), space, enter, delete, cancel, previous, next, toggle
    }
    enum Result: Equatable { case update, insert(String), delete, invalid }

    // UILexicon also supplies ordinary names and words. Only index distinct pairs.
    func loadPairs(_ pairs: [(String,String)]) {
        personal.removeAll()
        for (key, value) in pairs where !key.isEmpty && key != value && !value.isEmpty && value.count <= 64 {
            if key.allSatisfy({ Self.keys[String($0)] != nil }) {
                personal[key, default: []].insert(value, at: 0)
            }
            let parts = value.compactMap { lex.reverse[$0] }
            guard parts.count == value.count else { continue }
            personal[parts.joined(), default: []].append(value)
            personal[String(parts.compactMap(\.first)), default: []].append(value)
        }
        refresh()
    }

    func reset() {
        raw = ""; best = ""; words = []; page = 1
        lex.clear()
    }

    private func refresh() {
        page = 1
        let predictions = matchingPhrases() + lex.predict(raw)
        best = predictions.first ?? ""
        var seen = Set<String>()
        words = ((personal[raw] ?? []) + predictions).filter { seen.insert($0).inserted }
        let corrections = lex.suggestions(raw).filter { seen.insert($0).inserted }
        // Reserve at most four preview slots. Return still uses the exact path.
        words.insert(contentsOf: corrections.prefix(4), at: min(5, words.count))
        words.append(contentsOf: corrections.dropFirst(4))
    }

    private func insert(_ word: String) -> Result {
        let result = output(word, simplified)
        reset()
        return .insert(result)
    }

    func tap(_ action: Tap) -> Result {
        switch action {
        case .toggle: simplified.toggle()
        case .cancel: reset()
        case .delete:
            guard !raw.isEmpty else { return .delete }
            raw.removeLast()
            refresh()
        case .previous: page = page > 1 ? page-1 : max(1,pages)
        case .next: page = page < pages ? page+1 : 1
        case .character(let glyph):
            guard Self.keys[glyph] != nil, raw.count < 64 else { return .invalid }
            if ReadingIndex.tones.contains(glyph) && !pending { return .invalid }
            raw += glyph
            refresh()
        case .space:
            if raw.isEmpty { return .insert(" ") }
            if !pending { return tap(.enter) }
            raw += "ˉ"
            refresh()
            if words.isEmpty { raw.removeLast(); refresh(); return .invalid }
        case .enter:
            if raw.isEmpty { return .insert("\n") }
            guard !best.isEmpty else { return .invalid }
            return insert(best)
        case .candidate(let slot):
            guard candidates.indices.contains(slot) else { return .invalid }
            return insert(candidates[slot])
        }
        return .update
    }
}

// Read only the rows matching a phonetic key. Hash hits must also match the
// spelling and every supplied tone. The sorted offset file is built offline.
private final class ReadingIndex {
    static let tones = "ˉˊˇˋ˙"
    let data, index: Data
    let count: Int
    private(set) var reverse = [Character:String]()
    struct Hit {
        let word: String
        let score: Double
    }
    private var prefixes = [String:Hit]()
    func clear() { prefixes.removeAll(keepingCapacity: false) }

    init?(_ folder: String) {
        func load(_ name: String) -> Data? {
            try? Data(contentsOf: URL(fileURLWithPath: folder + "/" + name), options: .mappedIfSafe)
        }
        guard let data = load("data.txt"), let index = load("Readings.idx"), index.count >= 8 else { return nil }
        self.data = data
        self.index = index
        count = Int(index.number(0))
        let start = 8 + count * 8
        guard index.number(4) == data.count, start <= index.count else { return nil }
        for line in String(decoding: index[start...], as: UTF8.self).split(separator: "\n") {
            if let c = line.first { reverse[c] = String(line.dropFirst(2)) }
        }
    }

    private func matches(_ raw: String, initials: Bool, span: Range<Int>? = nil) -> [Hit] {
        let key = raw.filter { !Self.tones.contains($0) }
        guard !key.isEmpty else { return [] }
        let hash = key.utf8.reduce(UInt32(2166136261)) { ($0 ^ UInt32($1)) &* 16777619 }
        var lo = 0, hi = count
        while lo < hi {
            let mid = (lo + hi) / 2
            if index.number(8+mid*8) < hash { lo = mid+1 } else { hi = mid }
        }
        var result = [Hit]()
        while lo < count && index.number(8+lo*8) == hash {
            let pos = Int(index.number(12+lo*8))
            lo += 1
            guard pos < data.count, let end = data[pos...].firstIndex(of: 10) else { continue }
            let row = String(decoding: data[pos..<end], as: UTF8.self).split(separator: " ")
            guard row.count == 3, let score = Double(row[2]) else { continue }
            var rest = raw[...]
            let parts = row[0].split(separator: "-")
            var aligned = span == nil
            for part in parts {
                let toned = Self.tones.contains(part.last!)
                let sound = toned ? part.dropLast() : part
                guard rest.hasPrefix(sound) else { rest = "!"; break }
                if let span, raw.count - rest.count == span.lowerBound && sound.count == span.count {
                    aligned = true
                }
                rest = rest.dropFirst(sound.count)
                if let tone = rest.first, Self.tones.contains(tone) {
                    guard tone == (toned ? part.last! : "ˉ") else { rest = "!"; break }
                    rest = rest.dropFirst()
                }
            }
            if rest.isEmpty && aligned {
                result.append(Hit(word:String(row[1]),score:score))
            } else if initials && raw == key && String(parts.compactMap(\.first)) == key {
                result.append(Hit(word:String(row[1]),score:score - 9))
            }
        }
        return result
    }

    // One edit per lookup. Never feed corrections back into the exact path or
    // automatic commit. Tone markers are fixed boundaries, not editable keys.
    private static let neighbors: [Character: [Character]] = {
        var positions = [(Character, Int, Int)]()
        for (row, keys) in TouchInput.rows.enumerated() {
            for (col, ch) in keys.0.enumerated() where !tones.contains(ch) {
                positions.append((ch, row, col * 10 + [0, 4, 7, 0][row]))
            }
        }
        var result = [Character: [Character]]()
        for (ch, y, x) in positions {
            for (other, row, col) in positions where ch != other && abs(y-row) <= 1 && abs(x-col) <= 10 {
                result[ch, default: []].append(other)
            }
        }
        // ㄍ and ㄏ are two rows apart, explicitly support ㄋㄧㄍㄠ.
        result["ㄍ", default: []].append("ㄏ")
        result["ㄏ", default: []].append("ㄍ")
        return result
    }()

    private static func kind(_ ch: Character) -> Int {
        if ("ㄅ"..."ㄙ").contains(ch) { return 0 }
        if "ㄧㄨㄩ".contains(ch) { return 1 }
        if ("ㄚ"..."ㄦ").contains(ch) { return 2 }
        return 3
    }

    func suggestions(_ raw: String) -> [String] {
        // Limit work on long compositions to the final word.
        guard raw.count >= 2 else { return [] }
        let prefix = raw.count <= 12 ? "" : prefixes.keys.filter {
            $0.count < raw.count - 1 && raw.count - $0.count <= 12 && raw.hasPrefix($0)
        }.min(by: { $0.count < $1.count })
        guard let prefix else { return [] }
        let head = prefixes[prefix]?.word ?? ""
        let input = Array(raw.dropFirst(prefix.count))
        let kinds = input.map(Self.kind)
        var visited = Set([String(input)])
        var scores = [String: Double]()
        func tryEdit(_ range: Range<Int>, _ replacement: [Character], cost: Double, syllable: Bool = false) {
            var edited = input
            edited.replaceSubrange(range, with: replacement)
            let spelling = String(edited)
            guard syllable || visited.insert(spelling).inserted else { return }
            let span = syllable ? range.lowerBound..<(range.lowerBound + replacement.count) : nil
            for hit in matches(spelling, initials: false, span: span) {
                scores[hit.word] = max(scores[hit.word] ?? -.infinity, hit.score - cost + (syllable && range.count == 3 ? 5 : 0))
            }
        }
        let allowNeighbors = input.count >= 3 && kinds.filter { $0 < 3 }.count >= 2
        for i in input.indices where kinds[i] < 3 {
            let ch = input[i]
            if i > 0 && input[i-1] == ch {
                tryEdit(i..<(i+1), [], cost: 0)
            }
            for length in [2, 3] where i + length <= input.count {
                let range = i..<(i+length)
                let slots = kinds[range]
                guard !slots.contains(3), Set(slots).count == length else { continue }
                let sorted = input[range].sorted { Self.kind($0) < Self.kind($1) }
                if !input[range].elementsEqual(sorted) {
                    tryEdit(range, sorted, cost: 0.3, syllable: true)
                }
                if length == 2 && kinds[i] == 0 && kinds[i+1] == 2 {
                    for medial in "ㄧㄨㄩ" {
                        tryEdit(range, [ch, medial, input[i+1]], cost: 1, syllable: true)
                    }
                }
            }
            if allowNeighbors {
                for nearby in Self.neighbors[ch] ?? [] {
                    tryEdit(i..<(i+1), [nearby], cost: 2)
                }
            }
        }
        return scores.keys.sorted {
            scores[$0]! == scores[$1]! ? $0 < $1 : scores[$0]! > scores[$1]!
        }.prefix(12).map { head + $0 }
    }

    // Keep the best path up to each boundary and rank alternate endings.
    func predict(_ raw: String) -> [String] {
        if raw.isEmpty { clear(); return [] }
        prefixes = prefixes.filter { raw.hasPrefix($0.key) && $0.key != raw }
        var hits = matches(raw, initials:true)
        for (prefix, head) in prefixes {
            let suffix = String(raw.dropFirst(prefix.count))
            if suffix.count > 24 || Self.tones.contains(suffix.first!) { continue }
            for tail in matches(suffix, initials:false) {
                hits.append(Hit(word:head.word + tail.word, score:head.score + tail.score - 1.8))
            }
        }
        hits.sort { $0.score == $1.score ? $0.word < $1.word : $0.score > $1.score }
        prefixes[raw] = hits.first
        return hits.map(\.word)
    }
}

private extension Data {
    func number(_ i: Int) -> UInt32 {
        withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(fromByteOffset:i,as:UInt32.self)) }
    }
}
