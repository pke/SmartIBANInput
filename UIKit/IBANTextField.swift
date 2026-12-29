#if canImport(UIKit)
import UIKit
import SmartIBANInput

/// A compact ASCII field. Use setIBAN for programmatic updates. The field owns its delegate.
@MainActor public final class IBANTextField: UITextField, UITextFieldDelegate, UIGestureRecognizerDelegate {
    public private(set) var editor = IBANEditor()
    public var onStateChange: ((IBANEditor) -> Void)?
    public var showsSuggestions = false {
        didSet {
            guard showsSuggestions != oldValue else { return }
            inputAccessoryView = showsSuggestions ? IBANSuggestionBar(field: self) : nil
            if isFirstResponder { reloadInputViews() }
        }
    }
    private var rendering = false

    public override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }
    private func configure() {
        delegate = self
        borderStyle = .roundedRect
        font = .preferredFont(forTextStyle: .body)
        adjustsFontForContentSizeCategory = true
        textAlignment = .left
        semanticContentAttribute = .forceLeftToRight
        autocapitalizationType = .allCharacters
        autocorrectionType = .no
        spellCheckingType = .no
        keyboardType = .asciiCapable
        accessibilityLabel = "IBAN"
        let tap = UITapGestureRecognizer(target: self, action: #selector(positionCaret))
        tap.delegate = self
        addGestureRecognizer(tap)
        _ = setIBAN(text ?? "")
    }

    @discardableResult public func setIBAN(_ value: String) -> Bool {
        guard editor.edit(0..<editor.value.count, inserting: value) else { return false }
        render()
        return true
    }

    public func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange,
                          replacementString string: String) -> Bool {
        if let offsets = Range(range), editor.edit(offsets, inserting: string) {
            render()
            sendActions(for: .editingChanged)
        }
        return false
    }

    fileprivate func insertAccessoryDigit(_ digit: String) {
        guard editor.keyboard == .alphanumeric, let selection = selectedTextRange else { return }
        let start = offset(from: beginningOfDocument, to: selection.start)
        let end = offset(from: beginningOfDocument, to: selection.end)
        _ = textField(self, shouldChangeCharactersIn: NSRange(location: start, length: end - start),
                      replacementString: digit)
    }

    public func textFieldDidChangeSelection(_ textField: UITextField) {
        guard !rendering, let selection = selectedTextRange else { return }
        editor.select(offset(from: beginningOfDocument, to: selection.start))
        publish()
    }

    public func textFieldShouldClear(_ textField: UITextField) -> Bool {
        setIBAN("")
        sendActions(for: .editingChanged)
        return false
    }

    public func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        guard editor.status == .valid else { return false }
        resignFirstResponder()
        return true
    }

    private func publish(notify: Bool = true) {
        if let hint = editor.keyboard {
            let type: UIKeyboardType = hint == .numeric ? .numberPad : .asciiCapable
            if type != keyboardType {
                keyboardType = type
                if isFirstResponder { reloadInputViews() }
            }
        }
        (inputAccessoryView as? IBANSuggestionBar)?.update(editor)
        if notify { onStateChange?(editor) }
    }

    /// Apply a controlled editor without sending the change back to its owner.
    public func setEditor(_ next: IBANEditor) {
        guard editor != next else { return }
        editor = next
        render(notify: false)
    }

    private func render(notify: Bool = true) {
        rendering = true
        let face = font ?? .preferredFont(forTextStyle: .body)
        let display = NSMutableAttributedString(string: editor.value, attributes: [.font: face])
        let gap = NSAttributedString(string: " ", attributes: [.font: face]).size().width
        for i in stride(from: 4, to: editor.value.count, by: 4) {
            display.addAttribute(.kern, value: gap, range: NSRange(location: i - 1, length: 1))
        }
        attributedText = display
        accessibilityValue = editor.value.isEmpty ? nil : editor.grouped
        if let p = position(from: beginningOfDocument, offset: editor.caret) {
            selectedTextRange = textRange(from: p, to: p)
        }
        rendering = false
        publish(notify: notify)
    }

    public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
        shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
        other.view === self && (other as? UITapGestureRecognizer)?.numberOfTapsRequired == 1
    }
    public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        hasText && markedTextRange == nil && !UIAccessibility.isVoiceOverRunning && !(touch.view is UIControl && touch.view !== self)
    }
    @objc private func positionCaret(_ tap: UITapGestureRecognizer) {
        let point = tap.location(in: textInputView)
        guard isFirstResponder || becomeFirstResponder() else { return }
        let positions = (0...editor.value.count).compactMap { position(from: beginningOfDocument, offset: $0) }
        if let p = positions.min(by: { abs(caretRect(for: $0).midX - point.x) < abs(caretRect(for: $1).midX - point.x) }) {
            selectedTextRange = textRange(from: p, to: p)
        }
    }
}

