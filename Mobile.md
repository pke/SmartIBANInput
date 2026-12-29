# SmartIBAN mobile components

## Optional keyboard suggestions

All four demos enable the accessory. The library leaves it off by default.

* UIKit uses `field.showsSuggestions = true`. SwiftUI uses
  `IBANField(editor: $editor, showsSuggestions: true)`. Both attach to the
  native text field's input accessory, independently of the selected keyboard.
  At alphanumeric positions the accessory displays a digit row above the
  alphabetic keyboard. Taps use the same insertion path as ordinary input.
* Android Views use `val bar = IbanSuggestionBar(field)` from `app.smartiban.view`.
  Place it below the scrollable content, inside the IME insets, and call
  `bar.render(state)` from the field's change callback. Show it only while
  the field is focused and the keyboard is visible.
* Compose uses `app.smartiban.compose.IbanSuggestionBar(state, { state = it })`
  below the scrolling content of an IME-padded column. Share the same state
  with the field. Omit the bar to disable suggestions.

The demos use German labels. Use the structured section, country candidates,
keyboard and validation status to supply another language. The check digits
occupy positions 3 and 4. Bank boundaries are explicit for DE, GB, IE and NL.
Other formats use a generic national account prompt after the check digits.
This does not change validation or the character mask. Country buttons scroll
horizontally. Selecting GB after G replaces the prefix and requests digits.
An IME can ignore that request.

Android View keeps the draft, selection and focus in memory during activity
recreation. It does not write account numbers into saved instance state.

## SwiftUI on iOS 16+

Open [SmartIBANSwiftUIDemo.xcodeproj](SwiftUIDemo/SmartIBANSwiftUIDemo.xcodeproj)
and select the SmartIBANSwiftUIDemo scheme. For physical devices choose your signing team.
The sample uses a local Swift package. The UI test exercises the German Apple keyboard,
checks valid and invalid samples, and deletes and restores E inside WEST. It assumes
the standard iPhone 13 Pro text size and keyboard layout.

Add the SmartIBANSwiftUI and SmartIBANInput package products to an iOS target.
The SwiftUI field binds an IBANEditor, which holds both compact text and the
zero-based insertion point. It wraps the same IBANTextField used by the UIKit
demo. It only reapplies external changes when the editor differs, so a SwiftUI
refresh does not reset the caret.

```swift
import SwiftUI
import SmartIBANInput
import SmartIBANSwiftUI

struct PaymentField: View {
    @State private var editor = IBANEditor()
    let submit: (String) -> Void

    var body: some View {
        VStack {
            IBANField(editor: $editor, showsSuggestions: true)
            Button("Übernehmen") { submit(editor.value) }
                .disabled(editor.status != .valid)
        }
    }
}
```

For external updates, call `editor.edit(0..<editor.value.count, inserting: text)`.
Use `editor.select(6)` to position the caret between E and S in the GB example.

## Jetpack Compose on Android 6+

Open the repository in Android Studio, choose compose-demo and run it on the device.
The app includes two field implementations. Use the selector below the copy button
to compare the Compose Material field with the embedded Android View. Finish a
partially deleted bank code before switching. The text is retained when changing
implementations. The new field positions its caret at the end.

```sh
./gradlew :compose-demo:assembleDebug :compose:testDebugUnitTest :kotlin:test
```

Add `implementation(project(":compose"))` in the same Gradle build.
For an external build include the kotlin, android-view and compose modules.
Use compact ASCII text as the source of truth. Keep the entire state received
from the callback, including transient edits with a temporarily invalid format.

```kotlin
import androidx.compose.material3.*
import androidx.compose.runtime.*
import app.smartiban.analyze
import app.smartiban.compose.IbanField

@Composable
fun PaymentField(submit: (String) -> Unit) {
    var state by remember { mutableStateOf(analyze("")) }
    IbanField(value = state.value, onChange = { state = it })
    Button(onClick = { submit(state.value) }, enabled = state.valid) {
        Text("Übernehmen")
    }
}
```

For the AndroidView alternative, import and use
`app.smartiban.compose.NativeIbanField` with the same arguments.
The host can render the country list using the `app.smartiban.countries` extension.

