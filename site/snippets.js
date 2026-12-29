const c = ['smartiban.h',`#include "smartiban.h"
const char text[] = "GB82WEST12345698765432";
iban_state state;
iban_analyze_at(text, sizeof text - 1, 6, &state);`]
const compose = name => `import androidx.compose.runtime.*
import app.smartiban.*

var state by remember { mutableStateOf(analyze("")) }
${name}(value = state.value, onChange = { state = it })`
const delphi = name => [name+'.pas',`// uses ${name}
var Field := TSmartIBANEdit.Create(Self);
Field.Parent := Self;`]
export const snippets = {
  'Vanilla JS':['smartiban.js',`<input id="iban" name="iban"
  aria-label="IBAN" autocomplete="off">
<script type="module">
  import { bind } from './smartiban.js'
  const field = document.querySelector('#iban')
  bind(field)
</script>`],
  React:['SmartIBANField.tsx',`import { IbanInput } from './SmartIBANField'

export function Payment() {
  return <IbanInput name="iban" />
}`],
  Vue:['SmartIBANField.vue',`<script setup>
import IbanInput from './SmartIBANField.vue'
</script>
<template><IbanInput /></template>`],
  Angular:['smart-iban.component.ts',`import { Component } from '@angular/core'
import { IbanInput } from './smart-iban.component'

@Component({
  selector: 'app-payment', standalone: true,
  imports: [IbanInput],
  template: '<smart-iban-input name="iban" />'
})
export class Payment {}`],
  'Web Component':['smart-iban.js',`<script type="module" src="./smart-iban.js"></script>
<smart-iban name="iban"></smart-iban>`],
  TypeScript:['smartiban.ts',`import { bind } from './smartiban'
const field = document.querySelector<HTMLInputElement>('#iban')
if (field) bind(field)`],
  'React Native':['SmartIBANNativeField.tsx',`import { IbanInput } from './SmartIBANNativeField'

export function Payment() {
  return <IbanInput accessibilityLabel="IBAN" />
}`],
  Swift:['SmartIBAN.swift','let hint = IBANContext.guidance(for: "GB82 WEST", caret: 6)'],
  UIKit:['SmartIBANTextField.swift',`let field = IBANTextField(frame: .zero)
field.showsSuggestions = true
field.onStateChange = { editor in
    submitButton.isEnabled = editor.status == .valid
}`],
  SwiftUI:['SmartIBANField.swift',`import SwiftUI

struct Payment: View {
    @State private var editor = IBANEditor()
    var body: some View {
        IBANField(editor: $editor, showsSuggestions: true)
    }
}`],
  macOS:['SmartIBANMacField.swift',`@State private var field = IBANFieldState()
var body: some View { IbanEditor(field: $field) }`],
  Kotlin:['SmartIBAN.kt','import app.smartiban.analyze\n\nval state = analyze("GB82 WEST", 6)'],
  'Android View':['SmartIBANEditText.kt',`val field = app.smartiban.IbanEditText(context)
field.onStateChange = { submitButton.isEnabled = it.valid }`],
  'Jetpack Compose':['SmartIBANField.kt',compose('IbanField')],
  'Compose + View':['NativeIbanField.kt',compose('NativeIbanField')],
  C:c,'Objective-C':c,
  'C++':['smartiban.h','#include "smartiban.h"\nauto state = smartiban::analyze("GB82WEST12345698765432", 6);'],
  Rust:['smartiban.rs','mod smartiban;\nfn main() {\n    let state = smartiban::analyze_at("GB82WEST", 6);\n}'],
  Delphi:['SmartIBAN.pas',"// uses SmartIBAN\nvar State := AnalyzeAt('GB82WEST', 6);"],
  'Delphi VCL':delphi('SmartIBANVCL'),
  'Delphi FMX':delphi('SmartIBANFMX')
}

