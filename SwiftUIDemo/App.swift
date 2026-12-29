import SmartIBANInput
import SmartIBANSwiftUI
import SwiftUI
import UIKit

@main struct Demo: App {
    var body: some Scene {
        WindowGroup { DemoView() }
    }
}

private struct DemoView: View {
    @State private var editor = IBANEditor()
    @State private var appearance: ColorScheme?
    @State private var copied = false

    var body: some View {
        let tint = editor.status.demoTint
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text("IBAN prüfen").font(.title.bold())
                    VStack(alignment: .leading, spacing: 5) {
                        Text(editor.heading).font(.subheadline)
                        IBANField(editor: $editor, placeholder: "GB82 WEST …", backgroundColor: tint, showsSuggestions: true,
                                  font: .monospacedSystemFont(ofSize: 17.5, weight: .semibold))
                            .frame(height: 72)
                            .accessibilityIdentifier("iban")
                        Divider()
                        Text(editor.germanHint).font(.subheadline).accessibilityIdentifier("status")
                    }
                    .padding(10)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                    VStack(alignment: .leading, spacing: 6) {
                        Text(editor.resultHeading).font(.headline)
                        Text(editor.value.isEmpty ? "—" : editor.value).font(.body.monospaced())
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(tint.map { Color(uiColor: $0) } ?? Color.secondary.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: 14))
                    Button {
                        UIPasteboard.general.string = editor.value
                        copied = true
                    } label: {
                        Label(copied ? "Kopiert" : "IBAN kopieren", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .frame(maxWidth: .infinity, minHeight: 36)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(editor.status != .valid)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72))]) {
                        sample("GB", "GB82WEST12345698765432")
                        sample("DE", "DE89370400440532013000")
                        sample("Fehler", "GB82WEST12345698765433")
                        sample("Leeren", "")
                    }

                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("SmartIBAN")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Text("SwiftUI").font(.footnote.monospaced().weight(.semibold))
                        .foregroundStyle(.secondary).fixedSize().frame(minWidth: 64)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Picker("Darstellung", selection: $appearance) {
                            Text("System").tag(nil as ColorScheme?)
                            Text("Hell").tag(ColorScheme.light as ColorScheme?)
                            Text("Dunkel").tag(ColorScheme.dark as ColorScheme?)
                        }
                    } label: {
                        Image(systemName: appearance == .light ? "sun.max" : appearance == .dark ? "moon" : "circle.lefthalf.filled")
                    }.accessibilityLabel("Darstellung")
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(appearance)
        .onChange(of: editor.value) { _ in copied = false }
    }

    private func sample(_ name: String, _ value: String) -> some View {
        Button {
            editor.edit(0..<editor.value.count, inserting: value)
        } label: {
            Text(name).frame(maxWidth: .infinity, minHeight: 32)
        }.buttonStyle(.bordered)
    }
}
