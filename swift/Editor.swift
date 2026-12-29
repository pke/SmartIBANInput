/// UTF-16 offsets refer to compact ASCII text. Group separators are visual only.
public struct IBANEditor: Sendable, Equatable {
    public private(set) var value = ""
    public private(set) var caret = 0
    public init() {}

    public var grouped: String { IBANContext.grouped(value) }
    public var status: IBANValidationStatus {
        guard let full = IBANContext.guidance(for: value) else { return .incomplete }
        return full.context?.status ?? .incomplete
    }
    public var countries: [String] {
        value.count == 1 && caret == 1 ? IBANContext.guidance(for: value)?.countryCodes ?? [] : []
    }
    public var section: IBANSection {
        IBANContext.guidance(for: String(value.prefix(caret)))?.section ?? .nationalAccount
    }
    public var expectedLength: Int? {
        IBANContext.guidance(for: String(value.prefix(2)))?.context?.expectedLength
    }
    public var keyboard: IBANInputKind? {
        IBANContext.guidance(for: String(value.prefix(caret)))?.expectedInputKind
    }
    public mutating func select(_ offset: Int) {
        caret = min(value.count, max(0, offset))
    }
    @discardableResult
    public mutating func edit(_ range: Range<Int>, inserting text: String) -> Bool {
        guard range.lowerBound >= 0, range.upperBound <= value.count,
              let inserted = IBANContext.compactInput(text) else { return false }
        let draft = String(value.prefix(range.lowerBound)) + inserted + value.dropFirst(range.upperBound)
        // Removing a bank letter can temporarily shift digits into the bank code.
        guard text.isEmpty || IBANContext.guidance(for: String(draft)) != nil else { return false }
        value = String(draft)
        caret = range.lowerBound + inserted.count
        return true
    }
}
