export function delphi(read, emit) {
  const engine=read('delphi/SmartIBAN.pas').replace('{$I Masks.inc}',read('delphi/Masks.inc'))
  emit('SmartIBAN.pas',engine)
  const [api,impl]=engine.split('\nimplementation\n')
  const types=api.slice(api.indexOf('const\n'),api.indexOf('function Analyze('))
  const declarations=api.slice(api.indexOf('function Analyze('))
  const logic=impl.trimEnd().replace(/end\.$/,'')
  for(const platform of ['VCL','FMX']) {
    const name='SmartIBAN'+platform
    const fmx=platform==='FMX'
    const imports='System.Classes, '+(fmx?'FMX.Types, FMX.Edit':'Vcl.StdCtrls, Vcl.ExtCtrls')
    const [control,methods]=read('delphi/Control.inc')
      .replace('// CHANGE_EVENT',(fmx?'OnChangeTracking':'OnChange')+' := TextEdited;')
      .replace('// FOCUSED',fmx?'IsFocused':'Focused')
      .replace('// KEYBOARD_VAR',fmx?'var Requested: TVirtualKeyboardType;':'')
      .replace('// KEYBOARD_UPDATE',fmx?`case FState.Keyboard of
    IbanNumeric: Requested := TVirtualKeyboardType.NumberPad;
    IbanAlpha: Requested := TVirtualKeyboardType.Alphabet;
    IbanAlphanumeric: Requested := TVirtualKeyboardType.Default;
  else
    Requested := KeyboardType;
  end;
  if KeyboardType <> Requested then KeyboardType := Requested;`:'')
      .split('// METHODS')
    emit(name+'.pas',`unit ${name};
interface
uses ${imports};

${types}${control}${declarations}
implementation
${logic}${methods}end.`)
    const demo=read('delphi/'+platform+'Demo.inc')
    const [uses,platformCode]=demo.split('// FORM')
    const body=read('delphi/Demo.inc')
      .replace('// PLATFORM',platformCode.trim())
      .replaceAll('CAPTION_PROP',fmx?'Text':'Caption')
      .replace('PLATFORM_NAME',fmx?'FireMonkey':'VCL')
      .replace('// FORM_SETUP',fmx?'':"Position := poScreenCenter; Font.Name := 'Segoe UI'; Font.Size := 10;")
      .replace('// FIELD_SETUP',fmx?
        'Field.Width := ClientWidth-32; Field.Anchors := [TAnchorKind.akLeft,TAnchorKind.akTop,TAnchorKind.akRight];':
        'Field.AutoSize := False; Field.Font.Size := 12;')
    emit(name+'Demo.dpr',`program ${name}Demo;
{$APPTYPE GUI}
uses ${imports}, ${uses.trim()}

${types}${control}${logic}${methods}${body}`)
  }
}
