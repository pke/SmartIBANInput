"""Count handwritten library lines in the input paths, excluding demos and tests."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]

def lines(*files):
    return sum(1 for name in files for line in (root / name).read_text().splitlines()
               if line.strip() and not line.lstrip().startswith("//"))

swift = lines("swift/IBANContext.swift", "swift/Resources.swift", "swift/Editor.swift")
ui = lines("UIKit/IBANTextField.swift")
kotlin = lines("kotlin/src/main/kotlin/Iban.kt", "kotlin/src/main/kotlin/Editor.kt")
view = lines("android-view/src/main/kotlin/IbanEditText.kt", "android-view/src/main/kotlin/IbanGroups.kt")

for name, common, extra in [
    ("SwiftUI vs UIKit", swift + ui, lines("SwiftUI/IBANField.swift")),
    ("Compose vs Android View", kotlin, lines("compose/src/main/kotlin/IbanField.kt")),
    ("Compose AndroidView vs Android View", kotlin + view, lines("compose/src/main/kotlin/NativeIbanField.kt")),
]:
    print(f"{name}: {common}/{common + extra} shared lines ({common / (common + extra):.1%}), {extra} additional")
