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
