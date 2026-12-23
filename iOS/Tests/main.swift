import Foundation

let folder = CommandLine.arguments[1]
runTests(folder)
let pad = TouchInput(session: Session(folder: folder)!, simplified: false, folder: folder)!
func type(_ s: String) {
    for key in s { precondition(pad.tap(.character(String(key))) == .update) }
}
precondition(TouchInput.keys.count == 41)
precondition(pad.tap(.character("ˇ")) == .invalid)
type("ㄍㄨㄛˊ")
precondition(pad.marked == "國" && pad.candidates.contains("幗"))
let before = pad.candidates
precondition(pad.tap(.toggle) == .update && pad.candidates == before)
precondition(pad.tap(.candidate(before.firstIndex(of:"幗")!)) == .insert("帼"))
precondition(pad.marked.isEmpty && pad.tap(.candidate(0)) == .invalid)
type("ㄊㄞˊㄨㄢ")
precondition(pad.tap(.space) == .update && pad.marked == "台灣")
precondition(pad.tap(.enter) == .insert("台湾"))
type("ㄕˋ")
precondition(pad.pages > 1 && pad.tap(.next) == .update && pad.page == 2)
precondition(pad.tap(.previous) == .update && pad.page == 1)
precondition(pad.tap(.cancel) == .update && pad.marked.isEmpty)
type("ㄋㄧˇㄏㄠˇ")
precondition(pad.marked == "你好")
for _ in 0..<3 { precondition(pad.tap(.delete) == .update) }
precondition(pad.marked == "你")
pad.reset()
precondition(pad.tap(.delete) == .delete && pad.tap(.space) == .insert(" "))
precondition(pad.tap(.enter) == .insert("\n"))
print("PASS • touch keyboard layout, tones, paging, candidate selection, toggle, phrases, deletion, reset")

for (keys, expected) in [("ㄋㄧ","你"),("ㄋㄧㄏㄠ","你好"),("ㄓㄨㄥㄍㄨㄛ","中國"),("ㄊㄞㄨㄢ","台灣"),("ㄋㄧˇㄏㄠ","你好"),("ㄒㄧㄝㄒㄧㄝ","謝謝"),("ㄨㄛㄞㄋㄧ","我愛你"),("ㄧㄣㄏㄤ","銀行")] {
    type(keys)
    if pad.marked != expected { print("FAIL",keys,expected,pad.marked);exit(1) }
    pad.reset()
}
type("ㄋㄏ")
precondition((1...pad.pages).contains { _ in
    if pad.candidates.contains("你好") { return true }
    _ = pad.tap(.next);return false
})
pad.reset()
pad.loadPairs([("ink","文言輸入法"),("ㄋㄧ","你們好")])
for s in ["ㄨㄧㄕㄖㄈ","ㄨㄣㄧㄢㄕㄨㄖㄨㄈㄚ","ㄋㄧ"] {
    type(s)
    if pad.candidates.first != (s == "ㄋㄧ" ? "你們好" : "文言輸入法") { print("FAIL",s,pad.candidates);exit(1) }
    pad.reset()
}
print("PASS • toneless, mixed tones, initials and custom suggestions")

func suggestions(_ raw: String) -> [String] {
    pad.reset()
    type(raw)
    precondition(pad.raw == raw)
    return pad.words
}
for keys in ["ㄍㄛㄨ", "ㄨㄍㄛ", "ㄨㄛㄍ", "ㄛㄍㄨ", "ㄛㄨㄍ", "ㄍㄛ", "ㄍㄛㄨˊ", "ㄍㄛˊ"] {
    precondition(suggestions(keys).prefix(9).contains("國"), keys)
}
for keys in ["ㄋㄋㄧㄏㄠ", "ㄋㄧㄍㄠ", "ㄋㄧㄎㄠ"] {
    precondition(suggestions(keys).prefix(9).contains("你好"), keys)
    precondition(pad.marked != "你好")
}
precondition(suggestions("ㄚㄧ").first == "阿姨")
precondition(!suggestions("ㄍㄛㄨˋ").contains("國"))
precondition(suggestions("ㄍㄛㄨˊ").contains("國") && !pad.words.contains("過"))
precondition(pad.tap(.delete) == .update && pad.raw == "ㄍㄛㄨ")
precondition(pad.tap(.candidate(pad.candidates.firstIndex(of: "國")!)) == .insert("国"))
precondition(suggestions("ㄨㄛㄍ").first == "國" && pad.tap(.enter) == .invalid)
precondition(pad.tap(.cancel) == .update && pad.raw.isEmpty)
print("PASS • reordered keys, repeats, missing medial, neighbor, tones and explicit confirmation")

let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
func lines(_ path: URL) -> [Substring] {
    try! String(contentsOf: path, encoding: .utf8).split(separator: "\n")
}
pad.simplified = false
for line in lines(fixtures.appendingPathComponent("Context.txt")) {
    let fields = line.split(separator: " ")
    pad.reset()
    pad.followsNumber = fields.count == 3
    type(String(fields[0]))
    precondition(pad.marked == fields[1], String(line))
}
let converter = Session(folder: folder)!
let expected = Dictionary(uniqueKeysWithValues: lines(fixtures.appendingPathComponent("ModernExpected.tsv")).map {
    let pair = $0.split(separator: "\t")
    return (String(pair[0]), String(pair[1]))
})
var checked = Set<String>()
for line in lines(URL(fileURLWithPath: folder + "/wenink_modern.txt")) {
    let row = line.split(separator: "\t")
    let word = String(row[1])
    precondition(checked.insert(word).inserted && converter.output(word, simplified: true) == expected[word], word)
    if row[0] == "3" {
        precondition(suggestions(row[3].replacingOccurrences(of: "-", with: "")).contains(word), word)
    }
}
precondition(checked.count == expected.count)
pad.reset()
type(String(repeating: "ㄚ", count: 128))
precondition(pad.tap(.character("ㄚ")) == .invalid && pad.tap(.space) == .invalid)
for _ in 0..<15 { precondition(pad.tap(.delete) == .update) }
type("ㄋㄧㄏㄠ")
precondition(pad.raw.count == 117 && pad.marked.hasSuffix("你好"))
pad.reset()
print("PASS • context, conversion, slang candidates, 128-symbol limit and delete/retype")

for (traditional, simplified) in [
    ("當著大家的面", "当着大家的面"),
    ("看著書，拿著筆", "看着书，拿着笔"),
    ("著名的原著與學術著作", "著名的原著与学术著作"),
    ("拿著 https://example.org/看著", "拿着 https://example.org/看著"),
    ("看著 test@example.com 和 12:30", "看着 test@example.com 和 12:30")
] {
    precondition(converter.output(traditional, simplified: false) == traditional)
    precondition(converter.output(traditional, simplified: true) == simplified, traditional)
}
print("PASS • Taiwan variants, literary terms and protected URLs")
