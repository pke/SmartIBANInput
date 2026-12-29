import SwiftUI
import SmartIBANInput

/// Keep the live AppKit field editor in sync even when a rejected edit leaves
/// the model unchanged. SwiftUI's TextField can retain its own draft until blur.
struct IbanEditor: NSViewRepresentable {
    @Binding var field: IBANFieldState
    var onRejected: (Bool) -> Void = { _ in }
    private var value: String { field.grouped }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSTextField {
        let input = NSTextField()
        input.delegate = context.coordinator
        context.coordinator.observe(input)
        input.isBordered = false
        input.drawsBackground = false
        input.focusRingType = .none
        input.usesSingleLineMode = true
        input.font = .monospacedSystemFont(ofSize: 20, weight: .regular)
        input.placeholderString = "Mit dem Ländercode beginnen"
        input.setAccessibilityLabel("IBAN")
        input.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return input
    }

    func updateNSView(_ input: NSTextField, context: Context) {
        context.coordinator.owner = self
        context.coordinator.updating = true
        defer { context.coordinator.updating = false }
        if (input.currentEditor()?.string ?? input.stringValue) != value {
            input.stringValue = value
            input.window?.makeFirstResponder(input)
            input.currentEditor()?.selectedRange = NSRange(location: value.utf16.count, length: 0)
        }
    }

    @MainActor final class Coordinator: NSObject, NSTextFieldDelegate {
        var owner: IbanEditor
        weak var input: NSTextField?
        var updating = false
        init(_ owner: IbanEditor) { self.owner = owner }

        func observe(_ input: NSTextField) {
            self.input = input
            NotificationCenter.default.addObserver(self, selector: #selector(selectionChanged(_:)),
                name: NSTextView.didChangeSelectionNotification, object: nil)
        }

        @objc private func selectionChanged(_ notification: Notification) {
            guard !updating, let editor = notification.object as? NSTextView,
                  editor === input?.currentEditor(), editor.string == owner.value else { return }
            owner.field.moveCaret(to: editor.selectedRange().location)
        }

        // Treat a separator and the adjacent character as one deletion.
        // Leave the native editor in charge of selection, clipboard and undo.
        func control(_ control: NSControl, textView: NSTextView,
                     doCommandBy command: Selector) -> Bool {
            let selection = textView.selectedRange()
            guard selection.length == 0 else { return false }
            let pos = selection.location
            let text = textView.string as NSString
            if command == #selector(NSResponder.deleteBackward(_:)),
               pos >= 2, pos <= text.length, text.character(at: pos - 1) == 32 {
                textView.setSelectedRange(NSRange(location: pos - 2, length: 2))
            } else if command == #selector(NSResponder.deleteForward(_:)),
                      pos + 1 < text.length, text.character(at: pos) == 32 {
                textView.setSelectedRange(NSRange(location: pos, length: 2))
            }
            return false
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let input = notification.object as? NSTextField,
                  let editor = input.currentEditor() else { return }
            let draft = editor.string
            let cursor = editor.selectedRange.location
            var candidate = owner.field
            let mapped = candidate.applyDraft(draft, caret: cursor)
            let result = mapped == nil ? owner.value : candidate.grouped
            if draft != result {
                let fallback = max(0, cursor + result.utf16.count - draft.utf16.count)
                editor.string = result
                editor.selectedRange = NSRange(location: min(mapped ?? fallback, result.utf16.count), length: 0)
                if let view = editor as? NSTextView { view.scrollRangeToVisible(view.selectedRange()) }
            }
            owner.onRejected(mapped == nil)
            owner.field = candidate
            owner.field.moveCaret(to: editor.selectedRange.location)
        }
    }
}
