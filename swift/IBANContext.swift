import Foundation

public enum IBANSection: Sendable, Equatable {
    case countryCode, checkDigits, bankIdentifier, nationalAccount, complete
}

public enum IBANValidationStatus: Equatable, Sendable {
    case incomplete
    case valid
    case invalid
}

/// Eligible next characters for the entire prefix of an explicitly known IBAN field.
public struct IBANInputGuidance: Equatable, Sendable {
    public var section: IBANSection { context?.section ?? .countryCode }
    public let allowedCharacters: Set<String>
    /// Registered countries matching the prefix, sorted by country code.
    public let countryCodes: [String]
    /// Available once both country letters identify a registered national format.
    public let context: IBANContext?
    public let expectedInputKind: IBANInputKind?
}

/// An IBAN from a registered national format, immediately before the caret.
/// Validation checks the national format and checksum, never account existence.
public struct IBANContext: Equatable, Sendable {
    /// Number of validated national formats in the bundled registry.
    public static var supportedCountryCount: Int { supportedCountryCodes.count }
    /// Country codes with a valid national format, in sorted order.
    public static let supportedCountryCodes: [String] = registry?.countryCodes ?? []
    /// Official SWIFT registry release, or zero when the bundled resource is unavailable.
    public static var registryRelease: Int { registry?.release ?? 0 }

    public let countryCode: String
    public let normalized: String
    /// Strict repertoire normalization for editors, independent of validation.
    public static func compactInput(_ text: String) -> String? {
        prefixBytes(text).map { String(decoding: $0, as: UTF8.self) }
    }

    public var grouped: String { Self.grouped(normalized) }

    public static func grouped(_ normalized: String) -> String {
        stride(from: 0, to: normalized.count, by: 4).map { offset in
            String(normalized.dropFirst(offset).prefix(4))
        }.joined(separator: " ")
    }
    public let expectedLength: Int
    private let positions: [IBANInputKind]
    private let rawCharactersValid: Bool

    private var editingOffset: Int? = nil

    public var section: IBANSection {
        let offset = editingOffset ?? normalized.count
        if offset < 2 { return .countryCode }
        if offset < 4 { return .checkDigits }
        if offset >= expectedLength { return .complete }
        // A character mask alone does not identify a national bank boundary.
        switch countryCode {
        case "GB", "IE", "NL": return offset < 8 ? .bankIdentifier : .nationalAccount
        case "DE" where offset < 12: return .bankIdentifier
        default: return .nationalAccount
        }
    }

    /// Character class at the caret, defaulting to the end of the field.
    public var expectedInputKind: IBANInputKind? {
        let position = editingOffset ?? normalized.count
        return position < positions.count ? positions[position] : nil
    }

    public var status: IBANValidationStatus {
        guard rawCharactersValid else { return .invalid }
        if normalized.count < expectedLength { return .incomplete }
        guard normalized.count == expectedLength else { return .invalid }

        let bytes = Array(normalized.utf8)
        guard bytes.count == expectedLength,
              zip(bytes, positions).allSatisfy({ $0.1.accepts($0.0) }) else { return .invalid }
        let checkDigits = Int(bytes[2] - 48) * 10 + Int(bytes[3] - 48)
        guard (2...98).contains(checkDigits) else { return .invalid }

        // ISO 7064 MOD 97-10: move the first four characters to the end, expand
        // all letters to 10...35, and calculate the remainder incrementally.
        var remainder = 0
        for offset in bytes.indices {
            let byte = bytes[(offset + 4) % bytes.count]
            if (48...57).contains(byte) {
                remainder = (remainder * 10 + Int(byte - 48)) % 97
            } else {
                remainder = (remainder * 100 + Int(byte - 55)) % 97
            }
        }
        return remainder == 1 ? .valid : .invalid
    }

