#if canImport(UIKit) && canImport(SwiftUI)
import SmartIBANInput
import SmartIBANUIKit
import SwiftUI
import UIKit

/// A controlled iOS field. The binding contains compact text and the logical caret.
@MainActor public struct IBANField: UIViewRepresentable {
    @Binding private var editor: IBANEditor
    private let font: UIFont?
    private let showsSuggestions: Bool
    private let placeholder: String
    private let backgroundColor: UIColor?

    public init(editor: Binding<IBANEditor>, placeholder: String = "IBAN", backgroundColor: UIColor? = nil, showsSuggestions: Bool = false, font: UIFont? = nil) {
        self.font = font
        self.showsSuggestions = showsSuggestions
        _editor = editor
        self.placeholder = placeholder
        self.backgroundColor = backgroundColor
    }

    public func makeUIView(context: Context) -> IBANTextField {
        let field = IBANTextField(frame: .zero)
        if let font { field.font = font }
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    public func updateUIView(_ field: IBANTextField, context: Context) {
        field.showsSuggestions = showsSuggestions
        field.placeholder = placeholder
        field.backgroundColor = backgroundColor
        field.onStateChange = { [binding = $editor] next in
            if binding.wrappedValue != next { binding.wrappedValue = next }
        }
        field.setEditor(editor)
    }
}
#endif
