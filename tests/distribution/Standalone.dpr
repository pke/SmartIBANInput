program Standalone;
{$IFDEF FPC}{$mode delphi}{$ENDIF}
uses SmartIBAN;
procedure Check(Index: Integer; const Text: UnicodeString; Caret, Status, Keyboard, Expected: Integer;
                const Value, Formatted, Allowed: AnsiString);
var S: TIbanState;
begin
  S := AnalyzeAt(Text, Caret);
  if (S.Status <> Status) or (S.Keyboard <> Keyboard) or (S.ExpectedLength <> Expected)
     or (AnsiString(PAnsiChar(@S.Value[0])) <> Value)
     or (AnsiString(PAnsiChar(@S.Formatted[0])) <> Formatted)
     or (AnsiString(PAnsiChar(@S.Allowed[0])) <> Allowed) then
  begin
    WriteLn('Failure at vector ', Index);
    Halt(1);
  end;
end;
begin
{$I cases.pas.inc}
end.
