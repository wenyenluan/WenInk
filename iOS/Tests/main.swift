import Foundation

let folder = CommandLine.arguments[1]
runTests(folder)
let pad = TouchInput(session: Session(folder: folder)!, simplified: false)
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
precondition(pad.tap(.delete) == .update && pad.marked == "你")
pad.reset()
precondition(pad.tap(.delete) == .delete && pad.tap(.space) == .insert(" "))
precondition(pad.tap(.enter) == .insert("\n"))
print("PASS • touch keyboard layout, tones, paging, candidate selection, toggle, phrases, deletion, reset")
