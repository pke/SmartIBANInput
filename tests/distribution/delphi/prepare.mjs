import {readFileSync,writeFileSync,mkdirSync,copyFileSync} from 'node:fs'
const root='build/distribution/'
const source='tests/distribution/delphi/'
const read=file=>readFileSync(file,'utf8')
for(const platform of ['VCL','FMX']) {
  const name='SmartIBAN'+platform
  const forms=platform==='FMX'?'FMX.Forms':'Vcl.Forms'
  const unit=read('dist/'+name+'.pas')
  const demo=read('dist/'+name+'Demo.dpr')
  const methods=unit.slice(unit.indexOf('const\n'),unit.indexOf('function Analyze('))+
    unit.split('\nimplementation\n')[1].slice(0,-5)
  if(!demo.includes(methods)) throw Error('Demo diverges from '+name)
  for(const real of [true,false]) {
    const dir=root+(real?'rad/':'mock/')+platform+'/'
    mkdirSync(dir,{recursive:true})
    for(const file of ['cases.pas.inc','corrections.inc']) copyFileSync(root+file,dir+file)
    copyFileSync(source+'Checks.inc',dir+'Checks.inc')
    if(real) copyFileSync('dist/'+name+'Demo.dpr',dir+name+'Demo.dpr')
    if(!real) copyFileSync(source+'TestControls.pas',dir+'TestControls.pas')
    writeFileSync(dir+name+'.pas',real?unit:unit.replace(/^uses .+;$/m,'uses Classes, TestControls;'))
    writeFileSync(dir+'Test'+platform+'.dpr',`program Test${platform};
{$APPTYPE CONSOLE}
${platform==='FMX'?'{$DEFINE TEST_FMX}':''}
uses ${real?forms+', '+(platform==='FMX'?'FMX.Types, ':''):'TestControls, '}${name};
{$I Checks.inc}
${real?'var Host: TForm;':''}
begin
  ${real?'Application.Initialize; Host := TForm.CreateNew(nil);':''}
  Field := TSmartIBANEdit.Create(nil);
  try
    ${real?'Field.Parent := Host; Host.Show; Field.SetFocus; Application.ProcessMessages;':''}
    RunTests;
    WriteLn('${platform} ${real?'native':'test double'} passed');
  finally
    Field.Free;
    ${real?'Host.Free;':''}
  end;
end.
`)
    if(!real) {
      // A program lacks the unit's interface forward declarations. Compile
      // the embedded program section separately to catch ordering problems.
      const inline=demo.slice(demo.indexOf('const\n'),demo.indexOf('type\n  TDemoForm'))
      const runner=read(dir+'Test'+platform+'.dpr')
      writeFileSync(dir+'TestDemo'+platform+'.dpr',
        runner.replace('program Test','program TestDemo')
          .replace('TestControls, '+name+';', 'Classes, TestControls;\n'+inline)
          .replace('test double passed','demo test double passed'))
    }
  }
}

writeFileSync(root+'rad/test.cmd',read(source+'test.cmd').replace(/\r?\n/g,'\r\n'))