    /// Guides explicit IBAN input from the first country letter. Only ASCII
    /// letters are case-folded; ASCII and nonbreaking grouping spaces are ignored.
    /// Invalid existing content returns nil so editing can remain unrestricted.
    /// A complete national format has no eligible next characters, independently
    /// of the checksum status retained by its context.
    public static func guidance(for prefix: String) -> IBANInputGuidance? {
        prefixBytes(prefix).flatMap { guidance(for: $0) }
    }

    /// The UTF-16 offset refers to the displayed text, including grouping spaces.
    /// Preserve the entire IBAN for validation while guiding edits at the selection start.
    public static func guidance(for text: String, caret: Int) -> IBANInputGuidance? {
        guard (0...text.utf16.count).contains(caret), let full = guidance(for: text) else { return nil }
        guard caret < text.utf16.count else { return full }
        // Every accepted character occupies exactly one UTF-16 code unit.
        guard let bytes = prefixBytes(String(text.prefix(caret))), let prefix = guidance(for: bytes) else { return nil }
        var context = full.context
        context?.editingOffset = bytes.count
        return IBANInputGuidance(allowedCharacters: prefix.allowedCharacters, countryCodes: full.countryCodes,
                                 context: context, expectedInputKind: prefix.expectedInputKind)
    }

    /// A country code alone can be tracked across a shrinking editor window
    /// without preparing its format. The next digit can then confirm the prefix.
    static func canTrack(_ input: String) -> Bool {
        guard let bytes = prefixBytes(input), bytes.count >= 2 else { return false }
        if bytes.count == 2 {
            return isRegisteredCountryCode(String(decoding: bytes, as: UTF8.self))
        }
        guard let context = guidance(for: bytes)?.context else { return false }
        return context.expectedInputKind != nil || input.last.map(isGroupingSpace) != true
    }

    static func isRegisteredCountryCode(_ code: String) -> Bool {
        nationalFormat(for: code) != nil
    }

    private static func nationalFormat(for code: String) -> NationalFormat? {
        // Keep String's canonical-equivalence semantics for invalid Unicode
        // candidates that the detector must still recognize and flag.
        let key = code.utf8.allSatisfy({ $0 < 128 }) ? code : code.precomposedStringWithCanonicalMapping
        guard isCountryCode(key) else { return nil }
        return registry?.formats[key]
    }

    private static func isCountryCode(_ code: String) -> Bool {
        let bytes = code.utf8
        return bytes.count == 2 && bytes.allSatisfy { (65...90).contains($0) }
    }

    private static func prefixBytes(_ prefix: String) -> [UInt8]? {
        var bytes: [UInt8] = []
        for scalar in prefix.unicodeScalars {
            switch scalar.value {
            case 32, 160: continue
            case 48...57, 65...90: bytes.append(UInt8(scalar.value))
            case 97...122: bytes.append(UInt8(scalar.value - 32))
            default: return nil
            }
        }
        return bytes
    }

    private static func guidance(for bytes: [UInt8]) -> IBANInputGuidance? {
        if bytes.count < 2 {
            let normalized = String(decoding: bytes, as: UTF8.self)
            let countryCodes = supportedCountryCodes.filter { $0.hasPrefix(normalized) }
            guard !countryCodes.isEmpty else { return nil }
            let allowedCharacters = Set(countryCodes.map { String($0.dropFirst(bytes.count).prefix(1)) })
            return IBANInputGuidance(allowedCharacters: allowedCharacters, countryCodes: countryCodes,
                                     context: nil, expectedInputKind: .alphabetic)
        }

        guard bytes.count == 2 || (48...57).contains(bytes[2]) else { return nil }
        let countryCode = String(decoding: bytes.prefix(2), as: UTF8.self)
        guard let format = nationalFormat(for: countryCode), bytes.count <= format.length,
              zip(bytes, format.positions).allSatisfy({ $0.1.accepts($0.0) }) else { return nil }
        let context = IBANContext(countryCode: countryCode, normalized: String(decoding: bytes, as: UTF8.self),
                                  expectedLength: format.length, positions: format.positions,
                                  rawCharactersValid: true)
        return IBANInputGuidance(allowedCharacters: context.expectedInputKind?.allowedCharacters ?? [],
                                 countryCodes: [countryCode], context: context,
                                 expectedInputKind: context.expectedInputKind)
    }

