procedure Require(OK: Boolean; Index: Integer);
begin
  if not OK then
  begin
    WriteLn('Failure at vector ', Index);
    Halt(1);
  end;
end;

var Field: TSmartIBANEdit;
procedure Check(Index: Integer; const Text: UnicodeString; Caret, Status, Keyboard, Expected: Integer;
                const Value, Formatted, Allowed: AnsiString);
var S: TIbanState;
begin
  S := AnalyzeAt(Text, Caret);
  Require((S.Status = Status) and (S.Keyboard = Keyboard) and (S.ExpectedLength = Expected)
     and (AnsiString(PAnsiChar(@S.Value[0])) = Value)
     and (AnsiString(PAnsiChar(@S.Formatted[0])) = Formatted)
     and (AnsiString(PAnsiChar(@S.Allowed[0])) = Allowed), Index);
  Require(Field.TrySetIBAN(Text, Caret) = (Status <> IbanFormat), Index);
  if Status <> IbanFormat then
    Require((Field.Text = UnicodeString(Formatted)) and (Field.Compact = UnicodeString(Value))
      and (Field.IbanState.Status = Status) and (Field.IbanState.Keyboard = Keyboard)
      and (Field.Valid = (Status = IbanValid)), Index);
end;

function DisplayPos(N: Integer): Integer;
begin
  Result := N;
  if N > 0 then Inc(Result, (N-1) div 4);
end;

procedure EditCase(Index: Integer; const Previous: UnicodeString; A, B: Integer;
                   const Inserted, Expected: UnicodeString; Caret: Integer; Valid: Boolean);
begin
  Require(Field.Compact = Previous, Index);
  Field.SelStart := DisplayPos(A);
  Field.SelLength := DisplayPos(B) - DisplayPos(A);
  Field.RefreshSelection;
  Field.SelText := Inserted;
  Require((Field.Compact = Expected) and (Field.Valid = Valid)
      and (Field.SelStart = DisplayPos(Caret)), Index);
end;

procedure RunTests;
begin
{$I cases.pas.inc}
  Field.TrySetIBAN('',0);
{$I corrections.inc}
  Field.SelLength := 0;
  Field.SelStart := 11;
  Field.RefreshSelection;
  Require(Field.Valid and (Field.IbanState.Keyboard = IbanNumeric), 401);
{$IFDEF TEST_FMX}
  Require(Field.KeyboardType = TVirtualKeyboardType.NumberPad, 406);
{$ENDIF}
  Field.SelStart := 7;
  Field.RefreshSelection;
  Require(Field.Valid and (Field.IbanState.Keyboard = IbanAlpha), 402);
{$IFDEF TEST_FMX}
  Require(Field.KeyboardType = TVirtualKeyboardType.Alphabet, 407);
{$ENDIF}
  Field.TrySetIBAN('d',1);
  Require(Field.Suggestions = 'DE DJ DK DO', 403);
  Field.TrySetIBAN('DE893704',8);
  Field.SelStart := 5;
  Field.SelLength := 0;
  Field.RefreshSelection;
  Field.SelStart := 4;
  Field.SelLength := 1;
  Field.SelText := '';
  Require((Field.Text = 'DE83 704') and (Field.SelStart = 3), 404);
  Field.TrySetIBAN('DE893704',8);
  Field.SelStart := 4;
  Field.SelLength := 0;
  Field.RefreshSelection;
  Field.SelLength := 1;
  Field.SelText := '';
  Require((Field.Text = 'DE89 704') and (Field.SelStart = 4), 405);
  Field.TrySetIBAN('DE89000000');
  Field.SelStart := 6;
  Field.SelLength := 0;
  Field.RefreshSelection;
  Field.SelText := '0';
  Require((Field.SelStart = 7) and (Field.Compact = 'DE890000000'), 408);
  Field.SelStart := 5;
  Field.SelLength := 3;
  Field.RefreshSelection;
  Field.SelText := '21 09';
  Require((Field.SelStart = 9) and (Field.Text = 'DE89 2109 0000'), 409);
  Field.TrySetIBAN('GB82');
  Field.SelText := '1';
  Require((Field.Text = 'GB82') and (Field.SelStart = 4), 410);
end;
