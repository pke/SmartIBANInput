import test from 'node:test'
import assert from 'node:assert/strict'
import {JSDOM} from 'jsdom'
import {registerHooks} from 'node:module'

const {window} = new JSDOM('<!doctype html><body></body>',{pretendToBeVisual:true})
for (const key of ['window','document','HTMLElement','SVGElement','Element','Node','customElements','Event','CustomEvent','ShadowRoot','MutationObserver']) globalThis[key]=window[key]
globalThis.requestAnimationFrame = window.requestAnimationFrame.bind(window)
const {bind} = await import('../js/dom.js')
const valid='DE89370400440532013000'
function enter(input,value) {
  Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype,'value').set.call(input,value)
  input.dispatchEvent(new Event('input',{bubbles:true}))
}
function form() {
  const f=document.createElement('form')
  document.body.append(f)
  return f
}
const defaults = {autocomplete:'off', autocorrect:'off', autocapitalize:'characters', spellcheck:'false'}
function checkDefaults(input) {
  for (const [attr,value] of Object.entries(defaults)) assert.equal(input.getAttribute(attr),value,attr)
}
test('binding overrides HTML defaults and restores the exact original attributes',()=>{
  for(const attrs of ['', 'autocomplete="on" autocorrect="on" autocapitalize="words" spellcheck="true" inputmode="email" data-iban-status="external"']){
    const f=form()
    f.innerHTML='<input name="iban" '+attrs+'>'
    const input=f.firstChild
    const original=()=>Object.fromEntries(Array.from(input.attributes,a=>[a.name,a.value]))
    const saved=original()
    const stop=bind(input)
    checkDefaults(input)
    enter(input,'FR142004101005')
    assert.equal(input.dataset.ibanKeyboard,'alphanumeric')
    assert.equal(input.dataset.ibanStatus,'incomplete')
    stop()
    assert.deepEqual(original(),saved)
  }
})
test('optional digit row follows the caret, respects readonly and cleans up',()=>{
  const f=form()
  f.innerHTML='<div data-iban-digits><input name="iban"></div>'
  const input=f.querySelector('input')
  const stop=bind(input)
  const row=f.querySelector('[data-iban-row]')
  assert.ok(row.hidden)
  enter(input,'FR142004101005')
  assert.equal(row.hidden,false)
  assert.equal(row.textContent,'1234567890')
  input.readOnly=true
  row.lastChild.click()
  assert.equal(input.value,'FR14 2004 1010 05')
  input.readOnly=false
  row.lastChild.click()
  assert.equal(input.value,'FR14 2004 1010 050')
  input.setSelectionRange(2,2)
  input.dispatchEvent(new Event('selectionchange'))
  assert.ok(row.hidden)
  stop()
  assert.equal(f.querySelector('[data-iban-row]'),null)
})
function exercise(f) {
  const input=f.querySelector('input')
  checkDefaults(input)
  assert.equal(f.checkValidity(),false)
  enter(input,'d')
  assert.equal(input.value,'D')
  assert.match(f.textContent,/E.*J.*K.*O/)
  enter(input,'DZ')
  assert.equal(input.value,'D')
  enter(input,'gb82')
  assert.equal(input.inputMode,'text')
  enter(input,'gb82west')
  assert.equal(input.value,"GB82 WEST")
  assert.equal(input.inputMode,'numeric')
  enter(input,valid.slice(0,-1)+'1')
  assert.equal(f.checkValidity(),false)
  assert.equal(input.dataset.ibanStatus,'checksum')
  assert.equal(input.getAttribute('aria-invalid'),'true')
  enter(input,'de89 3704 0044 0532 0130 00')
  assert.equal(f.checkValidity(),true)
  assert.equal(new window.FormData(f).get('iban'),valid)
}
test('plain HTML validation, reset and cleanup',async()=>{
  const f=form()
  f.innerHTML='<input name="iban">'
  const input=f.firstChild
  const stop=bind(input)
  exercise(f)
  f.reset()
  await Promise.resolve()
  assert.equal(f.checkValidity(),false)
  stop()
  assert.equal(f.checkValidity(),true)
})
test('custom element participates in native form',async()=>{
  await import('../js/element.js')
  const f=form()
  f.innerHTML='<smart-iban name="iban"></smart-iban>'
  exercise(f)
})
test('React field',async()=>{
  const {createRoot}=await import('react-dom/client')
  const {flushSync}=await import('react-dom')
  const {createElement}=await import('react')
  const {IbanInput}=await import('../js/react.js')
  const f=form(), root=createRoot(f)
  flushSync(()=>root.render(createElement(IbanInput,{name:'iban'})))
  exercise(f)
  root.unmount()
})
test('Vue field',async()=>{
  const {createApp}=await import('vue')
  const {IbanInput}=await import('../js/vue.js')
  const f=form(), app=createApp(IbanInput,{name:'iban'})
  app.mount(f)
  exercise(f)
  app.unmount()
})
test('Angular standalone component',async()=>{
  await import('@angular/compiler')
  const {createComponent,provideZonelessChangeDetection}=await import('@angular/core')
  const {createApplication}=await import('@angular/platform-browser')
  const {IbanInput}=await import('../js/angular.js')
  const app=await createApplication({providers:[provideZonelessChangeDetection()]})
  const f=form()
  const ref=createComponent(IbanInput,{environmentInjector:app.injector})
  f.append(ref.location.nativeElement)
  ref.changeDetectorRef.detectChanges()
  exercise(f)
  ref.destroy()
  app.destroy()
})
test('React Native TextInput through react-native-web',async()=>{
  registerHooks({resolve(name,ctx,next){return next(name==='react-native'?'react-native-web':name,ctx)}})
  const {createRoot}=await import('react-dom/client')
  const {flushSync}=await import('react-dom')
  const {createElement}=await import('react')
  const {IbanInput}=await import('../js/react-native.js')
  const f=form(), root=createRoot(f)
  const states=[]
  flushSync(()=>root.render(createElement(IbanInput,{onState:s=>states.push(s)})))
  const input=f.querySelector('input')
  flushSync(()=>enter(input,'d'))
  assert.match(f.textContent,/E.*J.*K.*O/)
  flushSync(()=>enter(input,"gb82 west"))
  assert.equal(input.value,"GB82 WEST")
  flushSync(()=>enter(input,'de'))
  assert.equal(input.inputMode,'numeric')
  flushSync(()=>enter(input,'deA'))
  assert.equal(states.at(-1).value,'DE')
  flushSync(()=>enter(input,valid))
  assert.equal(states.at(-1).valid,true)
  flushSync(()=>enter(input,'GB82WEST12345698765432'))
  input.focus()
  for (const [pos,mode] of [[11,'numeric'],[6,'text'],[2,'numeric']]) {
    flushSync(()=>{
      input.setSelectionRange(pos,pos)
      document.dispatchEvent(new Event('selectionchange'))
    })
    assert.equal(input.inputMode,mode)
    assert.equal(input.selectionStart,pos)
    assert.ok(states.at(-1).valid)
  }
  root.unmount()
})

