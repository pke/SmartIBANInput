import registry from '../swift/iban-registry.json'
import {bind} from '../js/dom.js'
import {analyze} from '../js/core.js'
import '../js/element.js'
import {snippets} from './snippets.js'

const $=selector=>document.querySelector(selector)
const host=$('#mount'), dialog=$('dialog'), platform=$('#platform')
const regions=new Intl.DisplayNames('de',{type:'region'})
const countries=registry.countries.map(({countryCode:code,example,ibanLength:length})=>({
  code,example,length,name:regions.of(code),
  flag:String.fromCodePoint(...Array.from(code,c=>127397+c.charCodeAt(0)))
})).sort((a,b)=>a.name.localeCompare(b.name,'de'))
const country=code=>countries.find(c=>c.code===code)
const sample='GB82WEST12345698765432'
let state=analyze(sample), input, dispose, active, timer
function message(text){
  $('#toast').textContent=text
  clearTimeout(timer)
  timer=setTimeout(()=>$('#toast').textContent='',2400)
}
async function copy(text){
  try {await navigator.clipboard.writeText(text);message('Kopiert')}
  catch {message('Kopieren blockiert. Bitte Text manuell markieren.')}
}
function setValue(value,focus=true){
  if(focus) input.focus({preventScroll:true})
  input.value=value
  input.setSelectionRange(value.length,value.length)
  input.dispatchEvent(new InputEvent('input',{bubbles:true,inputType:'insertReplacementText'}))
}
function update(next){
  state=next
  const c=country(state.value.slice(0,2))
  $('#editor').dataset.status=state.status
  $('#compact').textContent=state.value||'—'
  $('#country').textContent=c?c.flag+'  '+c.name:'—'
  $('#length').textContent=state.value.length+' / '+(c?.length||34)
  $('#keyboard').textContent=({alpha:'Buchstaben',numeric:'Ziffern',alphanumeric:'Buchstaben + Ziffern'})[state.keyboard]||'–'
  $('#guidance').textContent=state.keyboard ? 'Tastatur · '+$('#keyboard').textContent : ''
  $('#digits').hidden=state.keyboard!=='alphanumeric'
  $('#checksum').textContent=({valid:'Gültig',checksum:'Fehlerhaft',incomplete:'Ausstehend',format:'Format prüfen'})[state.status]
  $('#checksum').dataset.status=state.status
  $('#copy').disabled=!state.valid
  $('#suggest').replaceChildren()
  if(state.value.length===1 && state.countries.length){
    for(const code of state.countries){
      const b=document.createElement('button')
      b.type='button'
      b.textContent=country(code).flag+' '+code
      b.title=country(code).name
      b.onmousedown=e=>e.preventDefault()
      b.onclick=()=>setValue(code)
      $('#suggest').append(b)
    }
  }
}
const adapters={
  'Vanilla JS': async()=>({mount(container,onState){
    const field=document.createElement('input')
    field.name='iban'
    container.append(field)
    return bind(field,onState)
  }}),
  'Web Component':async()=>({mount(container,onState){
    const el=document.createElement('smart-iban')
    el.addEventListener('ibanchange',e=>onState(e.detail))
    container.append(el)
    return ()=>el.remove()
  }}),
  React:()=>import('./react.js'), Vue:()=>import('./vue.js'), Angular:()=>import('./angular.js')
}
async function switchTo(name){
  if(active===name || host.ariaBusy==='true') return
  host.ariaBusy='true'
  try {
    const adapter=await adapters[name]()
    const draft=state.value, start=input?.selectionStart, end=input?.selectionEnd
    if(state.status==='format'){message('Bitte zuerst die Lücke in der IBAN korrigieren.');return}
    const container=document.createElement('div')
    let ready=false
    const destroy=await adapter.mount(container,s=>{if(ready) update(s)})
    dispose?.()
    host.replaceChildren(container)
    input=host.querySelector('input:not([type=hidden])')
    input.id='iban'
    input.placeholder='IBAN eingeben'
    input.autocomplete='off'
    input.setAttribute('aria-label','IBAN')
    input.setAttribute('autocorrect','off')
    ready=true
    setValue(draft,false)
    if(start!=null){
      input.setSelectionRange(start,end)
      input.dispatchEvent(new Event('selectionchange'))
    }
    dispose=destroy
    active=host.dataset.active=name
    for(const tab of document.querySelectorAll('#tabs button')) tab.ariaPressed=String(tab.dataset.name===name)
    $('#framework').value=name
    platform.value=name
    showSnippet()
  }catch(err){console.error(err);message('Komponente konnte nicht geladen werden.')}
  finally {host.ariaBusy='false'}
}
const framework=$('#framework')
for (const name of Object.keys(adapters)) framework.add(new Option(name,name))
framework.onchange=async()=>{
  framework.disabled=true
  await switchTo(framework.value)
  framework.value=active
  framework.disabled=false
}
for (const digit of '1234567890'){
  const button=document.createElement('button')
  button.type='button'
  button.textContent=digit
  button.onpointerdown=e=>e.preventDefault()
  button.onclick=()=>{
    if(state.keyboard!=='alphanumeric') return
    input.focus({preventScroll:true})
    const data={inputType:'insertText',data:digit,bubbles:true}
    input.dispatchEvent(new InputEvent('beforeinput',data))
    input.setRangeText(digit,input.selectionStart,input.selectionEnd,'end')
    input.dispatchEvent(new InputEvent('input',data))
  }
  $('#digits').append(button)
}
// WebKit snaps a first tap to word boundaries. The playground uses an
// unpadded, left-aligned monospace input, including its grouping spaces.
let touch
host.addEventListener('pointerdown',e=>{
  touch=e.pointerType==='touch' && e.isPrimary && e.target===input
    ? {x:e.clientX,y:e.clientY,time:e.timeStamp,scroll:input.scrollLeft} : null
})
host.addEventListener('pointercancel',()=>{touch=null})
host.addEventListener('click',e=>{
  const point=touch
  touch=null
  if(!point || e.detail!==1 || e.timeStamp-point.time>550 || e.target!==input ||
     input.selectionStart!==input.selectionEnd || !input.value ||
     Math.hypot(e.clientX-point.x,e.clientY-point.y)>9) return
  const css=getComputedStyle(input)
  const ctx=document.createElement('canvas').getContext('2d')
  ctx.font=css.fontWeight+' '+css.fontSize+' '+css.fontFamily
  const advance=ctx.measureText('0').width+(parseFloat(css.letterSpacing)||0)
  const x=point.x-input.getBoundingClientRect().left+point.scroll
  const pos=Math.max(0,Math.min(input.value.length,Math.round(x/advance)))
  input.setSelectionRange(pos,pos)
  input.dispatchEvent(new Event('selectionchange'))
})
// On phones keep the caret and suggestions above the virtual keyboard.
function reveal(){
  if(!input || input!==document.activeElement || !window.visualViewport) return
  const viewport=window.visualViewport
  const top=input.getBoundingClientRect().top-viewport.offsetTop
  const room=Math.min(185,viewport.height-16)
  if(top<6 || top+room>viewport.height)
    window.scrollBy(0,top-18)
}
window.visualViewport?.addEventListener('resize',reveal)
host.addEventListener('focusin',()=>{if(matchMedia('(pointer:coarse)').matches) requestAnimationFrame(reveal)})
for(const tab of document.querySelectorAll('#tabs button')) tab.onclick=()=>switchTo(tab.dataset.name)
$('#editor').onsubmit=e=>{e.preventDefault();if(state.valid) copy(state.value)}
$('#clear').onclick=()=>setValue('')
$('#bad').onclick=()=>setValue(sample.slice(0,-1)+'3',false)
$('#gb').onclick=()=>setValue(sample,false)
for(const code of ['DE','FR']) $('#'+code.toLowerCase()).onclick=()=>setValue(country(code).example,false)
function showList(){
  const query=$('#search').value.toLowerCase().trim()
  const items=countries.filter(c=>(c.name+' '+c.code).toLowerCase().includes(query))
  $('#list').replaceChildren(...items.map(c=>{
    const b=document.createElement('button')
    b.dataset.code=c.code
    b.innerHTML='<span>'+c.flag+' '+c.name+'</span><small>'+c.code+' · '+c.length+'</small>'
    b.onclick=()=>{dialog.close();setValue(c.example,false);$('#editor').scrollIntoView({block:'nearest'})}
    return b
  }))
  if(!items.length) $('#list').textContent='Kein Land gefunden.'
}
$('#browse').onclick=$('#countries').onclick=()=>{
  $('#search').value=''
  showList()
  dialog.showModal()
}
$('#all').textContent=countries.length+' Länderformate'
$('#search').oninput=showList
$('#close').onclick=()=>dialog.close()
dialog.onclick=e=>{
  const r=dialog.getBoundingClientRect()
  if(e.target===dialog && (e.clientX<r.left || e.clientX>r.right || e.clientY<r.top || e.clientY>r.bottom)) dialog.close()
}
for(const button of document.querySelectorAll('[data-mode]')){
  button.onclick=()=>{
    const mode=button.dataset.mode
    document.documentElement.dataset.theme=mode
    $('#theme').replaceChildren(button.querySelector('svg').cloneNode(true))
    $('#themes').hidePopover()
  }
}
$('#theme').onclick=()=>{
  const rect=$('#theme').getBoundingClientRect()
  $('#themes').style.cssText='left:'+Math.max(8,rect.right-152)+'px;top:'+(rect.bottom+8)+'px'
}
for(const name of Object.keys(snippets)) platform.add(new Option(name,name))
function showSnippet(){
  const [file,source]=snippets[platform.value]
  $('#filename').textContent=file
  $('#file').href='./dist/'+file
  $('#file span').textContent=file+' herunterladen'
  const code=$('code')
  code.replaceChildren()
  for(const part of source.split(/('[^'\n]*'|"[^"\n]*"|\b(?:import|from|let|var|const|function|export|return|val|struct|class|private|mod|fn|auto|type|name|bind|input|script)\b)/g)){
    const span=document.createElement('span')
    span.textContent=part
    code.append(span)
  }
}
platform.onchange=showSnippet
$('#snippet').onclick=()=>copy($('code').textContent)
$('#waves').innerHTML='<svg viewBox="0 0 1440 330" preserveAspectRatio="none">'+
  Array.from({length:19},(_,n)=>'<path d="M-20 '+(38+n*9)+' C 210 '+(10+n*15)+' 190 '+(305-n*8)+' 505 250 M930 236 C1200 '+(237-n*11)+' 1240 '+(18+n*14)+' 1460 '+(16+n*9)+'"/>').join('')+'</svg>'
switchTo('Vanilla JS')
