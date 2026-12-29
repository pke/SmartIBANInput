/// Value type for controlled inputs. A failed edit leaves the previous state intact.
public struct IBANFieldState: Sendable {
    private var guidance = IBANContext.guidance(for: "")
    private var gapHint: IBANInputGuidance?
    public private(set) var value = ""
    public init() {}

    public var keyboard: IBANInputKind? { (guidance ?? gapHint)?.expectedInputKind }
    public var suggestions: [String] { value.count == 1 ? guidance?.countryCodes ?? [] : [] }
    public var status: IBANValidationStatus { guidance?.context?.status ?? .incomplete }
    public var grouped: String { IBANContext.grouped(value) }
    public var expectedLength: Int? { guidance?.context?.expectedLength }
    public var allowedCharacters: Set<String> { (guidance ?? gapHint)?.allowedCharacters ?? [] }

    @discardableResult
    public mutating func replace(with input: String) -> Bool {
        guard let next = IBANContext.guidance(for: input) else { return false }
        gapHint = nil
        guidance = next
        value = next.context?.normalized ?? IBANContext.compactInput(input) ?? ""
        return true
    }
}

extension IBANFieldState {
    /// Update the keyboard hint without changing the IBAN or its validation.
    public mutating func moveCaret(to offset: Int) {
        guard (0...grouped.utf16.count).contains(offset) else { return }
        if guidance == nil {
            gapHint = IBANContext.guidance(for: String(grouped.prefix(offset)))
        } else {
            guidance = IBANContext.guidance(for: grouped, caret: offset)
        }
    }

    /// Apply a platform edit and map its UTF-16 caret into the regrouped text.
    /// A boundary belongs to the preceding group. No trailing separator is needed.
    public mutating func applyDraft(_ text: String, caret: Int) -> Int? {
        guard (0...text.utf16.count).contains(caret) else { return nil }
        // Accepted characters and both permitted spaces are single UTF-16 units.
        let count = text.utf16.prefix(caret).filter { $0 != 32 && $0 != 160 }.count
        if !replace(with: text) {
            // Permit only a contiguous deletion while a bank-letter slot is empty.
            guard let draft = IBANContext.compactInput(text), draft.count < value.count,
                  draft == String(value.prefix(count)) + value.suffix(draft.count - count)
            else { return nil }
            value = draft
            guidance = nil
        }
        let mapped = count + max(0, count - 1) / 4
        moveCaret(to: mapped)
        return mapped
    }
}

