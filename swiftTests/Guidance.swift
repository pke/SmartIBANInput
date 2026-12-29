import Foundation
import Testing
@testable import SmartIBANInput

@Suite struct IBANInputGuidanceTests {
    private let letters = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZ".map(String.init))
    private let digits = Set("0123456789".map(String.init))

    @Test func emptyFieldOffersOnlyRegisteredCountryInitials() throws {
        let guidance = try #require(IBANContext.guidance(for: ""))
        #expect(guidance.allowedCharacters == Set("ABCDEFGHIJKLMNOPQRSTUVXY".map(String.init)))
        #expect(guidance.countryCodes == IBANContext.supportedCountryCodes)
        #expect(guidance.context == nil)
        #expect(guidance.expectedInputKind == .alphabetic)
    }

    @Test(arguments: [
        ("D", ["DE", "DJ", "DK", "DO"], "EJKO"),
        ("a", ["AD", "AE", "AL", "AT", "AZ"], "DELTZ"),
        ("X", ["XK"], "K"),
        ("y", ["YE"], "E")
    ])
    func firstCountryLetterFiltersSecondLetters(fixture: (String, [String], String)) throws {
        let guidance = try #require(IBANContext.guidance(for: fixture.0))
        #expect(guidance.countryCodes == fixture.1)
        #expect(guidance.allowedCharacters == Set(fixture.2.map(String.init)))
        #expect(guidance.context == nil)
        #expect(guidance.expectedInputKind == .alphabetic)
    }

    @Test func registeredCountryIsKnownBeforeCheckDigitsWithoutChangingInference() throws {
        let guidance = try #require(IBANContext.guidance(for: "de"))
        let context = try #require(guidance.context)
        #expect(guidance.countryCodes == ["DE"])
        #expect(guidance.allowedCharacters == digits)
        #expect(guidance.expectedInputKind == .numeric)
        #expect(context.countryCode == "DE")
        #expect(context.normalized == "DE")
        #expect(context.expectedLength == 22)
        #expect(context.expectedInputKind == .numeric)
        #expect(context.status == .incomplete)
        #expect(IBANContext.detect(before: "de") == nil)
        #expect(IBANContext.detect(before: "de8")?.normalized == "DE8")
    }

    @Test(arguments: [
        ("DE8", IBANInputKind.numeric),
        ("GB82", IBANInputKind.alphabetic),
        ("GB82 WES", IBANInputKind.alphabetic),
        ("GB82 WEST", IBANInputKind.numeric),
        ("FR14 20041 01005", IBANInputKind.alphanumeric),
        ("FR1420041010050500013M026", IBANInputKind.numeric)
    ])
    func guidesNationalCharacterClassAtTheNextPosition(fixture: (String, IBANInputKind)) throws {
        let guidance = try #require(IBANContext.guidance(for: fixture.0))
        #expect(guidance.expectedInputKind == fixture.1)
        switch fixture.1 {
        case .numeric: #expect(guidance.allowedCharacters == digits)
        case .alphabetic: #expect(guidance.allowedCharacters == letters)
        case .alphanumeric: #expect(guidance.allowedCharacters == letters.union(digits))
        }
    }

    @Test(arguments: [
        ("gb82\u{00A0}west 1234", "GB82WEST1234"),
        (" de89  3704\u{00A0}", "DE893704"),
        ("\u{00A0}d ", "D"),
        (" \u{00A0} ", "")
    ])
    func acceptsOnlyASCIIAndNonbreakingGroupingSpaces(fixture: (String, String)) throws {
        let grouped = try #require(IBANContext.guidance(for: fixture.0))
        let normalized = try #require(IBANContext.guidance(for: fixture.1))
        #expect(grouped == normalized)
    }

