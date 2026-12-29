unit SmartIBAN;
{$IFDEF FPC}{$mode delphi}{$ENDIF}
interface
const
  IbanFormat = 0; IbanIncomplete = 1; IbanChecksum = 2; IbanValid = 3;
  IbanNone = 0; IbanAlpha = 1; IbanNumeric = 2; IbanAlphanumeric = 3;
type
  TIbanState = packed record
    Status, Keyboard, ExpectedLength: Byte;
    Value: array[0..34] of AnsiChar;
    Formatted: array[0..42] of AnsiChar;
    Allowed: array[0..36] of AnsiChar;
  end;
function Analyze(const Text: UnicodeString): TIbanState;
function AnalyzeAt(const Text: UnicodeString; Caret: NativeUInt): TIbanState;
implementation
const
{$I Masks.inc}
  Digits: ShortString = '0123456789';
  Letters: ShortString = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

function Checksum(const Value: ShortString): Boolean;
var I, R, Digit: Integer;
begin
  Result := False;
  Digit := (Ord(Value[3])-48)*10 + Ord(Value[4])-48;
  if (Digit < 2) or (Digit > 98) then Exit;
  R := 0;
  for I := 1 to Length(Value) do
  begin
    Digit := Ord(Value[(I+3) mod Length(Value)+1]);
    if Digit <= 57 then R := (R*10 + Digit-48) mod 97
    else R := (R*100 + Digit-55) mod 97;
  end;
  Result := R = 1;
end;

function AnalyzeAt(const Text: UnicodeString; Caret: NativeUInt): TIbanState;
var
  Value, Mask, Allowed: ShortString;
  I, N, Offset, Display: Integer;
  Code: Word;
  C: AnsiChar;
begin
  FillChar(Result, SizeOf(Result), 0);
  Value := '';
  Offset := 0;
  for I := 1 to Length(Text) do
  begin
    Code := Ord(Text[I]);
    if (Code = 32) or (Code = 160) then Continue;
    if (Code >= 97) and (Code <= 122) then Dec(Code, 32);
    if not (((Code >= 48) and (Code <= 57)) or ((Code >= 65) and (Code <= 90))) then Exit;
    if Length(Value) >= 34 then Exit;
    Value := Value + AnsiChar(Code);
    if NativeUInt(I) <= Caret then Inc(Offset);
  end;

  N := Length(Value);
  Mask := '';
  for I := Low(Formats) to High(Formats) do
    if Copy(Formats[I], 1, 2) = Copy(Value, 1, 2) then
    begin
      Mask := Formats[I];
      Break;
    end;
  if N >= 2 then
  begin
    if N > Length(Mask) then Exit;
    for I := 3 to N do
      if ((Mask[I] = 'n') and (Value[I] > '9')) or
         ((Mask[I] = 'a') and (Value[I] < 'A')) then Exit;
  end
  else if N = 1 then
  begin
    I := Low(Formats);
    while I <= High(Formats) do
    begin
      if Formats[I][1] = Value[1] then Break;
      Inc(I);
    end;
    if I > High(Formats) then Exit;
  end;

  Result.Status := IbanIncomplete;
  Result.ExpectedLength := Length(Mask);
  if (N >= 2) and (N = Length(Mask)) then
    if Checksum(Value) then Result.Status := IbanValid else Result.Status := IbanChecksum;
  Allowed := '';
  if Offset < 2 then
  begin
    Result.Keyboard := IbanAlpha;
    for I := Low(Formats) to High(Formats) do
      if Copy(Formats[I], 1, Offset) = Copy(Value, 1, Offset) then
      begin
        C := Formats[I][Offset+1];
        if Pos(C, Allowed) = 0 then Allowed := Allowed + C;
      end;
  end
  else if Offset < Length(Mask) then
    case Mask[Offset+1] of
      'n': begin Result.Keyboard := IbanNumeric; Allowed := Digits; end;
      'a': begin Result.Keyboard := IbanAlpha; Allowed := Letters; end;
      'c': begin Result.Keyboard := IbanAlphanumeric; Allowed := Digits + Letters; end;
    end;

  Display := 0;
  for I := 1 to N do
  begin
    if (I > 1) and ((I-1) mod 4 = 0) then
    begin
      Result.Formatted[Display] := ' ';
      Inc(Display);
    end;
    Result.Value[I-1] := Value[I];
    Result.Formatted[Display] := Value[I];
    Inc(Display);
  end;
  for I := 1 to Length(Allowed) do Result.Allowed[I-1] := Allowed[I];
end;

function Analyze(const Text: UnicodeString): TIbanState;
begin
  Result := AnalyzeAt(Text, Length(Text));
end;

end.
