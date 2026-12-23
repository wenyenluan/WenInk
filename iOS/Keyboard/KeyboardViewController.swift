import UIKit

final class KeyboardViewController: UIInputViewController {
    private let ink = UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0.51, green: 0.88, blue: 0.82, alpha: 1)
        : UIColor(red: 0.04, green: 0.34, blue: 0.32, alpha: 1) }
    private let preview = UILabel()
    private let mode = UIButton(type: .system)
    private let space = UIButton(type: .system)
    private let enter = UIButton(type: .system)
    private let globe = UIButton(type: .system)
    private let previous = UIButton(type: .system)
    private let nextPage = UIButton(type: .system)
    private var slots = [UIButton]()
    private var height: NSLayoutConstraint!
    private var pad: TouchInput?
    private let preference = "simplifiedOutput"

    private func row(_ items: [UIView], equal: Bool = true) -> UIStackView {
        let bar = UIStackView(arrangedSubviews: items)
        bar.spacing = 4
        bar.distribution = equal ? .fillEqually : .fill
        bar.semanticContentAttribute = .forceLeftToRight
        return bar
    }

    private func style(_ b: UIButton, _ title: String, _ tap: TouchInput.Tap? = nil, size: CGFloat = 17) {
        b.backgroundColor = .secondarySystemGroupedBackground
        b.setTitle(title, for: .normal)
        b.setTitleColor(.label, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: size, weight: .medium)
        b.titleLabel?.adjustsFontSizeToFitWidth = true
        b.titleLabel?.minimumScaleFactor = 0.48
        b.layer.cornerRadius = 6
        b.layer.cornerCurve = .continuous
        b.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        if let tap {
            b.addAction(UIAction { [weak self] _ in self?.send(tap) }, for: .touchUpInside)
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        if let folder = Bundle.main.resourcePath, let engine = Session(folder: folder) {
            pad = TouchInput(session: engine, simplified: UserDefaults.standard.bool(forKey: preference), folder: folder)
            requestSupplementaryLexicon { [weak self] lexicon in
                let pairs = lexicon.entries.map { ($0.userInput, $0.documentText) }
                DispatchQueue.main.async {
                    self?.pad?.loadPairs(pairs)
                    self?.render()
                }
            }
        }
        let board = UIStackView()
        board.axis = .vertical
        board.spacing = 5
        board.distribution = .fillEqually
        board.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(board)
        height = view.heightAnchor.constraint(equalToConstant: 304)
        height.priority = UILayoutPriority(999)
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([height,
            board.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 4),
            board.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -4),
            board.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            board.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -4)])

        style(mode, "繁", .toggle)
        mode.setTitleColor(ink, for: .normal)
        mode.widthAnchor.constraint(equalToConstant: 46).isActive = true
        preview.font = .systemFont(ofSize: 18, weight: .medium)
        preview.lineBreakMode = .byTruncatingHead
        preview.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        preview.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let cancel = UIButton(type: .system)
        style(cancel, "清除", .cancel, size: 15)
        cancel.widthAnchor.constraint(equalToConstant: 54).isActive = true
        board.addArrangedSubview(row([mode, preview, cancel], equal: false))

        style(previous, "‹", .previous, size: 24)
        style(nextPage, "›", .next, size: 24)
        previous.accessibilityLabel = "上一頁"
        nextPage.accessibilityLabel = "下一頁"
        slots = (0..<9).map { i in
            let b = UIButton(type: .system)
            style(b, "", .candidate(i))
            return b
        }
        let strip = UIScrollView()
        strip.showsHorizontalScrollIndicator = false
        let items = row(slots, equal: false)
        items.translatesAutoresizingMaskIntoConstraints = false
        strip.addSubview(items)
        NSLayoutConstraint.activate([
            items.topAnchor.constraint(equalTo: strip.contentLayoutGuide.topAnchor),
            items.bottomAnchor.constraint(equalTo: strip.contentLayoutGuide.bottomAnchor),
            items.leadingAnchor.constraint(equalTo: strip.contentLayoutGuide.leadingAnchor),
            items.trailingAnchor.constraint(equalTo: strip.contentLayoutGuide.trailingAnchor),
            items.heightAnchor.constraint(equalTo: strip.frameLayoutGuide.heightAnchor)
        ])
        for button in slots {
            button.setContentCompressionResistancePriority(.required, for: .horizontal)
            let minWidth = button.widthAnchor.constraint(greaterThanOrEqualToConstant:36)
            minWidth.priority = .defaultHigh
            minWidth.isActive = true
        }
        previous.widthAnchor.constraint(equalToConstant:30).isActive = true
        nextPage.widthAnchor.constraint(equalToConstant:30).isActive = true
        board.addArrangedSubview(row([previous,strip,nextPage],equal:false))
        for (symbols, _) in TouchInput.rows {
            let buttons = symbols.map { symbol -> UIButton in
                let b = UIButton(type: .system)
                style(b, String(symbol), .character(String(symbol)), size: 20)
                return b
            }
            board.addArrangedSubview(row(buttons))
        }

        style(globe, "")
        globe.tintColor = ink
        globe.setImage(UIImage(systemName: "globe"), for: .normal)
        globe.accessibilityLabel = "切換鍵盤"
        globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        style(space, "空白", .space)
        style(enter, "換行", .enter)
        enter.backgroundColor = ink
        enter.setTitleColor(.systemBackground, for: .normal)
        let erase = UIButton(type: .system)
        style(erase, "", .delete)
        erase.setImage(UIImage(systemName: "delete.left"), for: .normal)
        erase.tintColor = .label
        erase.accessibilityLabel = "刪除"
        let bottom = row([globe, space, erase, enter], equal: false)
        for (b, fraction) in [(globe, CGFloat(0.15)), (erase, 0.17), (enter, 0.23)] {
            let width = b.widthAnchor.constraint(equalTo: bottom.widthAnchor, multiplier: fraction)
            width.priority = .defaultHigh
            width.isActive = true
        }
        board.addArrangedSubview(bottom)
        render()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        globe.isHidden = !needsInputModeSwitchKey
        let target: CGFloat = traitCollection.verticalSizeClass == .compact ? 218 : 304
        if height.constant != target { height.constant = target }
    }

    private func send(_ tap: TouchInput.Tap) {
        guard let pad else { return }
        let result = pad.tap(tap)
        if case .toggle = tap { UserDefaults.standard.set(pad.simplified, forKey: preference) }
        switch result {
        case .insert(let text): textDocumentProxy.insertText(text)
        case .delete: textDocumentProxy.deleteBackward()
        case .update, .invalid: break
        }
        render()
        if result == .invalid {
            preview.textColor = .systemRed
            if pad.marked.isEmpty { preview.text = "請先輸入注音" }
        }
    }

    private func render() {
        guard let pad else { preview.text = "詞庫無法載入，請切換鍵盤"; return }
        let idle = pad.marked.isEmpty
        preview.text = idle ? "  文言  WenInk" : "  " + pad.preview
        preview.textColor = idle ? .secondaryLabel : .label
        mode.setTitle(pad.simplified ? "簡" : "繁", for: .normal)
        mode.accessibilityLabel = pad.simplified ? "簡體輸出，點一下切換" : "繁體輸出，點一下切換"
        space.setTitle(idle ? "空白" : pad.pending ? "一聲" : "確認", for: .normal)
        enter.setTitle(idle ? "換行" : "送出", for: .normal)
        let candidates = pad.candidates
        for (i, b) in slots.enumerated() {
            b.isEnabled = i < candidates.count
            b.setTitle(b.isEnabled ? " " + candidates[i] + " " : "", for: .normal)
            b.isHidden = !b.isEnabled
        }
        (slots.first?.superview?.superview as? UIScrollView)?.contentOffset = .zero
        for b in [previous, nextPage] {
            b.isEnabled = pad.pages > 1
            b.alpha = b.isEnabled ? 1 : 0
        }
    }

    private func clearComposition() {
        pad?.reset()
        if isViewLoaded { render() }
    }
    override func textWillChange(_ textInput: UITextInput?) { clearComposition() }
    override func selectionWillChange(_ textInput: UITextInput?) { clearComposition() }
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        clearComposition()
    }
}