    @Test(arguments: [
        "Z", "W", "US", "AU", "CA", "1", "D1", "DEA", "DE8A", "DE89A",
        "GB821", "GB82WESTA", "FR14A", "MU17BOMM0101101030300200000M1",
        "IBAN: DE89", "DE89\t3704", "DE89\n3704", "DE89\r3704", "DE89-3704",
        "DÉ", "ＤＥ", "DЕ", "DE８", "DE٨", "DE89\u{202F}3704", "DE89\u{200B}3704",
        "GB82WE\u{017F}", "GB82WE\u{FB05}", "X\u{212A}", "GB29NWB\u{212A}", "DE89🙂",
        "DE893704004405320130000", "GB82 WEST 1234 5698 7654 32 0"
    ])
    func invalidExistingContentAllowsUnrestrictedEditing(prefix: String) {
        #expect(IBANContext.guidance(for: prefix) == nil, "\(prefix)")
    }

    @Test(arguments: [
        ("DE89370400440532013000", IBANValidationStatus.valid),
        ("DE89370400440532013001", IBANValidationStatus.invalid),
        ("GB82 WEST 1234 5698 7654 32 ", IBANValidationStatus.valid)
    ])
    func formatCompletionStopsCharacterEntryAndKeepsChecksumStatus(fixture: (String, IBANValidationStatus)) throws {
        let guidance = try #require(IBANContext.guidance(for: fixture.0))
        #expect(guidance.expectedInputKind == nil)
        #expect(guidance.allowedCharacters.isEmpty)
        #expect(guidance.context?.status == fixture.1)
    }

    @Test func everyRegistryFormatGuidesEachExamplePositionAndRejectsWrongClasses() throws {
        struct Registry: Decodable {
            struct Country: Decodable {
                let countryCode: String
                let ibanLength: Int
                let bbanStructure: String
                let example: String
            }
            let countries: [Country]
        }
        let url = try #require(CoreResources.bundle.url(forResource: "iban-registry", withExtension: "json"))
        let registry = try JSONDecoder().decode(Registry.self, from: Data(contentsOf: url))
        #expect(IBANContext.supportedCountryCodes == registry.countries.map(\.countryCode).sorted())
        #expect(IBANContext.supportedCountryCodes.count == IBANContext.supportedCountryCount)
        let components = try NSRegularExpression(pattern: "([0-9]+)!([nac])")

        for country in registry.countries {
            // Expand the published registry notation independently of the Core parser.
            let structure = country.bbanStructure as NSString
            var kinds: [IBANInputKind] = [.alphabetic, .alphabetic, .numeric, .numeric]
            for match in components.matches(in: country.bbanStructure, range: NSRange(location: 0, length: structure.length)) {
                let count = try #require(Int(structure.substring(with: match.range(at: 1))))
                let kind: IBANInputKind
                switch structure.substring(with: match.range(at: 2)) {
                case "n": kind = .numeric
                case "a": kind = .alphabetic
                default: kind = .alphanumeric
                }
                kinds += Array(repeating: kind, count: count)
            }
            #expect(kinds.count == country.ibanLength)
            let example = Array(country.example)

            for position in 2..<country.ibanLength {
                let prefix = String(example.prefix(position))
                let guidance = try #require(IBANContext.guidance(for: prefix), "\(country.countryCode) position \(position)")
                #expect(guidance.countryCodes == [country.countryCode])
                #expect(guidance.context?.normalized == prefix)
                #expect(guidance.context?.expectedLength == country.ibanLength)
                #expect(guidance.expectedInputKind == kinds[position], "\(country.countryCode) position \(position)")
                let allowed = kinds[position] == .numeric ? digits : kinds[position] == .alphabetic ? letters : letters.union(digits)
                #expect(guidance.allowedCharacters == allowed, "\(country.countryCode) position \(position)")

                if kinds[position] != .alphanumeric {
                    let wrongCharacter = kinds[position] == .numeric ? "A" : "0"
                    #expect(IBANContext.guidance(for: prefix + wrongCharacter) == nil,
                            "\(country.countryCode) rejects wrong class at \(position)")
                }
            }

            let groupedLowercase = stride(from: 0, to: example.count, by: 4).map { start in
                String(example[start..<min(start + 4, example.count)]).lowercased()
            }.joined(separator: "\u{00A0}")
            let complete = try #require(IBANContext.guidance(for: groupedLowercase))
            #expect(complete.context?.normalized == country.example)
            #expect(complete.context?.status == .valid, "Official example for \(country.countryCode)")
            #expect(complete.allowedCharacters.isEmpty)
            #expect(complete.expectedInputKind == nil)
            #expect(IBANContext.guidance(for: country.example + "0") == nil)
        }
    }
}

