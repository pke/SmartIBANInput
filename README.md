# SmartIBANInput

[Try the playground](https://pke.fyi/SmartIBANInput/) · [Download current components](https://pke.fyi/SmartIBANInput/SmartIBANInput.zip) · [Beta releases](https://github.com/pke/SmartIBANInput/releases) · [Integration guide](SingleFile.md)

Local IBAN entry and formatting for desktop, mobile and web. The Swift engine and the registry were extracted from Keybowski. No network, storage or telemetry is used by the engines.

## Beta status

See [mobile test results](Mobile.md) for rapid keyboard transitions on Android.
Delphi VCL and FireMonkey controls still need verification in RAD Studio.
Validation checks structure and checksum, not account ownership or existence.

The original project code is [MIT licensed](LICENSE). See [registry sources and notices](IBAN-NOTICE.md) for the separately attributed SWIFT metadata. Third-party components retain their respective licenses.

## Interactive web demo

The German playground in `site/` mounts the actual Vanilla JS, React, Vue,
Angular and Web Component fields. It uses local assets and displays the
engine's requested keyboard. Mobile browsers and keyboards decide when to
apply an input mode change. The page never sends field contents to a server.

Use Node 24+, npm, zip and Python 3. Run `npm ci`, `npm run site:build` and
`npm run site:serve`. Open http://127.0.0.1:4173/. The output in
`build/pages/` is static and works under a project subpath.

With Google Chrome installed, run `node node_modules/playwright-core/cli.js install webkit`
and `npm run site:test`. This checks desktop Chrome and mobile touch emulation
in Chrome and WebKit, including all country examples on desktop.
Every push to `main` triggers the Publish IBAN Playground workflow.
The workflow runs the web tests and Chrome desktop and mobile checks before deploying to
[GitHub Pages](https://pke.fyi/SmartIBANInput/). It can also be triggered
manually on `main`. A separate cross-browser workflow includes WebKit on changes to the playground and web components.

## Copy a single file

Choose one [standalone file](SingleFile.md) from [dist/](dist/). Each field includes its engine and the registry. Run `npm ci`, `npm run generate` and `npm run test:dist` to rebuild and verify the copies.

## Delphi demos

Open [SmartIBANVCLDemo.dpr](dist/SmartIBANVCLDemo.dpr) or
[SmartIBANFMXDemo.dpr](dist/SmartIBANFMXDemo.dpr) in RAD Studio.
Each demo is standalone. For integration copy [SmartIBANVCL.pas](dist/SmartIBANVCL.pas)
or [SmartIBANFMX.pas](dist/SmartIBANFMX.pas). See the [Delphi guide](SingleFile.md#delphi-vcl-and-firemonkey).

## Try it on macOS

Run `scripts/demo.sh` and open `build/SmartIBAN.app`. The app uses a local ad-hoc signature. Type `g`, select GB and enter `82west`. The field uppercases letters and switches the hint from digits to letters and back to digits. The field groups the IBAN as you type. Try Backspace after a space, forward Delete before a space, or paste over a selection spanning several groups. The example buttons also demonstrate checksum failure. Copying produces the compact uppercase value.

## Native mobile fields and demos

See [SwiftUI, Jetpack Compose, sharing and C interop](Mobile.md) for the declarative components and demo apps.

Both fields store uppercase compact ASCII text and draw the gaps. Selection offsets
exclude those gaps. The state callbacks report keyboard hints when the caret moves,
even when the value has not changed. A deletion can temporarily shift a digit into
a bank's letter block. The editor keeps the remaining text and withholds validity
until the draft is corrected. Always gate submission on validity.

### UIKit

Open [SmartIBANDemo.xcodeproj](iOSDemo/SmartIBANDemo.xcodeproj) and run the
SmartIBANDemo scheme on an iOS 16+ simulator. The project uses the local Swift
package. For a physical device select your development team. Command-U runs
the correction and validation test with default text size and German QWERTZ.

Add the SmartIBANUIKit and SmartIBANInput package products to your target.
IBANTextField owns its UITextField delegate. Use setIBAN for programmatic updates
and onStateChange for text and selection updates. Use the editor value for
submission and grouped for display.

```swift
import UIKit
import SmartIBANInput
import SmartIBANUIKit

let field = IBANTextField(frame: .zero)
field.onStateChange = { [weak submitButton] state in
    submitButton?.isEnabled = state.status == .valid
}
field.setIBAN("gb82 west 1234 5698 7654 32")
```

### Android Views

Open this repository in Android Studio and run android-demo on API 23+.
The sample uses a native EditText with Material buttons. The field only
needs the Kotlin engine and the Android framework.

```sh
./gradlew :android-demo:assembleDebug :android-view:assembleRelease :kotlin:jar
./gradlew :android-demo:connectedDebugAndroidTest
```

Use `implementation(project(":android-view"))` in this build. For a local
binary integration include both android-view-release.aar and the Kotlin engine
JAR on the app classpath. The AAR alone does not embed its dependency.

```xml
<app.smartiban.view.IbanEditText
    android:id="@+id/iban"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:hint="IBAN" />
```

```kotlin
val field = findViewById<app.smartiban.view.IbanEditText>(R.id.iban)
submitButton.isEnabled = field.state.valid
field.onStateChange = { state -> submitButton.isEnabled = state.valid }
field.setText("gb82 west 1234 5698 7654 32")
field.setSelection(field.length())
```

### Demo walkthrough

Type G for matching country codes or select GB or DE to load a sample.
Tap between E and S in WEST, delete E and type it again. The copy button
becomes available again once the checksum passes. Tap a digit group to
request a numeric keyboard. Fehler loads a bad checksum. Leeren clears the
field. Copying is explicit and uses the compact value. Both demos default
to system appearance and include light and dark overrides.

## Input contract

Pass the proposed whole field after each edit, including paste and deletion. Keep a previous accepted value to roll back impossible edits. Allow a structurally complete value with a bad checksum so it can be corrected. Submit only a valid value. Keyboard and allowed-character hints describe the insertion point. Validation, formatting and the electronic value always cover the entire field. When the selection changes, use its lower endpoint, including for a range selected backwards. Both sides of a grouping space refer to the same logical character. For example, in GB82 WEST 1234 the offsets 4 through 8 request letters and offsets 9 and 10 request digits. At the end of a complete IBAN the engine returns no next character.

The default API uses the end of the field. For an explicit position use analyze(text, caret) in JS or Kotlin, IBANContext.guidance(for:caret:) in Swift, or AnalyzeAt in Delphi. These offsets are zero-based UTF-16 positions in the supplied text. For C use iban_analyze_at, for C++ smartiban::analyze(text, caret) and for Rust analyze_at. These three accept a UTF-8 byte offset on a character boundary. The macOS demo, web adapters, React Native and Compose observe selection changes even without an edit.

| Prefix | Allowed next input | Keyboard |
|---|---|---|
| D | E, J, K, O | alpha |
| DE | 0–9 | numeric |
| GB82 | A–Z | alpha |
| GB82WEST | 0–9 | numeric |
| FR142004101005 | A–Z or 0–9 | alphanumeric |
| Complete national format | none | none |

Only ASCII letters and digits, ordinary spaces and nonbreaking spaces are accepted. Electronic output is uppercase without separators. Printed output groups four characters at a time. The engine selects the keyboard type. Adapters translate it to platform hints. OS keyboards can ignore changes while focused. Mixed fields must allow letters and digits.

The registry covers 89 national formats in release 103. Validation includes position classes, length, check digits 02–98 and MOD 97-10. It does not establish account existence, ownership or domestic validity. See [registry provenance](IBAN-NOTICE.md).

## Editing

The visible macOS, web, React Native and Compose fields group characters in fours while editing. A separator appears only once the following character exists. Compact values remain the source for callbacks, validation, the demo copy button and form submission. On the web, bind transfers the name to a hidden compact input. Address the visible input by id or ref. The custom element exposes the compact value through its value property.

Swift editors call IBANFieldState.moveCaret(to:) for selection changes in the grouped display. They can pass the edited draft and UTF-16 caret to IBANFieldState.applyDraft(_:caret:). A successful edit returns the caret for the new grouped string. A rejected edit returns nil and preserves the previous field. Intercept deletions of individual separators in the host editor to include the adjacent character in the deletion direction. Compose uses a visual transformation over the compact string.

## Native use

- **Swift**. Add this directory as a local Swift package and import SmartIBANInput. Keep a mutable IBANFieldState and call replace(with:). A false result leaves the state unchanged. Read value, grouped, suggestions, allowedCharacters, keyboard and status. IBANContext.guidance(for:) provides stateless analysis. IBANContext.detect(before:) is for text surrounding a caret.
- **Kotlin**. The JVM module exposes app.smartiban.analyze(text), returning value, formatted, allowed, keyboard, expectedLength, status and valid. For compact Android EditText controls use replacement(current, start, end, inserted) in an InputFilter.
- **Jetpack Compose**. Use app.smartiban.compose.IbanField(value = state.value, onChange = { state = it }) with state initialized by analyze(""). Disable submission until state.valid. The field uses Material 3.
- **C99**. Include native/include/smartiban.h. Call iban_analyze(bytes, byte_count, &state) with UTF-8 excluding the terminator. The caller owns the output record. Check status against IBAN_VALID. The next keyboard and allowed characters are in keyboard and allowed.
- **C++17**. Include smartiban.hpp, link smartiban and call smartiban::analyze(std::string_view).
- **Rust**. Use rust/ as a Cargo path dependency. smart_iban_input::analyze accepts &str and returns an owned State. The crate uses only the Rust standard library.
- **Delphi**. Copy dist/SmartIBAN.pas or keep delphi/SmartIBAN.pas with delphi/Masks.inc for modular builds. Analyze accepts UnicodeString and returns TIbanState. See delphi/TestIBAN.dpr.

## Web and React Native

The [playground integration guide](https://pke.fyi/SmartIBANInput/#integration)
shows setup, styling and keyboard examples for each platform.
The HTML binding sets autocomplete and autocorrect to off, disables spellchecking,
requests uppercase characters and updates inputmode as the caret moves. Browsers
can ignore these hints. The cleanup function restores previous attributes.
Use global CSS selectors such as `input[data-iban-status="checksum"]` to style
invalid checksums. Keyboard guidance is exposed as `data-iban-keyboard` with
values `alpha`, `numeric`, `alphanumeric` and `none`.

Use JS modules directly or install this directory as a local dependency. Supply the corresponding framework in the host app. Native HTML validity applies even when the field is empty. Do not bypass constraint validation with novalidate or form.submit(). Use requestSubmit() for scripted submission. Dispatch an input event after programmatic changes.

```html
<form>
  <label>IBAN <input name="iban" id="iban"></label>
  <button>Weiter</button>
</form>
<script type="module">
  import {bind} from './js/dom.js'
  const stop = bind(document.querySelector('#iban'), state => {
    // state.value, state.formatted, state.valid, state.keyboard, state.allowed
  })
  // Call stop() on teardown.
</script>
```

| Module | API |
|---|---|
| js/core.js | analyze(text) returns status format, incomplete, checksum or valid |
| js/element.js | Import once, then use &lt;smart-iban name="iban"&gt;&lt;/smart-iban&gt; and listen for ibanchange.detail |
| js/react.js | IbanInput with defaultValue, name and onState. Uncontrolled input |
| js/react-native.js | IbanInput with defaultValue and onState. Gate actions on state.valid |
| js/vue.js | IbanInput emits state |
| js/angular.ts | Import the standalone IbanInput component. Use &lt;smart-iban-input (state)="iban = $event"&gt;&lt;/smart-iban-input&gt; in a native form. The generated JS entry is for JIT |

## Builds and tests

Use Swift 6, Node 24 or newer, a C/C++ toolchain, Rust and JDK 17 with Android SDK 36.

```sh
swift test
npm ci
npm test
cmake -S . -B build/native -DBUILD_SHARED_LIBS=ON
cmake --build build/native
ctest --test-dir build/native --output-on-failure
cargo test --manifest-path rust/Cargo.toml
./gradlew :kotlin:test :compose:testDebugUnitTest
# Free Pascal in Delphi mode on macOS
fpc -B -Mdelphi -Fudelphi delphi/TestIBAN.dpr
./delphi/TestIBAN
```

C++ and Objective-C use the C engine. Rust and Delphi have native implementations. The JS adapters share the JavaScript engine. Kotlin and Swift run natively. All implementations use the same registry. After a registry update, run `npm run generate` to rebuild all language tables, standalone files and C fixtures, and rerun the suites. The JS tests mount real framework components in jsdom, with react-native-web for TextInput. Compose tests cover edit acceptance and keyboard options on the JVM.

## Keybowski

Keep SmartIBANInput and keybowski in sibling directories. Keybowski links swift/IBANContext.swift and swift/iban-registry.json by relative symlink. Its existing CoreResources provider locates the bundled registry in both keyboard and host. The standalone Swift package uses Bundle.module. Android stages the shared Swift source for cross-compilation and also uses kotlin/src/main/kotlin for its native fields. Update the engine here.
