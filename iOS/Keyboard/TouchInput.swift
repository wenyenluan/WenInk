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

    private let session: Session
    var simplified: Bool
    var marked: String { session.marked }
    var candidates: [String] { Array(session.visible) }
    var pages: Int { (session.choices.count + 8) / 9 }
    var page: Int { session.page / 9 + 1 }
    var pending: Bool { !session.pendingReading.isEmpty }

    init(session: Session, simplified: Bool) {
        self.session = session
        self.simplified = simplified
    }

    enum Tap {
        case character(String), candidate(Int), space, enter, delete, cancel, previous, next, toggle
    }
    enum Result: Equatable { case update, insert(String), delete, invalid }

    func reset() { session.cancel() }

    private func suggest() {
        if !pending && !marked.isEmpty {
            _ = session.key("down", simplified: false)
        }
    }

    func tap(_ action: Tap) -> Result {
        switch action {
        case .toggle:
            simplified.toggle()
        case .cancel:
            reset()
        case .delete:
            if marked.isEmpty { return .delete }
            _ = session.key("delete", simplified: false)
            suggest()
        case .previous, .next:
            guard pages > 1 else { return .update }
            if case .previous = action {
                _ = session.key("previous", simplified: false)
            } else {
                _ = session.key("next", simplified: false)
            }
        case .character(let glyph):
            guard let key = Self.keys[glyph] else { return .invalid }
            let tone = "3467".contains(key)
            if tone && !pending { return .invalid }
            session.dismissChoices()
            guard session.key(key, simplified: false) == .mark else { return .invalid }
            if tone && pending { return .invalid }
            suggest()
        case .space:
            if marked.isEmpty { return .insert(" ") }
            if !pending { return tap(.enter) }
            guard session.key(" ", simplified: false) == .mark else { return .invalid }
            suggest()
        case .enter:
            if marked.isEmpty { return .insert("\n") }
            guard case let .insert(text) = session.commit(simplified) else { return .invalid }
            return .insert(text)
        case .candidate(let slot):
            guard candidates.indices.contains(slot),
                  case let .insert(text) = session.key(String(slot+1), simplified: simplified)
            else { return .invalid }
            return .insert(text)
        }
        return .update
    }
}
