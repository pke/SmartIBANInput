import {mkdirSync,writeFileSync,readFileSync,copyFileSync} from 'node:fs'
import vectors,{edits} from './vectors.mjs'

const root='build/distribution/'
const read=file=>readFileSync(file,'utf8')
function write(path,content) {
  mkdirSync(root+path.slice(0,path.lastIndexOf('/')+1),{recursive:true})
  writeFileSync(root+path,content)
}
const rows = vectors.map(({text,caret,bytes,status,keyboard,expectedLength,value,formatted,allowed})=>[
  text,caret,bytes,['format','incomplete','checksum','valid'].indexOf(status),
  [null,'alpha','numeric','alphanumeric'].indexOf(keyboard),expectedLength,value,formatted,allowed
])
const tsv=rows.map(row=>row.join('\t')).join('\n')+'\n'
write('vectors.tsv',tsv)
const corrections = edits.map(row=>row.join('\t')).join('\n')+'\n'
write('edits.tsv',corrections)
for(const name of ['smartiban.rs','SmartIBAN.pas','smartiban.h','SmartIBAN.swift','SmartIBANField.swift',
  'SmartIBANTextField.swift','SmartIBANMacField.swift']) copyFileSync('dist/'+name,root+name)

// Pass a sized string to C, including the embedded NUL test.
const quote=s=>typeof s==='number'?s:JSON.stringify(s).replaceAll('\\u0000','\\000')
write('cases.inc',rows.map(([text,,bytes,...rest])=>
  '{'+[text,Buffer.byteLength(text),bytes,...rest].map(quote).join(',')+'},').join('\n'))
const pascal=s=>typeof s==='number'?s:"'"+s.replace(/[^ -~]/g,c=>"'+UnicodeString(WideChar("+c.charCodeAt(0)+"))+'")+"'"
write('cases.pas.inc',rows.map(([text,caret,,...rest],i)=>
  '  Check('+[i+1,text,caret,...rest].map(pascal).join(',')+');').join('\n'))

const modules=['SmartIBAN','SmartIBANField','SmartIBANEditText','NativeIbanField']
write('android/settings.gradle.kts',read('settings.gradle.kts').split('rootProject.name')[0]+
  'rootProject.name="Standalone"\ninclude('+modules.map(m=>'":'+m+'"').join(',')+')\n')
for(const file of ['build.gradle.kts','gradle.properties']) write('android/'+file,read(file))
for(const module of modules) {
  const base='android/'+module+'/'
  const compose = module.endsWith('Field')
  const gradle = module==='SmartIBAN'?read('kotlin/build.gradle.kts'):
    read('compose/build.gradle.kts').replace(/^.*project\(.*$/gm,'')
      .split('\n').filter(line=>compose||!line.match(/plugin.compose|material3|buildFeatures/)).join('\n')
  write(base+'build.gradle.kts',gradle)
  write(base+'src/main/kotlin/'+module+'.kt',read('dist/'+module+'.kt'))
  write(base+'src/test/kotlin/StandaloneTest.kt',read('tests/distribution/StandaloneTest.kt'))
  write(base+'src/test/resources/vectors.tsv',tsv)
  write(base+'src/test/resources/edits.tsv',corrections)
}
console.log(rows.length+' shared vectors prepared')
write('corrections.inc',edits.map(([from,a,b,text,to,pos,valid],i)=>
  '  EditCase('+[301+i,from,a,b,text,to,pos].map(pascal).join(',')+','+valid+');').join('\n'))
