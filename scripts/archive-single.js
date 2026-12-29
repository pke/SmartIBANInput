import {execFileSync} from 'node:child_process'
import {mkdirSync,readdirSync,renameSync,mkdtempSync,rmdirSync} from 'node:fs'
mkdirSync('build',{recursive:true})
const staging=mkdtempSync('build/single-')
const name='SmartIBANInput-single-files.zip'
const files=readdirSync('dist').sort().map(file=>'dist/'+file)
execFileSync('zip',['-q',staging+'/'+name,'LICENSE','SingleFile.md','IBAN-NOTICE.md',...files])
renameSync(staging+'/'+name,'build/'+name)
rmdirSync(staging)

// Keep actual RAD Studio test projects alongside the matching demo and unit.
// Allowlist source files so locally built executables are never included.
const rad='build/distribution/rad'
const filesForDelphi=['test.cmd']
for(const platform of ['VCL','FMX']) {
  for(const file of ['SmartIBAN'+platform+'.pas','SmartIBAN'+platform+'Demo.dpr',
    'Test'+platform+'.dpr','Checks.inc','cases.pas.inc','corrections.inc'])
    filesForDelphi.push(platform+'/'+file)
}
const delphiZip=mkdtempSync('build/delphi-')+'/SmartIBANInput-Delphi.zip'
execFileSync('zip',['-q',delphiZip,'LICENSE','SingleFile.md','IBAN-NOTICE.md'])
execFileSync('zip',['-q',process.cwd()+'/'+delphiZip,...filesForDelphi],{cwd:rad})
renameSync(delphiZip,'build/SmartIBANInput-Delphi.zip')
rmdirSync(delphiZip.slice(0,delphiZip.lastIndexOf('/')))
