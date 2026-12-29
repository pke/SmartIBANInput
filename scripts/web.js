import ts from 'typescript'
import {writeFileSync} from 'node:fs'

export function web(read,emit) {
  // The typed modules are the sources for both JS and TS distributions.
  for(const name of ['core','editor','dom','react','react-native','angular']) {
    const source = read('js/'+name+'.ts')
    const result = ts.transpileModule(source,{compilerOptions:{
      target:ts.ScriptTarget.ES2022, module:ts.ModuleKind.ESNext, experimentalDecorators:true
    }})
    writeFileSync('js/'+name+'.js','// Generated from '+name+'.ts\n'+result.outputText)
  }
  function bundle(ext,...names) {
    const imports = new Set()
    const modules = names.map(name=>read('js/'+name+'.'+ext).replace(/^import .* from ['"]([^'"]+)['"];?$/gm,(line,path)=>{
      if (!path.startsWith('.')) imports.add(line)
      return ''
    }).trim())
    const masks = read('js/masks.js').replace('export default ',
      ext==='ts'?'const masks: Record<string,string> = ':'const masks = ')
    return [[...imports].join('\n'),masks,...modules].join('\n\n').trim()
  }
  const dom = ['core','editor','dom']
  emit('smartiban.js',bundle('js',...dom))
  emit('smartiban.ts',bundle('ts',...dom))
  emit('smart-iban.js',bundle('js',...dom,'element'))
  emit('SmartIBANField.tsx',bundle('ts',...dom,'react'))
  emit('SmartIBANNativeField.tsx',bundle('ts','core','editor','react-native'))
  emit('smart-iban.component.ts',bundle('ts',...dom,'angular'))
  emit('SmartIBANField.vue','<script>\n'+bundle('js',...dom,'vue')+'\nexport default IbanInput\n</script>')
}
