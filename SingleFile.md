# Single-file integrations

For web components the binding configures autocomplete, autocorrect, spellcheck,
autocapitalize and inputmode. Style the input with `input[data-iban-status]`
and distinguish `incomplete`, `format`, `checksum` and `valid`. To show extra
digits during mixed input, wrap the field in `<div data-iban-digits="">`
before mounting it. Use `[data-iban-row]:not([hidden])` to style the generated
button group. See the [interactive guide](https://pke.fyi/SmartIBANInput/#integration)
for examples.

Enable the optional German keyboard bar with `showsSuggestions` on UIKit or SwiftUI.
For Android View use `IbanSuggestionBar(field)` and forward editor changes to
`render`. For the Compose field use `IbanSuggestionBar(state, onChange)`.
Place the Android bar immediately above the keyboard using IME insets.

Copy **one file** from `dist/` into your app. Each UI file includes the engine, country data and editor it needs. Keep your normal platform SDK and UI framework. There is no SmartIBAN package, native bridge, resource bundle, network request or code generator to install in the consuming app.

| Consumer | Copy from dist/ | Entry point |
|---|---|---|
| C99, Objective-C | smartiban.h | `iban_analyze_at(bytes, size, caret, &state)` |
| C++17 | smartiban.h | `smartiban::analyze(text, caret)` |
| Rust 2021 | smartiban.rs | `mod smartiban;` then `smartiban::analyze(text)` |
| Delphi | SmartIBAN.pas | `uses SmartIBAN;` then `AnalyzeAt(Text, Caret)` |
| Delphi VCL | SmartIBANVCL.pas | `uses SmartIBANVCL;` and `TSmartIBANEdit.Create(Self)` |
| Delphi FireMonkey | SmartIBANFMX.pas | `uses SmartIBANFMX;` and `TSmartIBANEdit.Create(Self)` |
| Delphi demo projects | SmartIBANVCLDemo.dpr or SmartIBANFMXDemo.dpr | Open either project directly in RAD Studio |
| Swift 6 | SmartIBAN.swift | `IBANContext.guidance(for: text, caret: caret)` |
| iOS 16+ UIKit | SmartIBANTextField.swift | `IBANTextField(frame: .zero)` |
| iOS 16+ SwiftUI | SmartIBANField.swift | `IBANField(editor: $editor)` with `@State private var editor = IBANEditor()` |
| macOS 14+ SwiftUI / AppKit | SmartIBANMacField.swift | `IbanEditor(field: $field)` with `@State private var field = IBANFieldState()` |
| Kotlin | SmartIBAN.kt | `analyze(text, caret)` |
| Android View | SmartIBANEditText.kt | `IbanEditText(context)` or XML `app.smartiban.IbanEditText` |
| Compose Material 3 | SmartIBANField.kt | `IbanField(value = state.value, onChange = { state = it })` |
| Compose Material 3 with AndroidView | NativeIbanField.kt | `NativeIbanField(value = state.value, onChange = { state = it })` |
| HTML / JS | smartiban.js | ES module exporting `analyze` and `bind` |
| TypeScript / DOM | smartiban.ts | `analyze`, `bind`, `IbanState` |
| Web Component | smart-iban.js | Load as a module and use `<smart-iban name="iban"></smart-iban>` |
| React | SmartIBANField.tsx | named export `IbanInput` with `onState` |
| React Native | SmartIBANNativeField.tsx | named export `IbanInput` with `onState` |
| Vue 3 | SmartIBANField.vue | default export with a `state` event |
| Angular | smart-iban.component.ts | standalone `IbanInput` with `(state)` output |

All Kotlin copies use package `app.smartiban`. In Compose initialize
`var state by remember { mutableStateOf(analyze("")) }`. The SwiftUI file includes
the UIKit field. NativeIbanField includes the Android View. Adding multiple
standalone copies to the same module can duplicate declarations. For multiple
adapters in one target, the modular packages share their engine.

For HTML, keep the input inside its form. Only the compact uppercase value is
submitted. Browser validation blocks incomplete values and checksum errors.

```html
<form>
  <label>IBAN <input name="iban" id="iban"></label>
  <button>Weiter</button>
</form>
<script type="module">
  import {bind} from './smartiban.js'
  const unbind = bind(document.querySelector('#iban'))
</script>
```

With native fields, enable submission only on a valid state. Use compact text
for storage and grouped text for display. In C, C++ and Rust the caret counts
UTF-8 bytes at character boundaries. Other analysis APIs use UTF-16 offsets.
Native iOS and Android controls keep visual spaces outside the compact model.
An editor may temporarily hold an invalid draft while correcting a bank letter.
Validation checks the format and checksum, never account existence.

## Delphi VCL and FireMonkey

Each demo is a complete project in one .dpr file. It creates the form at runtime.
Open the desired .dpr in Delphi and run it. The VCL demo targets Windows.
The FMX demo uses FireMonkey. Mobile deployment still requires the usual
RAD Studio platform SDKs and signing settings. The demos include the field
source, so they do not need a .pas, .dfm or .fmx file beside them.

To integrate into a form, copy only the corresponding .pas unit, add it to
the uses clause and declare a field named IBAN of type TSmartIBANEdit.
The following form methods work with either framework.

```pascal
procedure TMyForm.FormCreate(Sender: TObject);
begin
  IBAN := TSmartIBANEdit.Create(Self);
  IBAN.Parent := Self;
  IBAN.SetBounds(16, 40, 320, 40);
  IBAN.OnStateChange := IbanChanged;
  IBAN.TrySetIBAN('');
end;

procedure TMyForm.IbanChanged(Sender: TObject);
begin
  SubmitButton.Enabled := IBAN.Valid;
end;
```

Read Compact for submission, Text for display, Suggestions for the country
list and IbanState for the engine output. TrySetIBAN returns false for a
malformed proposal and keeps the previous value. Its optional caret argument
counts UTF-16 units in the supplied text. OnStateChange reports text and
selection changes. The field owns VCL OnChange or FMX OnChangeTracking.
Selection-only changes are sampled every 40 ms while focused. Call
RefreshSelection after programmatic selection changes for an immediate update.
FMX requests NumberPad, Alphabet or Default. The active keyboard controls
the visible layout. VCL exposes the same hint through IbanState.Keyboard.

Choose GB, click between E and S in WEST, then press Backspace. The cursor
should remain after W. Copy is disabled until typing E restores the valid
value. Try DE, Fehler and Leeren, then type D to see DE, DJ, DK and DO.

## Rebuild and verify

Run `npm ci` and `npm run generate` from the monorepo. Edit the modular sources.
The generator reads the registry and writes language tables and standalone
files. In js/ the TypeScript files are authoritative wherever both .ts and .js
exist. The source of country metadata is documented in IBAN-NOTICE.md.

Run `npm run test:dist` on macOS with Node 24+, Xcode, Rust, Free Pascal,
JDK 17 and Android SDK 36. Set ANDROID_HOME and put cargo, rustc and fpc
on PATH. The optional FPCFLAGS environment variable accepts compiler paths
for a relocated Free Pascal installation. The script regenerates the files
and uses the shared vectors in tests/distribution/vectors.mjs.

Each standalone engine is checked for status, expected length, uppercase
value, grouping, allowed characters and keyboard at the caret. The suite
includes valid and bad-checksum cases for every registered country, malformed
input, nonbreaking spaces and mixed text/number transitions. Additional
editor cases cover a deletion in WEST and its repair.

The harness compiles the header separately in C, C++ and Objective-C.
It runs Rust with rustc and Pascal with Free Pascal in Delphi mode.
It runs the Swift models on macOS and type-checks the iOS views with the
iPhoneOS SDK. The Kotlin copies run in isolated Gradle modules on the JVM.
Web tests mount components in jsdom with react-native-web for TextInput.
These checks do not measure physical keyboard switching or input speed.

For Delphi, the portable suite replaces only the framework imports with a
minimal TEdit and TTimer test double. It checks the original embedded engine,
selection and event code, including FMX keyboard requests. The generator
also verifies that each demo embeds the exact tested implementation.
This does not test the real framework events, painting or a device IME.

For the real controls, run `test.cmd` from a RAD Studio Command Prompt
in the Delphi archive root (or build/distribution/rad after running the
suite). It uses dcc32 to build both standalone demos and run TestVCL and
TestFMX on Windows. The tests host the actual fields on forms and require
a desktop session. The .inc files there are strictly test fixtures.
