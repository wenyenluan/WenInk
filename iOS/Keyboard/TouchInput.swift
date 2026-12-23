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
                    // A supplied tone is a hard constraint, even against a context boost.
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
        followsNumber = false
        lex.clear()
    }

    var followsNumber = false
    private func refresh() {
        page = 1
        let predictions = matchingPhrases() + lex.predict(raw, followsNumber: followsNumber)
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
            if raw.isEmpty { followsNumber = false }
            refresh()
        case .previous: page = page > 1 ? page-1 : max(1,pages)
        case .next: page = page < pages ? page+1 : 1
        case .character(let glyph):
            guard Self.keys[glyph] != nil, raw.count < 128 else { return .invalid }
            if ReadingIndex.tones.contains(glyph) && !pending { return .invalid }
            raw += glyph
            refresh()
        case .space:
            if raw.isEmpty { return .insert(" ") }
            if !pending { return tap(.enter) }
            guard raw.count < 128 else { return .invalid }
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
    private let context: WordContext?
    let count: Int
    private(set) var reverse = [Character:String]()
    struct Hit {
        let word: String
        let score: Double
        let last: String
        init(word: String, score: Double, last: String? = nil) {
            self.word = word
            self.score = score
            self.last = last ?? word
        }
    }
    // Only append, pop and reset can mutate raw. Keep paths by symbol count.
    private var prefixes = [Int:[Hit]]()
    func clear() { prefixes.removeAll(keepingCapacity: false) }

    init?(_ folder: String) {
        func load(_ name: String) -> Data? {
            try? Data(contentsOf: URL(fileURLWithPath: folder + "/" + name), options: .mappedIfSafe)
        }
        guard let data = load("data.txt"), let index = load("Readings.idx"), index.count >= 8 else { return nil }
        self.data = data
        self.index = index
        context = WordContext(load("wenink_context.idx"))
        count = Int(index.number(0))
        let start = 8 + count * 8
        guard index.number(4) == data.count, start <= index.count else { return nil }
        for line in String(decoding: index[start...], as: UTF8.self).split(separator: "\n") {
            if let c = line.first { reverse[c] = String(line.dropFirst(2)) }
        }
        guard let modern = load("wenink_modern.txt"), let pairs = load("wenink_bigram_boost.txt") else { return nil }
        for line in String(decoding: modern, as: UTF8.self).split(separator: "\n") {
            let row = line.split(separator: "\t")
            guard row.count == 4, let tier = Int(row[0]), (1...3).contains(tier) else { return nil }
            let word = String(row[1])
            let key = row[3].replacingOccurrences(of: "-", with: "")
            // Keep slang below ordinary words but eligible for context boosts.
            let score = [0.0, -4.1, -5.5, -8.5][tier]
            guard row[2].filter({ !Self.tones.contains($0) }) == row[3],
                  word.count == row[2].split(separator: "-").count else { return nil }

            additions[key, default: []].append("\(row[2]) \(word) \(score)")
        }
        for line in String(decoding: pairs, as: UTF8.self).split(separator: "\n") {
            let row = line.split(separator: " ")
            guard row.count == 3, let value = Double(row[2]) else { return nil }
            boosts[String(row[1]), default: []].append((String(row[0]), value))
        }
    }

    private var additions = [String:[String]]()
    private var boosts = [String:[(String,Double)]]()
    private static let foods: Set<String> = ["麵","牛肉麵","拉麵","湯","飯","粥","水","茶","豆漿","牛奶","飲料","米飯","麵線","雞湯","白飯"]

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
        func consider(_ line: String) {
            let row = line.split(separator: " ")
            guard row.count == 3, let score = Double(row[2]) else { return }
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
                    // A supplied tone is a hard constraint, even against a context boost.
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
        for entry in additions[key] ?? [] { consider(entry) }
        while lo < count && index.number(8+lo*8) == hash {
            let pos = Int(index.number(12+lo*8))
            lo += 1
            guard pos < data.count, let end = data[pos...].firstIndex(of: 10) else { continue }
            consider(String(decoding: data[pos..<end], as: UTF8.self))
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
        let length = raw.count
        let prefix = length <= 12 ? 0 : ((length-12)...(length-2)).first { prefixes[$0] != nil }
        guard let prefix else { return [] }
        let head = prefixes[prefix]?.first?.word ?? ""
        let input = Array(raw.dropFirst(prefix))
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

    // Local transitions only. Retain alternatives until the following word
    // disambiguates the boundary. Nothing survives a composition reset.
    private static let transitions: [String: [String: Double]] = {
        let people = ["我","你","他","她","我們","你們","他們","大家"]
        let modals = ["可以","能","要","想","需要","應該","會","請","不要"]
        let actions = ["給","幫","跟","用","看","說","學","試","問","做","改","確認","研究","討論",
                       "看看","處理","開發","檢查","更新","試試","試試看","組合","排列組合"]
        var table = [String: [String: Double]]()
        func prefer(_ left: [String], _ right: [String], _ weight: Double) {
            for a in left { for b in right { table[a, default: [:]][b] = weight } }
        }
        // Offset part of the 1.8 boundary cost for common conversational patterns.
        prefer(people, modals, 2.4)
        prefer(people + modals, ["先"], 2)
        prefer(["先"], actions + ["不要"], 1.65)
        prefer(modals, actions, 1)
        prefer(["幫","給","跟","請"], people, 0.7)
        prefer(actions + ["完成","好","行","對","真的","能","是","可以","有","知道"], ["嗎"], 0.7)
        prefer(["一下","之後","然後","稍後"], ["再","再跟","再來","再去"], 1.25)
        let adjectives = ["省","快","慢","好","新","貴","便宜"]
        prefer(["最","更","比較"], adjectives + adjectives.map { $0 + "的" }, 1.7)
        prefer(["做完","看完","聽完","用完","吃完","寫完"], ["記得","再","就","請"], 0.55)
        prefer(["好"], ["就"], 1.7)
        prefer(["就"], ["照","按","依","用"], 1.4)
        prefer(["方式","方法","這樣","那樣"], ["做"], 1.75)
        prefer(actions + ["好","行","走"], ["吧"], 1.6)
        prefer(actions + ["方法","方式","版本"], ["試試"], 1)
        prefer(["美國","日本","台灣","中國","歐洲","海外","國際"], ["市場","產業","企業"], 0.8)
        prefer(["借重","取決","有助","專注"], ["於"], 1.7)
        prefer(["品牌","公司","產品","客戶","平台"], ["與"], 0.5)
        prefer(["從零"], ["到","開始","起步"], 1.5)
        // Classifiers, completed actions and colloquial comparisons.
        prefer(["那","這","哪","每"], ["家","間","位","件","杯","本","次"], 1.1)
        prefer(["進去","出去","回來","一起","先"], ["吃完","看完","做完","買完","喝完"], 1.6)
        prefer(["價格","價錢","費用","車票","房租"], ["又","太","很","比較"], 1.8)
        prefer(["又","太","很"], adjectives, 1.65)
        prefer(["茶","奶茶","咖啡","早餐","麵包","水果","牛奶","雞排"], ["跟","與","和"], 1.2)
        prefer(["好","壞"], ["心情","習慣","消息","天氣","運氣"], 0.6)
        prefer(["不要","不會","不想","不能","不必","不用"], ["再","再去","再來","再說"], 1.4)
        prefer(["新開","新買","新建","新做","新來"], ["的"], 1.25)
        prefer(["當","吃","買","做"], ["早餐","午餐","晚餐","宵夜","點心"], 1.75)
        return table
    }()

    func predict(_ raw: String, followsNumber: Bool) -> [String] {
        if raw.isEmpty { clear(); return [] }
        let length = raw.count
        prefixes[length + 1] = nil
        prefixes[length] = nil
        var hits = matches(raw, initials:true)
        // Limit lookup to the longest indexed suffix, even for long runs.
        for prefix in max(1, length - 24)..<length {
            guard let heads = prefixes[prefix] else { continue }
            let suffix = String(raw.suffix(length - prefix))
            if Self.tones.contains(suffix.first!) { continue }
            let options = heads.map { ($0, Self.transitions[$0.last]) }
            for tail in matches(suffix, initials:false) {
                var winner: Hit?
                let pairs = boosts[tail.word] ?? []
                let food = Self.foods.contains(tail.word)
                for (head, weights) in options {
                    var score = head.score + tail.score - 1.8 + (weights?[tail.word] ?? 0)
                    score += context?.bonus(head.last, tail.word) ?? 0
                    for (left, value) in pairs where head.word.hasSuffix(left) { score += value }
                    if food && head.last == "碗" {
                        let number = head.word.dropLast().last
                        if number.map({ "一二兩三四五六七八九十百千萬幾半".contains($0) }) ?? followsNumber {
                            score += 9
                        }
                    }
                    if score > (winner?.score ?? -.infinity) {
                        winner = Hit(word:head.word + tail.word, score:score, last:tail.word)
                    }
                }
                if let winner { hits.append(winner) }
            }
        }
        hits.sort { $0.score == $1.score ? $0.word < $1.word : $0.score > $1.score }
        var endings = Set<String>()
        var paths = [Hit]()
        for hit in hits where endings.insert(hit.last).inserted {
            paths.append(hit)
            if paths.count == 4 { break }
        }
        if let bowl = hits.first(where: { $0.last == "碗" }), !endings.contains("碗") { paths.append(bowl) }
        if !paths.isEmpty { prefixes[length] = paths }
        // Only promote an untoned final question particle in the displayed list.
        // Continuing the sentence must not carry the question bias forward.
        if raw.hasSuffix("ㄇㄚ"), let first = hits.first, !first.word.hasSuffix("嗎"),
           let question = hits.firstIndex(where: {
               $0.score >= first.score - 0.85 && $0.word.hasSuffix("嗎") &&
               ($0.word.contains("可以") || $0.word.contains("能不能"))
           }) {
            hits.insert(hits.remove(at: question), at: 0)
        }
        return hits.map(\.word)
    }

}

private extension Data {
    func number(_ i: Int) -> UInt32 {
        withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(fromByteOffset:i,as:UInt32.self)) }
    }
}

