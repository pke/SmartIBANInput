import test from 'node:test'
import assert from 'node:assert/strict'
import {analyze} from '../js/core.js'
import registry from '../swift/iban-registry.json' with {type:'json'}

test('country completions and national keyboard transitions',()=>{
  assert.equal(analyze('').allowed,'ABCDEFGHIJKLMNOPQRSTUVXY')
  assert.equal(analyze(' d ').allowed,'EJKO')
  assert.deepEqual(analyze('d').countries,['DE','DJ','DK','DO'])
  assert.equal(analyze('de').keyboard,'numeric')
  assert.equal(analyze('gb82').keyboard,'alpha')
  assert.equal(analyze('GB82WEST').keyboard,'numeric')
  assert.equal(analyze('FR142004101005').keyboard,'alphanumeric')
})
test('malformed text is rejected atomically',()=>{
  for(const s of ['Z','US','D1','DЕ','DE８','DE89-','GB821','DE89\n','XK','DE\0','DE89A']){
    assert.equal(analyze(s).status,'format',s)
  }
})
test('wrong checksum stays editable but never valid',()=>{
  const state=analyze('de89 370400440532013001')
  assert.equal(state.status,'checksum')
  assert.equal(state.valid,false)
  assert.equal(state.formatted,'DE89 3704 0044 0532 0130 01')
  assert.equal(state.allowed,'')
})
test('every registry example through each keystroke',()=>{
  for(const {example,ibanLength} of registry.countries){
    for(let i=0;i<ibanLength;i++){
      const s=analyze(example.slice(0,i))
      assert.equal(s.status,'incomplete')
      assert.ok(s.allowed.includes(example[i]),example)
      if(i>=2) assert.equal(s.expectedLength,ibanLength)
    }
    const s=analyze(example.toLowerCase())
    assert.equal(s.value,example)
    assert.ok(s.valid,example)
    assert.equal(s.keyboard,null)
    assert.equal(analyze(example+'0').status,'format')
  }
})

test('caret selects keyboard independently of whole-value validation',()=>{
  const text='GB82 WEST 1234 5698 7654 32'
  for(const [offset,kind] of [[1,'alpha'],[2,'numeric'],[4,'alpha'],[5,'alpha'],[7,'alpha'],[9,'numeric'],[10,'numeric'],[text.length,null]]){
    const s=analyze(text,offset)
    assert.equal(s.keyboard,kind)
    assert.ok(s.valid)
    assert.equal(s.value,'GB82WEST12345698765432')
  }
  assert.equal(analyze('FR1420041010050500013M02606',15).keyboard,'alphanumeric')
})