public extension IBANEditor {
    var germanHint: String {
        let prompt: String = switch section {
        case .countryCode: "Ländercode eingeben"
        case .checkDigits: "Prüfziffern eingeben"
        case .bankIdentifier: "Bankkennung eingeben"
        case .nationalAccount: "Kontodaten eingeben"
        case .complete: status == .valid ? "Prüfsumme stimmt" : "Prüfsumme falsch"
        }
        let kind: String = switch keyboard {
        case .alphabetic: "Buchstaben"
        case .numeric: "Ziffern"
        case .alphanumeric: "Buchstaben und Ziffern"
        case nil: ""
        }
        return kind.isEmpty ? prompt : prompt + " · " + kind
    }
}

@MainActor private final class IBANSuggestionBar: UIView {
    private weak var field: IBANTextField?
    private let row = UIStackView()
    private let scroll = UIScrollView()
    private let done = UIButton(type: .system)
    private var digitWidth: NSLayoutConstraint!
    private var previousHint: String?
    private var previousCountries: [String] = []

    init(field: IBANTextField) {
        self.field = field
        super.init(frame: CGRect(x: 0, y: 0, width: 375, height: 50))
        autoresizingMask = .flexibleWidth
        backgroundColor = .secondarySystemBackground
        done.accessibilityLabel = "Fertig"
        done.addAction(UIAction { [weak field] _ in
            field?.resignFirstResponder()
        }, for: .touchUpInside)
        row.spacing = 6
        row.alignment = .center
        addSubview(scroll)
        addSubview(done)
        scroll.addSubview(row)
        for view in [row, scroll, done] { view.translatesAutoresizingMaskIntoConstraints = false }
        let content = scroll.contentLayoutGuide
        NSLayoutConstraint.activate([
            done.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -12),
            done.topAnchor.constraint(equalTo: topAnchor), done.bottomAnchor.constraint(equalTo: bottomAnchor),
            done.widthAnchor.constraint(greaterThanOrEqualToConstant: 52),
            scroll.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 12),
            scroll.trailingAnchor.constraint(equalTo: done.leadingAnchor, constant: -8),
            scroll.topAnchor.constraint(equalTo: topAnchor), scroll.bottomAnchor.constraint(equalTo: bottomAnchor),
            row.leadingAnchor.constraint(equalTo: content.leadingAnchor), row.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            row.topAnchor.constraint(equalTo: content.topAnchor), row.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            row.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor)
        ])
        digitWidth = row.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor)
        update(field.editor)
    }

    required init?(coder: NSCoder) { nil }

    func update(_ editor: IBANEditor) {
        let hint = editor.germanHint
        let countries = editor.countries
        guard previousCountries != countries || previousHint != hint else { return }
        previousCountries = countries
        previousHint = hint
        let mixed = editor.keyboard == .alphanumeric
        done.setTitle(mixed ? nil : "Fertig", for: .normal)
        done.setImage(mixed ? UIImage(systemName: "keyboard.chevron.compact.down") : nil, for: .normal)
        digitWidth.isActive = false
        row.arrangedSubviews.forEach { $0.removeFromSuperview() }
        scroll.contentOffset = .zero
        row.distribution = mixed ? .fillEqually : .fill
        row.spacing = mixed ? 2 : 6
        if mixed {
            for character in "1234567890" {
                let digit = String(character)
                let button = UIButton(type: .system)
                button.accessibilityIdentifier = "iban.digit." + digit
                button.setTitle(digit, for: .normal)
                button.titleLabel?.font = .monospacedDigitSystemFont(ofSize: 20, weight: .medium)
                button.setTitleColor(.label, for: .normal)
                button.backgroundColor = .tertiarySystemGroupedBackground
                button.layer.cornerRadius = 7
                button.heightAnchor.constraint(equalToConstant: 44).isActive = true
                button.addAction(UIAction { [weak field] _ in
                    field?.insertAccessoryDigit(digit)
                }, for: .touchUpInside)
                row.addArrangedSubview(button)
            }
            digitWidth.isActive = true
            return
        }
        if countries.isEmpty {
            let label = UILabel()
            label.font = .preferredFont(forTextStyle: .subheadline)
            label.text = hint
            row.addArrangedSubview(label)
        }
        for code in countries {
            var config = UIButton.Configuration.tinted()
            config.title = ibanFlag(code) + " " + code
            let button = UIButton(configuration: config, primaryAction: UIAction { [weak field] _ in
                guard let field, field.editor.countries.contains(code), field.setIBAN(code) else { return }
                field.sendActions(for: .editingChanged)
            })
            button.accessibilityIdentifier = "iban.country." + code
            button.accessibilityLabel = Locale(identifier: "de").localizedString(forRegionCode: code) ?? code
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
            row.addArrangedSubview(button)
        }
    }
}

public func ibanFlag(_ code: String) -> String {
    code.unicodeScalars.compactMap { UnicodeScalar($0.value + 127397).map(String.init) }.joined()
}
#endif
