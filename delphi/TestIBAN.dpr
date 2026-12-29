program TestIBAN;
{$IFDEF FPC}{$mode delphi}{$ENDIF}
uses SmartIBAN;
var S: TIbanState;
begin
  S := Analyze('d');
  if AnsiString(PAnsiChar(@S.Allowed[0])) <> 'EJKO' then Halt(1);
  if Analyze('gb82').Keyboard <> IbanAlpha then Halt(2);
  if Analyze('GB82WEST').Keyboard <> IbanNumeric then Halt(3);
  if Analyze('DE89370400440532013000').Status <> IbanValid then Halt(4);
  if Analyze('DE'#0).Status <> IbanFormat then Halt(5);
  if AnalyzeAt('GB82 WEST 1234 5698 7654 32', 6).Keyboard <> IbanAlpha then Halt(6);
end.
