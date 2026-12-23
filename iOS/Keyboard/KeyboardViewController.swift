import UIKit

// The key face is inset; the touch target extends to the adjacent key.
private final class Key: UIButton {
    let face = UIView()
    override var isHighlighted: Bool { didSet { face.alpha = isHighlighted ? 0.4 : 1 } }
    override func layoutSubviews() {
        super.layoutSubviews()
        face.frame = bounds.insetBy(dx: 3, dy: 3)
        face.layer.cornerRadius = min(8, bounds.height * 0.21)
    }
}

final class KeyboardViewController: UIInputViewController {
    private var pad: TouchInput?
    private let preference = "simplifiedOutput"
    private let preview = UILabel(), mode = UILabel()
    private let strip = UIScrollView()
    private var keys = [[Key]](), controls = [Key](), choices = [Key]()
    private var clearKey = Key(), expand = Key()
    private var height: NSLayoutConstraint!
    private var expanded = false
    private var layerIndex = 0
    private let layouts = [TouchInput.rows.map { $0.0 },
        ["1234567890", "-/:;()$&@“", "。，、？！‘’…—", "+*=#%_<>～"],
        ["😀😃😂🥹😊😍🥰😘😎🤩", "😅😭🤣😆😇😋😢😡🤔😴", "👍👎👏🙏🤝👌💪🙌👋🫶", "❤️💕✨🎉🔥🌹💯✅⭐"]]
    private let cap = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white:0.27,alpha:1) : .white }

    @discardableResult
    private func button(_ text: String, _ size: CGFloat = 20, icon: String? = nil,
                        action: @escaping (KeyboardViewController) -> Void) -> Key {
        let b = Key()
        b.face.isUserInteractionEnabled = false
        b.face.backgroundColor = cap
        b.insertSubview(b.face, at: 0)
        b.titleLabel?.font = .systemFont(ofSize:size)
        b.titleLabel?.adjustsFontSizeToFitWidth = true
        b.setTitleColor(.label, for:.normal)
        b.tintColor = .label
        b.setTitle(text, for:.normal)
        if let icon { b.setImage(UIImage(systemName:icon),for:.normal) }
        b.addAction(UIAction { [weak self] _ in if let self { action(self) } }, for:.touchUpInside)
        return b
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor { $0.userInterfaceStyle == .dark ?
            UIColor(white:0.135,alpha:1) : UIColor(red:0.85,green:0.86,blue:0.89,alpha:1) }
        height = view.heightAnchor.constraint(equalToConstant:275)
        height.priority = UILayoutPriority(999)
        height.isActive = true
        preview.font = .systemFont(ofSize:15)
        preview.lineBreakMode = .byTruncatingHead
        preview.textAlignment = .center
        clearKey = button("清除",15) { $0.send(.cancel) }
        expand = button("",icon:"chevron.down") { vc in
            vc.expanded.toggle()
            vc.render()
        }
        clearKey.face.isHidden = true
        expand.face.isHidden = true
        for v in [preview,strip,clearKey,expand] { view.addSubview(v) }
        buildKeys()
        if let path = Bundle.main.resourcePath, let s = Session(folder:path) {
            pad = TouchInput(session:s, simplified:UserDefaults.standard.bool(forKey:preference), folder:path)
            requestSupplementaryLexicon { [weak self] lexicon in
                let pairs = lexicon.entries.map { ($0.userInput, $0.documentText) }
                DispatchQueue.main.async { self?.pad?.loadPairs(pairs); self?.render() }
            }
        }
        render()
    }

    private func buildKeys() {
        (keys.flatMap { $0 } + controls).forEach { $0.removeFromSuperview() }
        keys = layouts[layerIndex].map { row in
            row.map { ch in
                button(String(ch)) { vc in
                    if vc.layerIndex == 0 { vc.send(.character(String(ch))) }
                    else { vc.textDocumentProxy.insertText(String(ch)) }
                }
            }
        }
        let erase = button("",icon:"delete.left") { $0.send(.delete) }
        erase.accessibilityLabel = "刪除"
        keys[3].append(erase)
        let number = button(layerIndex == 1 ? "注音" : "123",17) { $0.changeLayer(1) }
        let emoji = button(layerIndex == 2 ? "注音" : "",17,icon:layerIndex == 2 ? nil : "face.smiling") { $0.changeLayer(2) }
        emoji.accessibilityLabel = layerIndex == 2 ? "注音" : "表情符號"
        let space = button("WenInk",13) { $0.send(.space) }
        space.setTitleColor(.secondaryLabel, for:.normal)
        space.accessibilityHint = "長按切換繁簡"
        space.addGestureRecognizer(UILongPressGestureRecognizer(target:self,action:#selector(toggle(_:))))
        mode.font = .systemFont(ofSize:12)
        mode.textColor = .secondaryLabel
        space.addSubview(mode)
        let enter = button("",icon:"return") { $0.send(.enter) }
        enter.accessibilityLabel = "換行或送出"
        controls = [number,emoji,space,enter]
        if needsInputModeSwitchKey {
            let globe = button("",icon:"globe") { _ in }
            globe.accessibilityLabel = "切換鍵盤"
            globe.addTarget(self, action:#selector(handleInputModeList(from:with:)), for:.allTouchEvents)
            controls.insert(globe,at:1)
        }
        (keys.flatMap { $0 } + controls).forEach { view.addSubview($0) }
        view.setNeedsLayout()
    }

    @objc private func toggle(_ gesture: UILongPressGestureRecognizer) {
        if gesture.state == .began {
            gesture.view.flatMap { $0 as? UIButton }?.cancelTracking(with:nil)
            send(.toggle)
        }
    }

    private func changeLayer(_ target: Int) {
        if let pad, !pad.raw.isEmpty {
            send(.enter)
            if !pad.raw.isEmpty { return }
        }
        layerIndex = layerIndex == target ? 0 : target
        buildKeys()
        render()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        guard !controls.isEmpty else { return }
        if needsInputModeSwitchKey != (controls.count == 5) { buildKeys() }
        let target: CGFloat = traitCollection.verticalSizeClass == .compact ? 205 : 275
        if height.constant != target { height.constant = target }
        let area = view.bounds.inset(by:view.safeAreaInsets)
        guard area.width > 0 && area.height > 0 else { return }
        // Coordinates follow the 943 px reference, excluding the system footer.
        let x = area.width/943, y = area.height/588
        func frame(_ a:CGFloat,_ b:CGFloat,_ w:CGFloat,_ h:CGFloat) -> CGRect {
            CGRect(x:area.minX+a*x,y:area.minY+b*y,width:w*x,height:h*y)
        }
        for (i,row) in keys.enumerated() {
            let lead: CGFloat = layerIndex == 0 ? [8,37,62,8][i] : 8
            let step: CGFloat = layerIndex == 0 ? 84.3 : 927/CGFloat(row.count)
            for (j,b) in row.enumerated() {
                b.frame = frame(lead+CGFloat(j)*step,107+96*CGFloat(i),step,96)
                b.isHidden = expanded
            }
        }
        let ranges:[(CGFloat,CGFloat)] = controls.count == 4 ?
            [(8,116),(124,116),(240,464),(704,231)] :
            [(8,116),(124,106),(230,106),(336,368),(704,231)]
        for (b,r) in zip(controls,ranges) { b.frame = frame(r.0,491,r.1,96) }
        mode.frame = CGRect(x:(mode.superview?.bounds.width ?? 0)-23,y:96*y-22,width:18,height:16)
        preview.frame = frame(6,6,198,95)
        clearKey.frame = frame(730,6,108,95)
        expand.frame = frame(838,6,100,95)
        strip.frame = expanded ? frame(8,107,927,384) : frame(205,6,525,95)
        let h = expanded ? 96*y : 95*y
        var left:CGFloat = 0, top:CGFloat = 0
        for b in choices {
            let width = min(strip.bounds.width,max(43,b.intrinsicContentSize.width+21))
            if expanded && left+width > strip.bounds.width+0.1 { left = 0; top += h }
            b.frame = CGRect(x:left,y:top,width:width,height:h)
            left += width
        }
        strip.contentSize = CGSize(width:expanded ? strip.bounds.width : left,height:top+h)
    }

    private func send(_ tap: TouchInput.Tap) {
        guard let pad else { return }
        if pad.raw.isEmpty, case .character("ㄨ") = tap {
            pad.followsNumber = textDocumentProxy.documentContextBeforeInput?.last?.isNumber == true
        }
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
        guard let pad else { preview.text = "詞庫錯誤"; return }
        mode.text = pad.simplified ? "簡" : "繁"
        mode.superview?.accessibilityLabel = "空格，" + (pad.simplified ? "簡體" : "繁體")
        preview.text = pad.raw
        preview.textColor = .secondaryLabel
        clearKey.isHidden = pad.raw.isEmpty
        expand.isHidden = pad.candidates.isEmpty
        if expand.isHidden { expanded = false }
        expand.accessibilityLabel = expanded ? "收合候選字" : "展開候選字"
        expand.setImage(UIImage(systemName:expanded ? "chevron.up" : "chevron.down"),for:.normal)
        choices.forEach { $0.removeFromSuperview() }
        choices.removeAll()
        func add(_ b:Key) { strip.addSubview(b); choices.append(b) }
        if pad.pages > 1 && pad.page > 1 { add(button("‹") { $0.send(.previous) }) }
        for (i,word) in pad.candidates.enumerated() {
            let b = button(word) { $0.send(.candidate(i)) }
            b.face.isHidden = i != 0
            add(b)
        }
        if pad.pages > 1 { add(button("›") { $0.send(.next) }) }
        strip.contentOffset = .zero
        view.setNeedsLayout()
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
