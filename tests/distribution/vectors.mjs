import registry from '../../swift/iban-registry.json' with {type:'json'}

// Fixed examples cover transitions independently of the generated masks.
const digits = '0123456789', letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
const cases = []
function add(text, status, keyboard = null, allowed = '', expectedLength = 0, caret = text.length) {
  const value = status === 'format' ? '' : text.toUpperCase().replace(/[ \u00a0]/g, '')
  cases.push({text, caret, bytes:Buffer.byteLength(text.slice(0,caret)), status, keyboard,
    expectedLength, value, formatted:value.match(/.{1,4}/g)?.join(' ') ?? '', allowed})
}
add('', 'incomplete', 'alpha', 'ABCDEFGHIJKLMNOPQRSTUVXY')
add(' d ', 'incomplete', 'alpha', 'EJKO')
add('de','incomplete','numeric',digits,22)
add('gb82','incomplete','alpha',letters,22)
add('gb82 west','incomplete','numeric',digits,22)
add('FR142004101005','incomplete','alphanumeric',digits+letters,27)
for(const text of ['Z','D1','US','DE８','DE89-','GB821','DE89A','DE\0','XK','DE893704004405320130000']) add(text,'format')
for(const i of [4,5,7,8,9,10,12]) {
  const alpha = i < 9
  add('gb82 west 1234 5698 7654 32','valid',alpha?'alpha':'numeric',alpha?letters:digits,22,i)
}
add('DE89370400440532013001','checksum',null,'',22)
add('DE89370400440532013001','checksum','numeric',digits,22,6)
for(const {example,ibanLength} of registry.countries) {
  add(example.toLowerCase(),'valid',null,'',ibanLength)
  add(example.slice(0,2)+'00'+example.slice(4),'checksum',null,'',ibanLength)
}
export default cases

// Compact offsets, matching the native editors. The web harness converts
// these offsets to positions in the visible grouped string.
export const edits = [
  ['',0,0,'gb82 west 1234 5698 7654 32','GB82WEST12345698765432',22,true],
  ['GB82WEST12345698765432',5,6,'','GB82WST12345698765432',5,false],
  ['GB82WST12345698765432',5,5,'e','GB82WEST12345698765432',6,true],
  ['GB82WEST12345698765432',5,6,'1','GB82WEST12345698765432',5,true],
]
