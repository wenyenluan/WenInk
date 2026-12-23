import AppKit
import InputMethodKit

private final class Palette {
    let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: true)
    let label = NSTextField(labelWithString: "")
    var timer: Timer?
    init() {
        panel.level = .popUpMenu
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isExcludedFromWindowsMenu = true
        panel.isRestorable = false
        panel.hasShadow = true
        panel.backgroundColor = .windowBackgroundColor
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.maximumNumberOfLines = 0
        panel.contentView?.addSubview(label)
    }
    func hide() {
        timer?.invalidate()
        panel.orderOut(nil)
        label.stringValue = ""
    }
    func show(_ message: String, client: IMKTextInput?, transient: Bool) {
        timer?.invalidate()
        var rect = NSRect.zero
        client?.attributes(forCharacterIndex: 0, lineHeightRectangle: &rect)
        if rect == .zero { rect.origin = NSEvent.mouseLocation }
        guard let bounds = (NSScreen.screens.first { $0.frame.contains(rect.origin) } ?? NSScreen.main)?.visibleFrame else { return }
        label.stringValue = message
        label.sizeToFit()
        label.setFrameOrigin(NSPoint(x: 14, y: 9))
        let w = label.frame.width + 28, h = label.frame.height + 18
        let y = rect.minY - h - 5 >= bounds.minY ? rect.minY - h - 5 : rect.maxY + 5
        panel.setFrame(NSRect(x: max(bounds.minX, min(rect.minX, bounds.maxX-w)),
                              y: max(bounds.minY, min(y, bounds.maxY-h)), width: w, height: h), display: true)
        panel.orderFrontRegardless()
        if transient {
            timer = Timer.scheduledTimer(withTimeInterval: 1.1, repeats: false) { [weak self] _ in self?.hide() }
        }
    }
}

@objc(WenInkController)
final class WenInkController: IMKInputController {
    private var mode = OutputMode(defaults: .standard)
    private var english = false
    private var smart: Bool { !UserDefaults.standard.bool(forKey: "exactOnly") }
    private var session: Session?
    private let palette = Palette()
    private let replacement = NSRange(location: NSNotFound, length: NSNotFound)
    private var status: String { english ? "英  ABC" : mode.simplified ? "簡  简体输出" : "繁  繁體輸出" }

    override func activateServer(_ client: Any!) {
        (client as? IMKTextInput)?.overrideKeyboard(withKeyboardNamed: "com.apple.keylayout.US")
        mode.appID = (client as? IMKTextInput)?.bundleIdentifier() ?? NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        let path = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/WenInk/UserPhrases.txt")
        session = Session(folder: folder, phrases: try? String(contentsOf: path, encoding: .utf8), smart: smart)
        english = false
        if mode.pinned { refresh(client as? IMKTextInput) }
    }
    override func deactivateServer(_ client: Any!) {
        commitComposition(client)
        session = nil
        palette.hide()
    }
    override func commitComposition(_ client: Any!) {
        guard let session, let input = client as? IMKTextInput else { return }
        let effect = session.commit(mode.simplified)
        if effect == .reject {
            session.cancel()
            _ = deliver(.mark, to: input)
        } else { _ = deliver(effect, to: input) }
    }
    override func recognizedEvents(_ sender: Any!) -> Int { Int(NSEvent.EventTypeMask.keyDown.rawValue) }

    override func menu() -> NSMenu! {
        let menu = NSMenu()
        let item = menu.addItem(withTitle: mode.simplified ? "輸出簡體中文 ✓" : "輸出繁體中文 ✓",
                                action: #selector(toggleOutput(_:)), keyEquivalent: "g")
        item.keyEquivalentModifierMask = [.control,.command]
        let pin = menu.addItem(withTitle: "記住此 App 的繁簡設定", action: #selector(pinApp(_:)), keyEquivalent: "")
        pin.state = mode.pinned ? .on : .off
        let prediction = menu.addItem(withTitle: "智慧注音（可省略聲調）", action: #selector(togglePrediction(_:)), keyEquivalent: "")
        prediction.state = session?.predicting == true ? .on : .off
        let latin = menu.addItem(withTitle: "英文直通 ABC", action: #selector(toggleEnglish(_:)), keyEquivalent: "e")
        latin.keyEquivalentModifierMask = [.control,.command]
        latin.state = english ? .on : .off
        return menu
    }
    @objc func togglePrediction(_ sender: Any?) {
        guard session?.marked.isEmpty != false else { NSSound.beep(); return }
        UserDefaults.standard.set(smart, forKey: "exactOnly")
        palette.hide()
        activateServer(client())
    }
    @objc func toggleOutput(_ sender: Any?) {
        mode.toggle()
        refresh(client())
    }
    @objc func pinApp(_ sender: Any?) {
        mode.togglePin()
        refresh(client())
    }
    @objc func toggleEnglish(_ sender: Any?) {
        commitComposition(client())
        english.toggle()
        refresh(client())
    }
    private func refresh(_ input: IMKTextInput?) {
        var lines = [status]
        if let session, !session.choices.isEmpty {
            if let raw = session.preview {
                lines.append(raw + (session.selecting ? "  ·  1–9 選字" : "  ·  ↓ 選字"))
            }
            for i in session.visible.indices {
                lines.append((i == session.index ? "▸ " : "   ") + "\(i-session.page+1)   \(session.choices[i])")
            }
            lines.append("‹  \(session.page/9+1) / \((session.choices.count+8)/9)  ›")
        }
        palette.show(lines.joined(separator: "\n"), client: input, transient: lines.count == 1)
    }
    private func deliver(_ effect: Session.Effect, to input: IMKTextInput) -> Bool {
        switch effect {
        case .pass: return false
        case .reject: NSSound.beep()
        case .mark:
            let text = session?.marked ?? ""
            input.setMarkedText(text, selectionRange: NSRange(location: text.utf16.count, length: 0),
                                replacementRange: replacement)
            if session?.choices.isEmpty == false { refresh(input) } else { palette.hide() }
        case .insert(let text), .insertThenPass(let text):
            palette.hide()
            input.insertText(text, replacementRange: replacement)
            if case .insertThenPass = effect { return false }
        }
        return true
    }
    override func handle(_ event: NSEvent!, client: Any!) -> Bool {
        guard let event, event.type == .keyDown, let input = client as? IMKTextInput, let session else { return false }
        let flags = event.modifierFlags.intersection([.control,.command,.option,.shift])
        if flags == [.control,.command] {
            if event.keyCode == 5 { toggleOutput(nil); return true }
            if event.keyCode == 14 { toggleEnglish(nil); return true }
        }
        guard !english, flags.isDisjoint(with: [.command,.control,.option]) else { return false }
        if flags.contains(.shift) || event.modifierFlags.contains(.capsLock) {
            return deliver(session.commit(mode.simplified, passing: true), to: input)
        }
        let keys: [UInt16:String] = [36:"return",76:"return",53:"escape",51:"delete",123:"left",
                                     124:"right",125:"down",126:"up",116:"previous",121:"next"]
        guard let k = keys[event.keyCode] ?? event.characters, !k.isEmpty else { return false }
        // Only check the preceding character when starting ㄨ (e.g. 3碗).
        if session.preview == "", k == TouchInput.keys["ㄨ"] {
            let cursor = input.selectedRange().location
            if cursor != NSNotFound, cursor > 0 {
                let range = NSRange(location: cursor - 1, length: 1)
                session.setNumberContext(input.attributedSubstring(from: range)?.string.last?.isNumber == true)
            }
        }
        return deliver(session.key(k, simplified: mode.simplified), to: input)
    }
}