test('malformed replacement paste cannot submit a stale valid IBAN',()=>{
  const f=form()
  f.innerHTML='<input name="iban">'
  const input=f.firstChild
  bind(input)
  enter(input,valid)
  input.value='gb82!west'
  input.dispatchEvent(new window.InputEvent('input',{inputType:'insertFromPaste',bubbles:true}))
  assert.equal(f.checkValidity(),false)
})

test('grouping keeps caret, selection and deletion direction at separators',()=>{
  const f=form()
  f.innerHTML='<input name="iban">'
  const input=f.firstChild
  bind(input)
  function edit(start,end,text,type='insertText') {
    input.setSelectionRange(start,end)
    input.dispatchEvent(new window.InputEvent('beforeinput',{inputType:type}))
    if(start===end && type==='deleteContentBackward') start--
    if(start===end && type==='deleteContentForward') end++
    input.setRangeText(text,start,end,'end')
    input.dispatchEvent(new window.InputEvent('input',{inputType:type}))
  }
  function check(text,start,end=start) {
    assert.equal(input.value,text)
    assert.deepEqual([input.selectionStart,input.selectionEnd],[start,end])
  }
  enter(input,'de89')
  edit(4,4,'3')
  check('DE89 3',6)
  edit(6,6,'704 0044','insertFromPaste')
  check('DE89 3704 0044',14)
  edit(5,5,'','deleteContentBackward')
  check('DE83 7040 044',3)
  edit(3,3,'9')
  check('DE89 3704 0044',4)
  edit(4,4,'','deleteContentForward')
  check('DE89 7040 044',4)
  edit(5,5,'3')
  check('DE89 3704 0044',6)
  edit(6,11,'21 09','insertFromPaste')
  check('DE89 3210 9044',11)
  edit(6,8,'x')
  check('DE89 3210 9044',6,8)
})

