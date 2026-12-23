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
    mode.toggle()
    mode.appID = "B"
    mode.togglePin()
    mode.toggle()
    check(!mode.simplified && OutputMode(defaults: prefs, appID: "A").simplified)
    check(!OutputMode(defaults: prefs, appID: "B").simplified)
    let smart = Session(folder: folder, phrases: "燕字 ㄧㄢˋ-ㄗˋ\n", smart: true)!
    check(smart.predicting)
    func enter(_ keys: String) {
        for k in keys { check(smart.key(String(k), simplified: true) == .mark) }
    }
    for keys in ["sucl", "su3cl", "su3cl3"] {
        enter(keys)
        check(smart.marked == "你好" && smart.key("return", simplified: true) == .insert("你好"))
    }
    enter("sc")
    check(smart.choices.contains("你好"))
    check(smart.key("escape", simplified: true) == .mark && smart.commit(true) == .pass)
    enter("5j/eji")
    check(smart.marked == "中國" && smart.commit(true) == .insert("中国"))
    enter("w96j0 ")
    check(smart.commit(false) == .insert("台灣"))
    enter("u0y4")
    check(smart.commit(false) == .insert("燕字"))
    enter("eji6")
    check(smart.choices.contains("國") && !smart.choices.contains("国"))
    check(smart.key("down", simplified: true) == .mark && smart.selecting)
    check(smart.key("1", simplified: true) == .insert("国") && smart.marked.isEmpty)
    enter("sucl")
    check(smart.key("delete", simplified: false) == .mark && smart.preview == "ㄋㄧㄏ")
    smart.cancel()
    check(smart.key(" ", simplified: true) == .pass)
    enter("eij")
    check(smart.key("down", simplified: true) == .mark)
    guard let slot = smart.visible.firstIndex(of: "國") else { fatalError("Missing correction") }
    check(smart.key(String(slot+1), simplified: true) == .insert("国"))
    enter("aa") // legitimate double initials should remain editable
    check(smart.key("delete", simplified: true) == .mark && smart.preview == "ㄇ")
    smart.cancel()
    let protected = "https://example.org/台灣?詞=國語 測試@例子.tw"
    check(smart.output("聯絡 " + protected, simplified: true) == "联络 " + protected)
    print("PASS • Mac smart input, mixed tones, initials, user phrases, app isolation and URL protection")
    print("PASS • OpenCC, mixed text, Zhuyin, selection, cancellation, commits, user phrases, app preferences")
}