## Sharing and interop

Run `python3 scripts/shared_lines.py` from the repository root. The script counts
nonblank source lines excluding full-line comments in the library files used
by each field. It omits generated masks, demos, tests, and build files. The
denominator is the shared source plus that field's adapter, not the whole
repository. Lines measure source reuse, not runtime performance.

The SwiftUI wrapper shares the UIKit field and Swift editor. The Android
implementations share the Kotlin engine, and NativeIbanField also reuses the
Android EditText. The iOS and Android engines have separate implementations.
They share the same country registry. The mask generator reads
[iban-registry.json](swift/iban-registry.json) for the C, JavaScript, Rust, Delphi and Kotlin engines.

The [C header](native/include/smartiban.h) exposes iban_analyze and
iban_analyze_at with a C ABI. Link the C implementation in native/smartiban.c.
C++ can include the C header directly or use [smartiban.hpp](native/include/smartiban.hpp).
Objective-C can include the same header. See [the Foundation example](tests/objc.m).
Offsets and lengths in this ABI count UTF-8 bytes. For a header-only build, copy
[dist/smartiban.h](dist/smartiban.h). Rust and Delphi implement analysis
directly in their own languages. Neither needs a C library. See the
[single-file guide](SingleFile.md) for all self-contained fields.

```sh
cmake -S . -B build/abi
cmake --build build/abi
ctest --test-dir build/abi --output-on-failure
cargo test --manifest-path rust/Cargo.toml
```

On Apple hosts CTest includes Objective-C in addition to C and C++.

## Physical device results

The SwiftUI app on the iPhone 13 Pro and the Compose app on the Pixel 8 both
passed the manual or automated correction of GB82 WE|ST, including deleting E,
restoring E and switching to the numeric suffix. On Android this edit was
checked with both Gboard and SwiftKey in the Compose field.

The separate rapid-entry test tapped GB82WEST12345698765432 with a target
interval of 105 ms. Success required the exact text with no selection and the
caret at the end. Use these results for the tested builds and device settings
only. A single failure is sufficient to keep rapid-entry acceptance open.

| Device | Field | Keyboard | Exact trials |
|---|---|---|---:|
| iPhone 13 Pro | SwiftUI | Apple German QWERTZ | 20/20 |
| Pixel 8 | Compose Material | Gboard | 19/20 |
| Pixel 8 | Compose Material | Microsoft SwiftKey | 4/20 |
| Pixel 8 | Compose with AndroidView | Gboard | 19/20 |
| Pixel 8 | Compose with AndroidView | Microsoft SwiftKey | 1/20 |

The iPhone used a temporary, instrumented copy of the SwiftUI demo with 20
trials in one launch. The mean first-to-last update span was 2212.35 ms for
21 intervals, equivalent to 9.49 characters/s. The normal demo was reinstalled.
The checked-in SwiftUI UI test covers editing, not the temporary timing harness.
iOS used longer press durations to account for XCTest event scheduling.
Android used 45 ms touches over three launches (10, 5 and 5 trials) per
configuration. Individual touch timings can vary with main-thread latency.
The platforms' rates are therefore not a controlled comparison of keyboard latency.

Both failed Gboard entries produced GB21ESTW2345698765432. SwiftKey failures
produced GB82ESTQ2345698765432. Both strings are incomplete and copying is
disabled. Those strings suggest a layout transition lag, but do not locate the
cause. Never infer a missing bank character from a timing pattern.

The opt-in Android test requires the unlocked Pixel 8 in portrait with
1080 × 2400 resolution and the tested German keyboard layout and height.
Confirm key positions before running it on another configuration. Select
Gboard or SwiftKey first. Run with native false for Compose, true for the
AndroidView alternative. Use the serial of the target device if needed.

```sh
./gradlew :compose-demo:installDebug :compose-demo:installDebugAndroidTest
adb shell am instrument -w -e class app.smartiban.composedemo.IbanRapidEntryDeviceTest \
  -e native false -e ibanInterval 105 -e ibanTrials 5 \
  app.dudesoft.smartiban.compose.test/androidx.test.runner.AndroidJUnitRunner
```
