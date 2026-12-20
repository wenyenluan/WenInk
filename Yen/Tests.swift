import Foundation

func runTests(_ folder: String) {
    let s = Session(folder: folder, phrases: "燕字 ㄧㄢˋ-ㄗˋ\n")!
    func check(_ ok: Bool, line: Int = #line) {
        if !ok { print("Test failed on line \(line)"); exit(1) }
    }
    func type(_ keys: String) {
        for k in keys { check(s.key(String(k), simplified: true) == .mark) }
    }
    let mixed = "English 123.45，！？ https://example.org/臺灣?q=國 user+1@example.com"
    check(s.output("臺灣國語 " + mixed, simplified: true) == "台湾国语 " + mixed)
    check(s.output("臺灣 " + mixed, simplified: false) == "臺灣 " + mixed)
    type("eji")
    check(s.key("escape", simplified: true) == .mark && s.marked.isEmpty)
    check(s.commit(true) == .pass)
    type("eji6")
    check(s.marked == "國")
    type(" ")
    check(s.choices.contains("國") && !s.choices.contains("国"))
    guard let alt = s.choices.firstIndex(of: "幗"), alt < 9 else { print("Missing candidate"); exit(1) }
    check(s.key(String(alt+1), simplified: true) == .insert("帼"))
    check(s.marked.isEmpty && s.choices.isEmpty && s.commit(true) == .pass)
    type("w96j0 ")
    check(s.marked == "台灣")
    check(s.key("return", simplified: true) == .insert("台湾"))
    type("eji6")
    check(s.commit(false) == .insert("國"))
    type("eji6 ")
    check(s.key("escape", simplified: true) == .mark && s.commit(true) == .pass)
    type("u04y4")
    check(s.marked == "燕字")
    check(s.key("A", simplified: false) == .insertThenPass("燕字"))
    type("eji6 ")
    check(s.key("down", simplified: true) == .mark)
    check(s.key("up", simplified: true) == .mark)
    check(s.key("return", simplified: true) == .insert("国"))
    check(s.key("A", simplified: true) == .pass)
    type("eji6")
    check(s.key("delete", simplified: true) == .mark && s.marked.isEmpty)
    check(s.output("國，。！？「」123 @ABC", simplified: true) == "国，。！？「」123 @ABC")
    let domain = "WenInk.Tests." + UUID().uuidString
    let prefs = UserDefaults(suiteName: domain)!
    defer { prefs.removePersistentDomain(forName: domain) }
    var mode = OutputMode(defaults: prefs, appID: "A")
    mode.togglePin()
    mode.toggle()
    check(mode.simplified)
    mode.appID = "B"
    check(!mode.simplified)
    mode.appID = "A"
    mode.togglePin()
    check(!mode.simplified)
    print("PASS • OpenCC, mixed text, Zhuyin, selection, cancellation, commits, user phrases, app preferences")
}
