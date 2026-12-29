import SmartIBANInput
import UIKit

extension IBANValidationStatus {
    var demoTint: UIColor? {
        switch self {
        case .valid: .systemGreen.withAlphaComponent(0.22)
        case .invalid: .systemRed.withAlphaComponent(0.20)
        case .incomplete: nil
        }
    }
}

import SmartIBANUIKit

extension IBANEditor {
    var heading: String {
        let code = String(value.prefix(2))
        guard let expectedLength else { return "Land auswählen  ·  \(value.count) Zeichen" }
        let country = Locale(identifier: "de").localizedString(forRegionCode: code) ?? code
        return "\(ibanFlag(code))  \(code)  \(country)  ·  \(value.count)/\(expectedLength)"
    }

    var resultHeading: String {
        switch status {
        case .valid: "✓ IBAN gültig · Ohne Leerzeichen"
        case .invalid: "Prüfsumme falsch · Ohne Leerzeichen"
        case .incomplete: "Unvollständig · Ohne Leerzeichen"
        }
    }
}