    /// Detects a registered country prefix plus a contiguous ASCII check digit.
    /// ASCII spaces and nonbreaking spaces may separate BBAN groups. A trailing
    /// grouping space preserves incomplete input, but ends a full-length IBAN.
    public static func detect(before text: String) -> IBANContext? {
        var lineStart = text.endIndex
        while lineStart > text.startIndex {
            let previous = text.index(before: lineStart)
            guard !text[previous].isNewline else { break }
            lineStart = previous
        }

        var end = text.endIndex
        while end > lineStart, isGroupingSpace(text[text.index(before: end)]) {
            end = text.index(before: end)
        }
        guard end > lineStart else { return nil }
        let hasTrailingGroupingSpace = end != text.endIndex

        var suffixStart = end
        while suffixStart > lineStart {
            let previous = text.index(before: suffixStart)
            let character = text[previous]
            guard character.isLetter || character.isNumber || isGroupingSpace(character) else { break }
            suffixStart = previous
        }

        let groups = text[suffixStart..<end].split(whereSeparator: isGroupingSpace)
        // Prefer the earliest compatible prefix: a later BBAN group can itself
        // look like a country prefix (for example FK88 SC12 3456 7890 12).
        candidateLoop: for group in groups {
            guard let digit = group.dropFirst(2).first, isASCIIDigit(digit),
                  isTokenBoundary(before: group.startIndex, in: text) else { continue }
            let countryCode = group.prefix(2).uppercased()
            if let format = nationalFormat(for: countryCode) {
                var normalized = ""
                var rawCharactersValid = true
                for part in text[group.startIndex..<end].split(whereSeparator: isGroupingSpace) {
                    // Alphabetic groups are meaningful in GB/FR/MT and similar
                    // formats. For numeric positions, a new word ends the IBAN.
                    if part.startIndex != group.startIndex, part.first?.isLetter == true {
                        guard normalized.count < format.positions.count,
                              format.positions[normalized.count] != .numeric else { continue candidateLoop }
                    }
                    // Unicode uppercasing can turn invalid letters or ligatures
                    // into ASCII. Preserve the original repertoire before folding.
                    rawCharactersValid = rawCharactersValid && part.utf8.allSatisfy { byte in
                        (48...57).contains(byte) || (65...90).contains(byte) || (97...122).contains(byte)
                    }
                    normalized += part.uppercased()
                }
                if hasTrailingGroupingSpace && normalized.count >= format.length { return nil }
                return IBANContext(countryCode: countryCode, normalized: normalized,
                                   expectedLength: format.length, positions: format.positions,
                                   rawCharactersValid: rawCharactersValid)
            }
        }
        return nil
    }

    private static func isASCIIDigit(_ character: Character) -> Bool {
        character >= "0" && character <= "9" && character.utf8.count == 1
    }

    private static func isGroupingSpace(_ character: Character) -> Bool {
        character == " " || character == "\u{00A0}"
    }

    private static func isTokenBoundary(before index: String.Index, in text: String) -> Bool {
        guard index > text.startIndex else { return true }
        let previous = text[text.index(before: index)]
        if previous.isWhitespace { return true }
        guard "([{\"'„“«".contains(previous) else { return false }

        // A bracket or quote inside the same URL/email token is not a boundary.
        var tokenStart = index
        while tokenStart > text.startIndex {
            let preceding = text.index(before: tokenStart)
            guard !text[preceding].isWhitespace else { break }
            tokenStart = preceding
        }
        return !text[tokenStart..<index].contains { ":/@.\\".contains($0) }
    }

