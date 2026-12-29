import {snippets} from './snippets.js'

const webFields = {
  'Vanilla JS': '<input id="iban" name="iban" aria-label="IBAN">',
  TypeScript: '<input id="iban" name="iban" aria-label="IBAN">',
  React: '<IbanInput name="iban" />',
  Vue: '<IbanInput />',
  Angular: '<smart-iban-input name="iban" />',
  'Web Component': '<smart-iban name="iban"></smart-iban>'
}
const webStyle = `input[data-iban-status] {
  box-sizing: border-box;
  width: 100%;
  padding: 12px;
  border: 2px solid #64748b;
  border-radius: 12px;
  font: 600 18px monospace;
  color: #17242d;
  background: white;
}
input[data-iban-status="valid"] {
  border-color: #087451;
  background: #e5faf0;
}
input[data-iban-status="checksum"] {
  border-color: #b42336;
  background: #fff0f1;
}
input[data-iban-status]:focus-visible {
  outline: 3px solid #2563eb;
  outline-offset: 2px;
}`
const digitStyle = `[data-iban-row]:not([hidden]) {
  display: grid;
  grid-template-columns: repeat(10, minmax(0, 1fr));
  gap: 2px;
  margin-top: 8px;
}
[data-iban-row] button {
  min-width: 0;
  min-height: 44px;
  padding: 0;
  border: 0;
  border-radius: 6px;
  background: #e5faf0;
  color: #07543b;
  font-size: 18px;
}`
function web(name,topic) {
  if(topic==='setup') return [
    'SmartIBAN setzt autocomplete und autocorrect auf off, deaktiviert die Rechtschreibprüfung und fordert Großbuchstaben an. Auch inputmode und die Formularprüfung übernimmt das Feld.',
    snippets[name][1]]
  if(topic==='style') return [
    'Füge dieses CSS in dein globales Stylesheet ein. Über data-iban-status kannst du unvollständige, gültige und fehlerhafte Eingaben getrennt gestalten. Der rote Rahmen erscheint hier erst bei falscher Prüfsumme.',
    webStyle, 'CSS']
  const html = name==='TypeScript'||name==='Vanilla JS'
  const markup = name==='Vue' ? 'Vue-Template' : name==='React' ? 'JSX' : name==='Angular' ? 'Angular-Template' : 'HTML'
  return [
    'Die Engine wählt je nach Cursorposition Text oder Ziffern. Ob die Tastatur sofort wechselt, entscheidet der Browser. Umschließe das Feld vor dem Einbinden wie unten gezeigt. So erscheint bei gemischter Eingabe eine Ziffernreihe. '+(html?'Behalte den bind-Aufruf aus „Einbindung“. ':'Behalte die Imports aus „Einbindung“. ')+'Entferne data-iban-digits, um die Reihe wegzulassen.',
    `<div data-iban-digits="">
  ${webFields[name]}
</div>`,markup,digitStyle]
}
const appleKeys='Die Engine wählt am Cursor die Buchstabentastatur oder den Ziffernblock. Mit showsSuggestions erscheinen zusätzlich die Länderauswahl und bei gemischter Eingabe die Ziffernreihe. Setze den Wert auf false, um die Leiste auszublenden.'
const androidKeys='Der Editor fordert den Tastaturtyp für die aktuelle Cursorposition an. Die aktive Tastatur entscheidet über den Wechsel.'
const androidStyle='Verwende die Farben des aktuellen Themes. Ändere Schrift, Innenabstand und Rundung am Eingabefeld.'
const engineStyle='Die Engine zeichnet keine Oberfläche. Zeige die gruppierte Ausgabe in deinem Feld und verwende den Status für Farbe und Fehlermeldung.'
const engineKeys='Übergib die Cursorposition nach jeder Änderung. Der Rückgabewert beschreibt die erlaubte Zeichenklasse. Deine Oberfläche wählt die passende Tastatur.'
const desktopKeys='Bei einer Hardwaretastatur kannst du die erwartete Zeichenklasse als Hinweis anzeigen. Die Prüfung bleibt aktiv.'
const cGuide=[
  [engineStyle,'// Nach iban_analyze_at(...)\nconst char *display = state.formatted;\nint valid = state.status == IBAN_VALID;'],
  [engineKeys,'iban_analyze_at(text, sizeof text - 1, 6, &state);\nint digits = state.keyboard == IBAN_NUMERIC;']
]
const composeKeys=`Column(Modifier.imePadding()) {
    IbanField(state.value, { state = it })
    Spacer(Modifier.weight(1f))
    if (WindowInsets.ime.getBottom(LocalDensity.current) > 0) {
        IbanSuggestionBar(state, { state = it })
    }
}`
const native = {
  UIKit:[
    ['Setze die Schrift vor dem ersten Aufruf von setIBAN. Verwende dynamische Systemfarben für Hell und Dunkel.',`field.font = .monospacedSystemFont(ofSize: 18, weight: .medium)
field.textColor = .label
field.borderStyle = .roundedRect
field.onStateChange = { [weak field] editor in
    submitButton.isEnabled = editor.status == .valid
    switch editor.status {
    case .valid: field?.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.2)
    case .invalid: field?.backgroundColor = UIColor.systemRed.withAlphaComponent(0.2)
    case .incomplete: field?.backgroundColor = .secondarySystemBackground
    }
}`],
    [appleKeys,'field.showsSuggestions = true\nlet hint = field.editor.keyboard']
  ],
  SwiftUI:[
    ['Ersetze den Feldaufruf im View. Passe Schrift und Hintergrund über den Initializer an. Die Höhe bestimmt der SwiftUI-Rahmen.',`IBANField(editor: $editor,
          backgroundColor: .secondarySystemBackground,
          showsSuggestions: true,
          font: .monospacedSystemFont(ofSize: 18, weight: .medium))
    .frame(height: 56)`],
    [appleKeys,'IBANField(editor: $editor, showsSuggestions: true)']
  ],
  macOS:[
    ['Rahmen und Hintergrund kannst du mit SwiftUI gestalten. Die Schrift setzt das eingebettete NSTextField in makeNSView.',`IbanEditor(field: $field)
    .padding(12)
    .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
    .overlay(RoundedRectangle(cornerRadius: 10).stroke(.secondary))`],
    [desktopKeys,`switch field.keyboard {
case .numeric: Text("Ziffern")
case .alphabetic: Text("Buchstaben")
case .alphanumeric: Text("Buchstaben und Ziffern")
case nil: EmptyView()
}`]
  ],
  'Android View':[
    [androidStyle,`field.typeface = android.graphics.Typeface.MONOSPACE
field.textSize = 18f
field.minHeight = (56 * context.resources.displayMetrics.density).toInt()`],
    [androidKeys+' Füge die optionale Leiste unten in dein Layout oberhalb der Tastatur ein. Steuere ihre Sichtbarkeit über Fokus und IME-Insets.',`val bar = app.smartiban.IbanSuggestionBar(field)
field.onStateChange = { state ->
    bar.render(state)
    submitButton.isEnabled = state.valid
}`]
  ],
  'Jetpack Compose':[
    [androidStyle,`IbanField(
    value = state.value,
    onChange = { state = it },
    textStyle = MaterialTheme.typography.titleMedium.copy(
        fontFamily = FontFamily.Monospace
    ),
    colors = OutlinedTextFieldDefaults.colors(
        focusedBorderColor = MaterialTheme.colorScheme.primary
    )
)`],
    [androidKeys+' Ergänze die Leiste in einer bildschirmfüllenden Column. Verwende die Compose-Imports für Layout und LocalDensity.',composeKeys]
  ],
  'Compose + View':[
    ['Der eingebettete Android View übernimmt die Textfarben aus MaterialTheme. Verwende den Modifier für Fläche und Abstände.',`NativeIbanField(
    state.value, { state = it },
    Modifier.fillMaxWidth()
        .background(MaterialTheme.colorScheme.surfaceVariant, MaterialTheme.shapes.medium)
        .padding(horizontal = 12.dp)
)`],
    [androidKeys+' Verwende den Status des eingebetteten Felds für eigene Hinweise in Compose.',`NativeIbanField(state.value, { state = it })
Text(when (state.keyboard) {
    Keyboard.Alpha -> "Buchstaben"
    Keyboard.Numeric -> "Ziffern"
    Keyboard.Alphanumeric -> "Buchstaben und Ziffern"
    null -> ""
})`]
  ],
  'React Native':[
    ['Gib die Darstellung direkt als TextInput-Style an.',`<IbanInput style={{
  fontSize: 18, padding: 12, borderRadius: 10,
  borderColor: '#64748b', borderWidth: 1
}} />`],
    ['Die Komponente setzt inputMode, Großschreibung, Autovervollständigung und Korrektur selbst. Über onState kannst du einen zusätzlichen Hinweis anzeigen.',`// Im Funktionskörper, mit useState aus React und Text aus react-native
const [hint, setHint] = useState('Buchstaben')
return <>
  <IbanInput onState={({keyboard}) => setHint(
    keyboard === 'numeric' ? 'Ziffern' :
    keyboard === 'alpha' ? 'Buchstaben' :
    keyboard === 'alphanumeric' ? 'Buchstaben und Ziffern' : ''
  )} />
  <Text>{hint}</Text>
</>`]
  ],
  Swift:[
    [engineStyle,'let iban = IBANContext.guidance(for: "GB82 WEST")?.context\nlet display = iban?.grouped\nlet valid = iban?.status == .valid'],
    [engineKeys,'let hint = IBANContext.guidance(for: "GB82 WEST", caret: 6)\nlet digits = hint?.expectedInputKind == .numeric']
  ],
  Kotlin:[
    [engineStyle,'val display = state.formatted\nval valid = state.valid'],
    [engineKeys,'val hint = analyze("GB82 WEST", 6).keyboard\nval digits = hint == app.smartiban.Keyboard.Numeric']
  ],
  C:cGuide,'Objective-C':cGuide,
  'C++':[
    [engineStyle,'std::string_view display = state.formatted;\nbool valid = state.status == IBAN_VALID;'],
    [engineKeys,'auto hint = smartiban::analyze("GB82WEST", 6).keyboard;\nbool digits = hint == IBAN_NUMERIC;']
  ],
  Rust:[
    [engineStyle,'let display = &state.formatted;\nlet valid = state.status == smartiban::Status::Valid;'],
    [engineKeys,'let hint = smartiban::analyze_at("GB82WEST", 6).keyboard;\nlet digits = hint == smartiban::Keyboard::Numeric;']
  ],
  Delphi:[
    [engineStyle,'var Display := string(PAnsiChar(@State.Formatted[0]));\nvar Valid := State.Status = IbanValid;'],
    [engineKeys,"var Hint := AnalyzeAt('GB82WEST', 6);\nvar Digits := Hint.Keyboard = IbanNumeric;"]
  ],
  'Delphi VCL':[
    ['Passe die Schrift über die VCL-Eigenschaft Font an.',"Field.Font.Name := 'Consolas';\nField.Font.Size := 14;"],
    [desktopKeys,'var Digits := Field.IbanState.Keyboard = IbanNumeric;']
  ],
  'Delphi FMX':[
    ['Entferne die Schriftgröße aus den Stilvorgaben, bevor du die eigene Größe setzt.', 'Field.StyledSettings := Field.StyledSettings - [TStyledSetting.Size];\nField.TextSettings.Font.Size := 18;'],
    ['FireMonkey setzt KeyboardType für Zahlen, Buchstaben und gemischte Eingaben. Das mobile Layout bestimmt das Betriebssystem.', 'var Digits := Field.IbanState.Keyboard = IbanNumeric;']
  ]
}
export function guide(name,topic){
  if(Object.hasOwn(webFields,name)) return web(name,topic)
  if(topic==='setup') return ['Kopiere die Einzeldatei in dein Projekt. Die Engine und die Länderformate sind enthalten.',snippets[name][1]]
  return native[name][topic==='style'?0:1]
}
