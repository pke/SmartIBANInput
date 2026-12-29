import {build} from 'esbuild'
import registry from '../swift/iban-registry.json' with {type:'json'}
import {readFileSync as read,writeFileSync as write,copyFileSync as copy,cpSync,mkdirSync,rmSync} from 'node:fs'
import {execFileSync} from 'node:child_process'

const out='build/pages'
rmSync(out,{recursive:true,force:true})
mkdirSync(out,{recursive:true})
copy('LICENSE',out+'/LICENSE.txt')
cpSync('dist',out+'/dist',{recursive:true})
for(const f of ['IBAN-NOTICE.md','SingleFile.md','site/style.css','site/mark.svg']) copy(f,out+'/'+f.split('/').pop())
for(const font of ['manrope','jetbrains-mono']){
  const base='node_modules/@fontsource-variable/'+font
  copy(base+'/files/'+font+'-latin-wght-normal.woff2',out+'/'+font+'.woff2')
  copy(base+'/LICENSE',out+'/'+font+'-LICENSE.txt')
}
copy('node_modules/lucide-static/LICENSE',out+'/lucide-LICENSE.txt')
const html=read('site/index.html','utf8')
  .replace('@count', registry.countries.length)
  .replace('@release',registry.registry.release)
  .replace(/@icon\(([\w-]+)\)/g,(_,name)=>
  read('node_modules/lucide-static/icons/'+name+'.svg','utf8').replace('<svg','<svg aria-hidden="true"'))
write(out+'/index.html',html)
for(const name of ['javascript','react','vuedotjs','angular']){
  const color={javascript:'#f7df1e',react:'#0087ae',vuedotjs:'#219969',angular:'#db174d'}[name]
  const svg=read('node_modules/simple-icons/icons/'+name+'.svg','utf8')
  write(out+'/'+name+'.svg',svg.replace('<svg','<svg fill="'+color+'"'))
}
execFileSync('zip',['-q','-r','SmartIBANInput.zip','dist','LICENSE.txt','SingleFile.md','IBAN-NOTICE.md'],{cwd:out})
await build({entryPoints:['site/app.js'],outdir:out,bundle:true,splitting:true,format:'esm',
  target:'es2022',minify:true,legalComments:'linked',define:{ngDevMode:'false','process.env.NODE_ENV':'"production"'}})