@Test func groupedOutputFromNormalizedCharacters() {
    #expect(IBANContext.guidance(for: "de89 37")?.context?.grouped == "DE89 37")
}

@Test func fieldRejectsImpossibleEditsAndKeepsChecksumFailuresEditable() {
    var field = IBANFieldState()
    #expect((field.replace(with: "g")) == true)
    #expect(field.suggestions.contains("GB"))
    #expect((!field.replace(with: "GZ")) == true)
    #expect(field.value == "G")
    #expect((field.replace(with: "gb82")) == true)
    #expect(field.keyboard == .alphabetic)
    #expect((field.replace(with: "gb82 west")) == true)
    #expect(field.keyboard == .numeric)
    #expect((field.replace(with: "DE89370400440532013001")) == true)
    #expect(field.status == .invalid)
    #expect(field.keyboard == nil)
    #expect((field.replace(with: "DE89370400440532013000")) == true)
    #expect(field.status == .valid)
    #expect(field.grouped == "DE89 3704 0044 0532 0130 00")
}

@Test func displayNormalizesBeforeGroupingWithoutRepairingInvalidCharacters() {
    #expect(IBANContext.compactInput("gb82 west") == "GB82WEST")
    #expect(IBANContext.compactInput("DЕ") == nil)
    #expect(IBANContext.compactInput("DE\n89") == nil)
    #expect(IBANContext.grouped("GB82WEST1") == "GB82 WEST 1")
}

@Test func editorKeepsLogicalPositionWhenRegrouping() {
    var field = IBANFieldState()
    let fifth = field.applyDraft("de893", caret: 5)
    #expect(field.grouped == "DE89 3")
    #expect(fifth == 6)
    let middle = field.applyDraft("DE89 33704 0044", caret: 6)
    #expect(field.grouped == "DE89 3370 4004 4")
    #expect(middle == 6)
    let paste = field.applyDraft("DE89 37 04 0044", caret: 10)
    #expect(field.grouped == "DE89 3704 0044")
    #expect(paste == 9)
    let backspace = field.applyDraft("DE8 3704 0044", caret: 3)
    #expect(field.grouped == "DE83 7040 044")
    #expect(backspace == 3)
    let insertion = field.applyDraft("DE893 7040 044", caret: 4)
    #expect(insertion == 4)
    #expect(field.value == "DE8937040044")
    let invalid = field.applyDraft("DE89 A3704 0044", caret: 6)
    #expect(invalid == nil)
    #expect(field.grouped == "DE89 3704 0044")
}

@Test func caretGuidesInsideACompleteGroupedIBAN() {
    var field = IBANFieldState()
    field.replace(with: "GB82 WEST 1234 5698 7654 32")
    for (offset, kind) in [(0, IBANInputKind.alphabetic), (2,.numeric), (4,.alphabetic),
                           (5,.alphabetic), (7,.alphabetic), (9,.numeric), (10,.numeric)] {
        field.moveCaret(to: offset)
        #expect(field.keyboard == kind)
        #expect(field.allowedCharacters.contains(kind == .numeric ? "1" : "W") || offset == 0)
        #expect(field.status == .valid)
        #expect(field.value == "GB82WEST12345698765432")
    }
    field.moveCaret(to: field.grouped.count)
    #expect(field.keyboard == nil)
    field.applyDraft("GB82 WEST 1234 5698 7654 32", caret: 6)
    #expect(field.keyboard == .alphabetic)
}