// Optional read-only table built by Resources/context.py. An older resource
// bundle without the table retains the original ranking.
private struct WordContext {
    let data: Data
    let count: Int

    init?(_ data: Data?) {
        guard let data, data.count >= 8, data.starts(with: "WIC1".utf8) else { return nil }
        count = Int(data.number(4))
        guard data.count == 8 + count * 8 else { return nil }
        self.data = data
    }

    func bonus(_ previous: String, _ word: String) -> Double {
        // Single-character prefixes were too ambiguous in the evaluation.
        let left = previous.utf8.count
        guard (left == 6 || left == 9), left + word.utf8.count <= 12 else { return 0 }
        var key: UInt64 = 0
        for part in [previous, word] {
            for c in part.unicodeScalars {
                guard (0x4E00...0x9FFF).contains(c.value) else { return 0 }
                key = key * 21000 + UInt64(c.value - 0x4DFF)
            }
        }
        return data.withUnsafeBytes { bytes in
            var lo = 0, hi = count
            while lo < hi {
                let mid = (lo + hi) / 2
                let record = UInt64(littleEndian: bytes.loadUnaligned(fromByteOffset: 8 + mid * 8, as: UInt64.self))
                let candidate = record >> 6
                if candidate == key { return Double(min(record & 63, 12)) / 12 }
                if candidate < key { lo = mid + 1 } else { hi = mid }
            }
            return 0
        }
    }
}
