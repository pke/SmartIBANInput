import Foundation

while let row = readLine() {
    let v = row.components(separatedBy: "\t")
    let hint = IBANContext.guidance(for: v[0], caret: Int(v[1])!)
    let status: Int
    switch hint?.context?.status {
    case .valid: status = 3
    case .invalid: status = 2
    default: status = hint == nil ? 0 : 1
    }
    let keyboard: Int
    switch hint?.expectedInputKind {
    case .alphabetic: keyboard = 1
    case .numeric: keyboard = 2
    case .alphanumeric: keyboard = 3
    case nil: keyboard = 0
    }
    var field = IBANFieldState()
    let accepted = field.replace(with: v[0])
    let actual = [String(status), String(keyboard), String(field.expectedLength ?? 0),
                  field.value, field.grouped, hint?.allowedCharacters.sorted().joined() ?? ""]
    precondition(accepted == (hint != nil) && actual == Array(v.dropFirst(3)), "\(row) -> \(actual)")
}

let edits = try String(contentsOfFile: "edits.tsv", encoding: .utf8)
var editor = IBANEditor()
for row in edits.split(separator: "\n") {
    let v = row.components(separatedBy: "\t")
    precondition(editor.value == v[0])
    editor.select(Int(v[1])!)
    editor.edit(editor.caret..<Int(v[2])!, inserting: v[3])
    precondition([editor.value, String(editor.caret), String(editor.status == .valid)] == Array(v.dropFirst(4)))
}

var mac = IBANFieldState()
precondition(mac.replace(with: "GB82 WEST 1234 5698 7654 32"))
precondition(mac.applyDraft("GB82 WST 1234 5698 7654 32", caret: 6) == 6)
precondition(mac.grouped == "GB82 WST1 2345 6987 6543 2" && mac.status != .valid)
precondition(mac.applyDraft("GB82 WeST1 2345 6987 6543 2", caret: 7) == 7)
precondition(mac.status == .valid)