test('native selection replacement uses the inserted length even if the draft shrinks by one',async()=>{
  const {nativeEdit}=await import('../js/editor.js')
  const {analyze}=await import('../js/core.js')
  const prior=analyze('DE8937040044')
  const replacement=nativeEdit(prior,'DE89 390 0044',{start:6,end:9})
  assert.equal(replacement.state.formatted,'DE89 3900 044')
  assert.deepEqual(replacement.selection,{start:8,end:8})
  const back=nativeEdit(prior,'DE893704 0044',{start:5,end:5})
  assert.equal(back.state.formatted,'DE83 7040 044')
  assert.equal(back.selection.start,3)
  const forward=nativeEdit(prior,'DE893704 0044',{start:4,end:4})
  assert.equal(forward.state.formatted,'DE89 7040 044')
  assert.equal(forward.selection.start,4)
})

test('moving a selection alone switches keyboards without moving the caret',()=>{
  const f=form()
  f.innerHTML='<input name="iban">'
  const input=f.firstChild, seen=[]
  const stop=bind(input,s=>seen.push(s))
  enter(input,'gb82west12345698765432')
  for(const [start,end,mode] of [[11,11,'numeric'],[6,6,'text'],[2,4,'numeric'],[5,9,'text']]){
    input.setSelectionRange(start,end)
    input.dispatchEvent(new Event('selectionchange'))
    assert.equal(input.inputMode,mode)
    assert.equal(input.dataset.ibanKeyboard,mode==='text'?'alpha':'numeric')
    assert.equal(input.dataset.ibanStatus,'valid')
    assert.equal(seen.at(-1).keyboard,mode==='text'?'alpha':'numeric')
    assert.ok(seen.at(-1).valid && f.checkValidity())
    assert.deepEqual([input.selectionStart,input.selectionEnd],[start,end])
  }
  stop()
})

test('WEST correction preserves selection and blocks submission until repaired',()=>{
  const f=form()
  f.innerHTML='<input name="iban">'
  const input=f.firstChild
  const stop=bind(input)
  enter(input,'gb82west12345698765432')
  input.setRangeText('',6,7,'end')
  input.dispatchEvent(new window.InputEvent('input',{inputType:'deleteContentBackward'}))
  assert.equal(input.value,'GB82 WST1 2345 6987 6543 2')
  assert.equal(input.selectionStart,6)
  assert.equal(f.checkValidity(),false)
  input.setSelectionRange(2,2)
  input.dispatchEvent(new Event('selectionchange'))
  assert.equal(input.inputMode,'numeric')
  input.setSelectionRange(6,6)
  input.dispatchEvent(new Event('selectionchange'))
  assert.equal(input.inputMode,'text')
  input.setRangeText('e',6,6,'end')
  input.dispatchEvent(new window.InputEvent('input',{inputType:'insertText'}))
  assert.equal(input.value,'GB82 WEST 1234 5698 7654 32')
  assert.equal(input.selectionStart,7)
  assert.equal(f.checkValidity(),true)
  stop()
})
