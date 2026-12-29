import {readFileSync,writeFileSync,mkdirSync} from 'node:fs'
import {registerHooks} from 'node:module'
import {parse,compileScript} from 'vue/compiler-sfc'
import {JSDOM} from 'jsdom'
import ts from 'typescript'
import test from 'node:test'
import {edits} from './vectors.mjs'
import assert from 'node:assert/strict'
import {check} from './contracts.mjs'

const read = file=>readFileSync(file,'utf8')
const out='build/distribution/web/'
mkdirSync(out,{recursive:true})
const {window}=new JSDOM()
Object.assign(globalThis,{window,document:window.document,ShadowRoot:window.ShadowRoot,HTMLElement:window.HTMLElement,customElements:window.customElements})
registerHooks({resolve(name,ctx,next){return next(name==='react-native'?'react-native-web':name,ctx)}})
await import('@angular/compiler')
for(const [module,file] of Object.entries({
  dom:'smartiban.js', typescript:'smartiban.ts', element:'smart-iban.js',
  react:'SmartIBANField.tsx', 'react-native':'SmartIBANNativeField.tsx',
  vue:'SmartIBANField.vue', angular:'smart-iban.component.ts'
})) {
  let source = read('dist/'+file)
  if (file.endsWith('.vue')) {
    const {descriptor,errors}=parse(source,{filename:file})
    if(errors.length) throw errors[0]
    source=compileScript(descriptor,{id:'smartiban'}).content
  } else if (/\.tsx?$/.test(file)) {
    source=ts.transpileModule(source,{fileName:file,compilerOptions:{
      target:ts.ScriptTarget.ES2022,module:ts.ModuleKind.ESNext,experimentalDecorators:true
    }}).outputText
  }
  writeFileSync(out+module+'.js',source)
  const {analyze,regroup}=await import('../../'+out+module+'.js')
  test(file+' shared vectors',()=>check(analyze))
  test(file+' corrections',()=>{
    const display = i=>i+Math.floor(Math.max(0,i-1)/4)
    for(const [old,start,end,insert,value,caret,valid] of edits) {
      const previous = {...analyze(old), value:old, formatted:old.match(/.{1,4}/g)?.join(' ') ?? ''}
      const before = {start:display(start),end:display(end)}
      const draft = previous.formatted.slice(0,before.start)+insert+previous.formatted.slice(before.end)
      const pos = before.start+insert.length
      const result = regroup(previous,draft,{start:pos,end:pos},before,insert?'insertText':'deleteContentBackward')
      assert.deepEqual([result.state.value,result.selection.start,result.state.valid],[value,display(caret),valid])
    }
  })
}
// Re-run the modular mounting, form and selection suite against the copies.
writeFileSync(out+'ui.test.js',read('tests/ui.test.js').replaceAll('../js/','./')
  .replaceAll('./core.js','./dom.js').replaceAll('./editor.js','./dom.js'))
