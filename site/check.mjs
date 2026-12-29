import {chromium,webkit,devices} from 'playwright-core'
import assert from 'node:assert/strict'
import {createServer} from 'node:http'
import {readFile} from 'node:fs/promises'
import {extname} from 'node:path'
import {snippets} from './snippets.js'
import registry from '../swift/iban-registry.json' with {type:'json'}

const server = createServer(async (req,res)=>{
  try {
    const pathname = new URL(req.url,'http://localhost').pathname
    if(!pathname.startsWith('/SmartIBANInput/')) return res.writeHead(404).end()
    const path=pathname.slice('/SmartIBANInput/'.length)||'index.html'
    const file = await readFile('build/pages/'+path)
    res.setHeader('Content-Type', {'.js':'text/javascript','.css':'text/css','.html':'text/html','.woff2':'font/woff2','.svg':'image/svg+xml'}[extname(path)] || 'application/octet-stream')
    res.end(file)
  } catch {res.writeHead(404).end()}
})
await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
let browser
try {
  browser = await chromium.launch({channel:'chrome'})
  const page = await browser.newPage({viewport:{width:1440,height:940},locale:'de-DE'})
  page.setDefaultTimeout(5000)
  const failures=[]
  page.on('pageerror',e=>{console.error(e);failures.push(e.message)})
  page.on('request',r=>{if (!r.url().startsWith('http://127.0.0.1:')) failures.push(r.url())})
  await page.goto('http://127.0.0.1:'+server.address().port+'/SmartIBANInput/')
  const input=page.locator('#mount input:not([type=hidden])')
  await input.waitFor()
  await page.evaluate(()=>document.fonts.ready)
  await page.screenshot({path:'build/playground.png',fullPage:true})
  const sample='GB82 WEST 1234 5698 7654 32'
  for(const tab of await page.locator('#tabs button').all()){
    await tab.click()
    await page.waitForFunction(name=>document.querySelector('#mount').dataset.active===name,await tab.getAttribute('data-name'))
    assert.equal(await input.inputValue(),sample)
    for(const [key,value] of Object.entries({autocomplete:'off',autocorrect:'off',autocapitalize:'characters',spellcheck:'false'})){
      assert.equal(await input.getAttribute(key),value)
    }
    await input.evaluate(el=>{el.focus();el.setSelectionRange(7,7);el.dispatchEvent(new Event('click'))})
    assert.equal(await input.getAttribute('inputmode'),'text')
    await input.press('Backspace')
    assert.equal(await input.inputValue(),'GB82 WST1 2345 6987 6543 2')
    await input.press('e')
    assert.equal(await input.inputValue(),sample)
    assert.equal(await input.evaluate(el=>el.selectionStart),7)
    await page.locator('#bad').click()
    assert.equal(await input.evaluate(el=>el.checkValidity()),false)
    await page.locator('#clear').click()
    await input.pressSequentially('g')
    assert.equal(await page.locator('#suggest button').count(),6)
    await page.locator('#suggest button').first().click()
    assert.equal(await input.inputValue(),'GB')
    assert.equal(await input.getAttribute('inputmode'),'numeric')
    await input.pressSequentially('82west12345698765432')
    assert.equal(await input.inputValue(),sample)
    console.log(await tab.getAttribute('data-name'),'OK')
  }
  for(const [platform,[file,code]] of Object.entries(snippets)){
    await page.selectOption('#platform',platform)
    await page.click('[data-topic="setup"]')
    assert.equal(await page.textContent('code'),code)
    assert.ok(!code.includes('autocomplete='))
    for(const topic of ['style','keyboard']){
      await page.click('[data-topic="'+topic+'"]')
      assert.ok((await page.textContent('#explanation')).length>30)
      assert.notEqual(await page.textContent('code'),code)
      assert.ok((await page.textContent('code')).trim().length>10)
    }
    const path=await page.locator('#file').getAttribute('href')
    assert.equal(path,'./dist/'+file)
    assert.ok((await page.request.get(new URL(path,page.url()).href)).ok())
  }
  await page.evaluate(()=>{
    Object.defineProperty(navigator,'clipboard',{value:{
      writeText:async value=>{window.copied=value},readText:async()=>window.copied
    }})
  })
  await page.click('#copy')
  assert.equal(await page.evaluate(()=>navigator.clipboard.readText()),sample.replaceAll(' ',''))
  await page.click('#snippet')
  assert.equal(await page.evaluate(()=>navigator.clipboard.readText()),await page.textContent('code'))
  await page.selectOption('#platform','Vanilla JS')
  await page.click('[data-topic="keyboard"]')
  await page.click('#copyExtra')
  assert.match(await page.evaluate(()=>navigator.clipboard.readText()),/data-iban-row/)
  await page.click('[data-topic="setup"]')
  const pending=page.waitForEvent('download')
  await page.click('.primary')
  assert.equal((await pending).suggestedFilename(),'SmartIBANInput.zip')
  await page.locator('#countries').click()
  assert.equal(await page.locator('#list button').count(),registry.countries.length)
  for(const {countryCode,example} of registry.countries){
    await page.locator('#list [data-code="'+countryCode+'"]').click()
    assert.equal((await input.inputValue()).replaceAll(' ',''),example)
    assert.equal(await input.evaluate(el=>el.checkValidity()),true)
    await page.locator('#countries').click()
  }
  await page.keyboard.press('Escape')
  await page.locator('#gb').click()
  for(const width of [390,320,768,1024]){
    await page.setViewportSize({width,height:844})
    assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),'overflow '+width)
    if(width===390){
      await page.emulateMedia({colorScheme:'dark'})
      await page.screenshot({path:'build/mobile.png',fullPage:true})
    }
  }
  assert.deepEqual(failures,[])
  console.log('All country examples and viewports passed')
  const profiles=process.argv.includes('--chrome-only') ? ['Pixel 7'] : ['Pixel 7','iPhone 13 Pro']
  for(const name of profiles){
    const engine=name.startsWith('iPhone') ? await webkit.launch({executablePath:process.env.WEBKIT_PATH}) : browser
    try {
      const mobile=await engine.newPage({...devices[name],locale:'de-DE'})
      mobile.setDefaultTimeout(5000)
      mobile.on('pageerror',e=>failures.push(e.message))
      await mobile.goto(page.url())
      const field=mobile.locator('#iban')
      await field.waitFor()
      await mobile.evaluate(()=>document.fonts.ready)
      await mobile.screenshot({path:'build/'+name.replaceAll(' ','')+'.png',fullPage:true})
      const tapAt=async index=>{
        const pos=await field.evaluate((el,index)=>{
          const r=el.getBoundingClientRect(), css=getComputedStyle(el)
          const ctx=document.createElement('canvas').getContext('2d')
          ctx.font=css.fontWeight+' '+css.fontSize+' '+css.fontFamily
          const dx=ctx.measureText(el.value.slice(0,index)).width+index*parseFloat(css.letterSpacing)
          return {x:r.left+dx-el.scrollLeft,y:r.top+r.height/2}
        },index)
        await mobile.touchscreen.tap(pos.x,pos.y)
      }
      await tapAt(7)
      assert.equal(await field.evaluate(el=>el.selectionStart),7)
      assert.equal(await field.getAttribute('inputmode'),'text')
      await field.press('Backspace')
      await field.press('e')
      assert.equal(await field.inputValue(),sample)
      await tapAt(13)
      assert.equal(await field.getAttribute('inputmode'),'numeric')
      for(const framework of ['Angular','Vue','React','Web Component','Vanilla JS']){
        const tab=mobile.locator('#tabs button[data-name="'+framework+'"]')
        await tab.tap()
        await mobile.waitForFunction(name=>document.querySelector('#mount').dataset.active===name,framework)
        assert.equal(await tab.getAttribute('aria-pressed'),'true')
        await mobile.tap('#clear')
        await field.pressSequentially('g')
        await mobile.locator('#suggest button').first().tap()
        assert.equal(await field.inputValue(),'GB')
        assert.equal(await field.getAttribute('inputmode'),'numeric')
        await field.pressSequentially('82')
        assert.equal(await field.getAttribute('inputmode'),'text')
        await mobile.tap('#clear')
        await field.pressSequentially('fr142004101005')
        await mobile.locator('#digits button').last().tap()
        assert.equal(await field.inputValue(),'FR14 2004 1010 050')
      }
      await mobile.tap('#countries')
      await mobile.locator('#search').waitFor()
      await mobile.fill('#search','Frankr')
      await mobile.tap('#list button')
      assert.ok(await field.evaluate(el=>el.checkValidity()))
      await mobile.tap('#theme')
      await mobile.tap('[data-mode=dark]')
      assert.ok(await field.evaluate(el=>el.checkValidity()))
      await mobile.tap('#gb')
      await mobile.screenshot({path:'build/'+name.replaceAll(' ','')+'Dark.png',fullPage:true})
      assert.deepEqual(failures,[])
      console.log(name,'touch tests OK')
      await mobile.tap('[data-topic="keyboard"]')
      assert.equal(await mobile.isVisible('#extra'),true)
      await mobile.tap('[data-topic="style"]')
      assert.match(await mobile.textContent('code'),/data-iban-status/)
      await mobile.setViewportSize({width:320,height:568})
      assert.ok(await mobile.evaluate(()=>document.documentElement.scrollWidth<=innerWidth))
      assert.equal(await mobile.locator('#tabs button:visible').count(),5)
      assert.equal(await mobile.locator('#framework').count(),0)
      assert.ok(await mobile.locator('#tabs').evaluate(el=>el.scrollWidth<=el.clientWidth &&
        [...el.children].every(b=>b.clientWidth>=44 && b.clientHeight>=44 && b.scrollWidth<=b.clientWidth)))
      await mobile.close()
    } finally {if(engine!==browser) await engine.close()}
  }
} finally {await browser?.close();server.close()}
