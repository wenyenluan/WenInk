import Foundation

struct OutputMode {
    let defaults: UserDefaults
    var appID: String?
    private var key: String? { appID.map { "output.app." + $0 } }
    var pinned: Bool { key.map { defaults.object(forKey: $0) != nil } ?? false }
    var simplified: Bool { defaults.bool(forKey: pinned ? key! : "output.default") }
    func toggle() { defaults.set(!simplified, forKey: pinned ? key! : "output.default") }
    func togglePin() {
        guard let key else { return }
        if pinned { defaults.removeObject(forKey: key) }
        else { defaults.set(simplified, forKey: key) }
    }
}

final class Session {
    private let grid: YTGrid
    private let converter: YTConverter
    private(set) var choices = [String]()
    private(set) var index = 0
    private var pad: TouchInput?
    private(set) var selecting = false
    func setNumberContext(_ value: Bool) { pad?.followsNumber = value }
    var predicting: Bool { pad != nil }
    var marked: String { pad?.marked ?? (grid.text + grid.reading) }
    var preview: String? { pad?.raw }
    private static let glyphs = Dictionary(uniqueKeysWithValues: TouchInput.keys.map { ($1, $0) })
    var pendingReading: String { grid.reading }
    func dismissChoices() { choices = []; index = 0 }
    var page: Int { index / 9 * 9 }
    var visible: ArraySlice<String> { choices.dropFirst(page).prefix(9) }

    init?(folder: String, phrases: String? = nil, smart: Bool = false) {
        guard let g = YTGrid(dataPath: folder + "/data.txt", phrases: phrases),
              let c = YTConverter(folder: folder) else { return nil }
        grid = g
        converter = c
        if smart {
            pad = TouchInput(folder: folder, output: { [weak self] word, simplified in
                self?.output(word, simplified: simplified) ?? word
            }, phrases: phrases)
        }
    }

    // Protect addresses including internationalized path and mailbox components.
    private static let protected = try! NSRegularExpression(
        pattern: #"(?i)(?:[a-z][a-z0-9+.-]*://|www\.)[^\s，。！？「」]+|[\p{L}\d._%+-]+@[\p{L}\d.-]+\.[\p{L}]{2,}|(?:[a-z0-9-]+\.)+[a-z]{2,}(?:/[^\s，。！？「」]*)?"#)
    func output(_ input: String, simplified: Bool) -> String {
        guard simplified else { return input }
        let source = input as NSString
        var start = 0
        var result = ""
        for match in Self.protected.matches(in: input, range: NSRange(location: 0, length: source.length)) {
            result += converter.simplify(source.substring(with: NSRange(location: start, length: match.range.location-start)))
            result += source.substring(with: match.range)
            start = NSMaxRange(match.range)
        }
        return result + converter.simplify(source.substring(from: start))
    }

    enum Effect: Equatable {
        case pass, mark, reject, insert(String), insertThenPass(String)
    }

    func cancel() {
        choices = []
        index = 0
        selecting = false
        pad?.reset()
        grid.reset()
    }

    func commit(_ simplified: Bool, passing: Bool = false) -> Effect {
        guard !marked.isEmpty else { return .pass }
        if let pad {
            pad.simplified = simplified
            guard case let .insert(text) = pad.tap(.enter) else { return .reject }
            cancel()
            return passing ? .insertThenPass(text) : .insert(text)
        }
        guard grid.finish() else { return .reject }
        let text = output(grid.text, simplified: simplified)
        cancel()
        return passing ? .insertThenPass(text) : .insert(text)
    }

    func key(_ k: String, simplified: Bool) -> Effect {
        if k == "escape" {
            guard !marked.isEmpty else { return .pass }
            cancel()
            return .mark
        }
        if let pad, !selecting || k == "delete" {
            let tap: TouchInput.Tap
            if k == "delete" {
                guard !marked.isEmpty else { return .pass }
                tap = .delete
            } else if k == "return" {
                return commit(simplified)
            } else if k == "down" || (k == " " && !pad.pending) {
                guard !choices.isEmpty else { return marked.isEmpty ? .pass : .reject }
                selecting = true
                return .mark
            } else if k == " " {
                tap = .space
            } else if let glyph = Self.glyphs[k] {
                if marked.isEmpty && "ˇˋˊ˙".contains(glyph) { return .pass }
                tap = .character(glyph)
            } else {
                return commit(simplified, passing: true)
            }
            guard pad.tap(tap) == .update else { return .reject }
            selecting = false
            choices = pad.words
            index = 0
            return .mark
        }
        if k == "delete" {
            guard !marked.isEmpty else { return .pass }
            choices = []
            grid.erase()
            return .mark
        }
        if !choices.isEmpty {
            switch k {
            case "right", "down": index = (index + 1) % choices.count
            case "left", "up": index = (index + choices.count - 1) % choices.count
            case " ", "next": index = page + 9 < choices.count ? page + 9 : 0
            case "previous": index = page >= 9 ? page - 9 : (choices.count-1)/9*9
            default:
                if k != "return" {
                    guard let n = Int(k), (1...9).contains(n), page+n <= choices.count else { return .reject }
                    index = page+n-1
                }
                if pad != nil {
                    let word = output(choices[index], simplified: simplified)
                    cancel()
                    return .insert(word)
                }
                guard grid.select(index) else { return .reject }
                return commit(simplified)
            }
            return .mark
        }
        if k == "return" { return commit(simplified) }
        if k == " " && !grid.reading.isEmpty { return grid.finish() ? .mark : .reject }
        if [" ", "down"].contains(k) && !marked.isEmpty {
            guard grid.finish() else { return .reject }
            choices = grid.choices
            index = 0
            return .mark
        }
        if k.utf8.count == 1, let byte = k.utf8.first, grid.typeKey(byte) { return .mark }
        return commit(simplified, passing: true)
    }
}