    struct Registry: Sendable {
        private struct Payload: Decodable {
            struct Metadata: Decodable {
                let countryCount: Int
                let release: Int
            }
            struct Country: Decodable {
                let countryCode: String?
                let ibanLength: Int?
                let bbanStructure: String?

                private enum CodingKeys: String, CodingKey { case countryCode, ibanLength, bbanStructure }

                init(from decoder: any Decoder) {
                    // A malformed row must not hide the valid countries.
                    let row = try? decoder.container(keyedBy: CodingKeys.self)
                    countryCode = try? row?.decode(String.self, forKey: .countryCode)
                    ibanLength = try? row?.decode(Int.self, forKey: .ibanLength)
                    bbanStructure = try? row?.decode(String.self, forKey: .bbanStructure)
                }
            }
            let registry: Metadata
            let countries: [Country]
        }

        let release: Int
        let countryCodes: [String]
        fileprivate let formats: [String: NationalFormat]

        init?(data: Data) {
            guard let payload = try? JSONDecoder().decode(Payload.self, from: data),
                  payload.registry.release > 0, payload.registry.countryCount == payload.countries.count else { return nil }
            var formats: [String: NationalFormat] = [:]
            var seen = Set<String>()
            for country in payload.countries {
                guard let code = country.countryCode, IBANContext.isCountryCode(code) else { continue }
                guard seen.insert(code).inserted else {
                    // Duplicate records make the format for this country ambiguous.
                    formats.removeValue(forKey: code)
                    continue
                }
                guard let length = country.ibanLength, let structure = country.bbanStructure,
                      let format = NationalFormat(length: length, structure: structure) else { continue }
                formats[code] = format
            }
            guard !formats.isEmpty else { return nil }
            release = payload.registry.release
            countryCodes = formats.keys.sorted()
            self.formats = formats
        }
    }

    fileprivate struct NationalFormat: Sendable {
        let length: Int
        let positions: [IBANInputKind]

        init?(length: Int, structure: String) {
            guard (5...34).contains(length) else { return nil }
            var positions: [IBANInputKind] = [.alphabetic, .alphabetic, .numeric, .numeric]
            let structure = Array(structure.utf8)
            var index = 0
            while index < structure.count {
                var count = 0
                while index < structure.count, (48...57).contains(structure[index]) {
                    count = count * 10 + Int(structure[index] - 48)
                    guard count <= 30 else { return nil }
                    index += 1
                }
                guard count > 0, index + 1 < structure.count, structure[index] == 33 else { return nil }
                let kind: IBANInputKind
                switch structure[index + 1] {
                case 110: kind = .numeric
                case 97: kind = .alphabetic
                case 99: kind = .alphanumeric
                default: return nil
                }
                positions += Array(repeating: kind, count: count)
                guard positions.count <= length else { return nil }
                index += 2
            }
            guard positions.count == length else { return nil }
            self.length = length
            self.positions = positions
        }
    }

    // Swift initializes the bundled registry on its first lookup. The validated
    // formats are immutable and shared by the picker and the detector.
    private static let registry: Registry? = {
        guard let url = CoreResources.bundle.url(forResource: "iban-registry", withExtension: "json"),
              let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return nil }
        return Registry(data: data)
    }()
}

public enum IBANInputKind: Equatable, Sendable {
    case numeric
    case alphabetic
    case alphanumeric

    fileprivate var allowedCharacters: Set<String> {
        switch self {
        case .numeric: Set("0123456789".map(String.init))
        case .alphabetic: Set("ABCDEFGHIJKLMNOPQRSTUVWXYZ".map(String.init))
        case .alphanumeric: Set("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ".map(String.init))
        }
    }

    fileprivate func accepts(_ byte: UInt8) -> Bool {
        let isDigit = (48...57).contains(byte)
        let isLetter = (65...90).contains(byte)
        switch self {
        case .numeric: return isDigit
        case .alphabetic: return isLetter
        case .alphanumeric: return isDigit || isLetter
        }
    }
}
