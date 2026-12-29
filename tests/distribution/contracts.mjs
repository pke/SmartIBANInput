import test from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import vectors from './vectors.mjs'
const read = file => readFileSync(file,'utf8')
test('Rust requires no C compilation or FFI',()=>{
  assert.doesNotMatch(read('rust/src/lib.rs'),/extern "C"|unsafe/)
  assert.doesNotMatch(read('rust/Cargo.toml'),/\bcc\s*=/)
})
test('Delphi requires no shared library',()=>assert.doesNotMatch(read('delphi/SmartIBAN.pas'),/\bexternal\b/i))
for(const file of ['smartiban.h','smartiban.rs','SmartIBAN.pas','SmartIBAN.swift','SmartIBANField.swift',
  'SmartIBANTextField.swift','SmartIBANMacField.swift','SmartIBAN.kt','SmartIBANField.kt','SmartIBANEditText.kt',
  'NativeIbanField.kt','smartiban.js','smartiban.ts','SmartIBANField.tsx','SmartIBANNativeField.tsx',
  'SmartIBANField.vue','smart-iban.component.ts','smart-iban.js']) {
  test(file+' is self-contained',()=>{
    assert.doesNotMatch(read('dist/'+file),/from ['"]\.|import SmartIBAN|import app\.smartiban|#include "|CoreResources|\{\$I /)
  })
}
export function check(analyze) {
  for(const {text,caret,bytes,...expected} of vectors) {
    const {countries,valid,...actual}=analyze(text,caret)
    assert.deepEqual(actual,expected,JSON.stringify({text,caret}))
    assert.equal(valid,expected.status==='valid')
  }
}

for(const platform of ['VCL','FMX']) {
  for(const suffix of ['.pas','Demo.dpr']) {
    const name='SmartIBAN'+platform+suffix
    test(name+' contains the engine and control',()=>{
      const code=read('dist/'+name)
      assert.match(code,/TSmartIBANEdit = class\(TEdit\)/)
      assert.match(code,/function AnalyzeAt/)
      assert.doesNotMatch(code,/\{\$[IR] |\bexternal\b|\buses SmartIBAN/i)
      if(suffix==='Demo.dpr') assert.match(code,/Application.CreateForm/)
    })
  }
}
