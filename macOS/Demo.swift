import SwiftUI
import SmartIBANInput

@main
struct Demo: App {
    var body: some Scene {
        Window("SmartIBAN", id: "demo") {
            DemoView()
        }
        .windowResizability(.contentSize)
    }
}

enum DemoTheme {
    case system, light, dark

    func scheme(for system: NSAppearance) -> ColorScheme {
        switch self {
        case .system: system.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light
        case .light: .light
        case .dark: .dark
        }
    }
}

struct DemoView: View {
    @State private var field: IBANFieldState

    init(field: IBANFieldState = IBANFieldState()) {
        _field = State(initialValue: field)
    }

    @State private var theme = DemoTheme.system
    @State private var systemAppearance = NSApp.effectiveAppearance
    @State private var rejected = false
    private let examples = ["DE89370400440532013000", "GB82WEST12345698765432", "FR1420041010050500013M02606"]

    private var validationTint: Color {
        switch field.status {
        case .valid: .green.opacity(0.22)
        case .invalid: .red.opacity(0.20)
        case .incomplete: .clear
        }
    }

    private var keyboard: String {
        switch field.keyboard {
        case .alphabetic: "Buchstaben"
        case .numeric: "Ziffern"
        case .alphanumeric: "Buchstaben und Ziffern"
        case nil: "Vollständig"
        }
    }

    private func edit(_ text: String) {
        rejected = !field.replace(with: text)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 12) {
                Image(systemName: "building.columns.fill")
                    .font(.title).foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(Color(red: 0.13, green: 0.28, blue: 0.69), in: .rect(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 3) {
                    Text("SmartIBAN").font(.title.bold())
                    Text("Eingabe und Prüfung auf diesem Mac")
                }
                Spacer()
                Picker("Darstellung", selection: $theme) {
                    Text("System").tag(DemoTheme.system)
                    Text("Hell").tag(DemoTheme.light)
                    Text("Dunkel").tag(DemoTheme.dark)
                }.labelsHidden().frame(width: 104)
            }
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("IBAN").font(.headline)
                    Spacer()
                    if let length = field.expectedLength {
                        Text("\(field.value.count) / \(length)").monospacedDigit()
                    }
                }
                HStack {
                    IbanEditor(field: $field, onRejected: { rejected = $0 })
                        .frame(height: 24)
                    Button("Löschen", systemImage: "xmark.circle.fill") { edit("") }
                        .labelStyle(.iconOnly).buttonStyle(.plain).disabled(field.value.isEmpty)
                }
                .padding(14)
                .background(validationTint, in: .rect(cornerRadius: 10))
                .background(.background, in: .rect(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.accentColor, lineWidth: 2))
                HStack {
                    if !field.suggestions.isEmpty {
                        ForEach(field.suggestions, id: \.self) { code in
                            Button(code) { edit(code) }
                        }
                    } else {
                        Label(keyboard, systemImage: "keyboard")
                    }
                    Spacer()
                    if rejected {
                        Label("Eingabe abgelehnt", systemImage: "exclamationmark.triangle")
                    }
                }.frame(height: 26)
            }
            GroupBox {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Elektronisches Format").font(.headline)
                        Spacer()
                        switch field.status {
                        case .incomplete: Label("Unvollständig", systemImage: "circle.dotted")
                        case .invalid: Label("Prüfsumme falsch", systemImage: "xmark.octagon.fill")
                        case .valid: Label("IBAN gültig", systemImage: "checkmark.seal.fill")
                        }
                    }
                    Text(field.value.isEmpty ? "—" : field.value)
                        .font(.system(size: 18, weight: .medium, design: .monospaced))
                        .textSelection(.enabled)
                    Divider()
                    HStack {
                        Label("Ohne Leerzeichen", systemImage: "doc.on.doc")
                        Spacer()
                        Button("IBAN kopieren") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(field.value, forType: .string)
                        }.disabled(field.status != .valid || rejected)
                    }
                }
                .padding(12)
                .background(validationTint, in: .rect(cornerRadius: 10))
            }
            HStack {
                Text("Beispiele").font(.headline)
                ForEach(examples, id: \.self) { example in
                    Button(String(example.prefix(2))) { edit(example) }
                }
                Button("Prüffehler") { edit("DE89370400440532013001") }
                Spacer()
                Text("\(IBANContext.supportedCountryCount) Länderformate")
            }
        }
        .padding(28)
        .frame(width: 630)
        // Resetting the preference to nil can leave SwiftUI text in the previous
        // scheme. Observe the app appearance independently of the window override.
        .preferredColorScheme(theme.scheme(for: systemAppearance))
        .onReceive(NSApp.publisher(for: \.effectiveAppearance)) { systemAppearance = $0 }
    }
}
