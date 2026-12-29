type
  TSmartIBANEdit = class(TEdit)
  private
    FState: TIbanState;
    FCompact, FDisplay: UnicodeString;
    FStart, FLength: Integer;
    FUpdating: Boolean;
    FOnStateChange: TNotifyEvent;
    function GetValid: Boolean;
    function GetSuggestions: UnicodeString;
    procedure TextEdited(Sender: TObject);
    procedure WatchSelection(Sender: TObject);
    procedure Publish;
    procedure Render(Start, Count: Integer);
    procedure SetGapHint;
  public
    constructor Create(AOwner: TComponent); override;
    function TrySetIBAN(const Input: UnicodeString; Caret: Integer = MaxInt): Boolean;
    procedure RefreshSelection;
    property Compact: UnicodeString read FCompact;
    property Valid: Boolean read GetValid;
    property Suggestions: UnicodeString read GetSuggestions;
    property IbanState: TIbanState read FState;
    property OnStateChange: TNotifyEvent read FOnStateChange write FOnStateChange;
  end;

// METHODS

function LogicalOffset(const S: UnicodeString; Caret: Integer): Integer;
var I: Integer;
begin
  Result := 0;
  if Caret > Length(S) then Caret := Length(S);
  for I := 1 to Caret do
    if (S[I] <> ' ') and (S[I] <> #160) then Inc(Result);
end;

function GroupedOffset(N: Integer): Integer;
begin
  Result := N;
  if N > 0 then Inc(Result, (N-1) div 4);
end;

constructor TSmartIBANEdit.Create(AOwner: TComponent);
var Watcher: TTimer;
begin
  inherited Create(AOwner);
  FState := Analyze('');
  // CHANGE_EVENT
  Watcher := TTimer.Create(Self);
  Watcher.Enabled := False;
  Watcher.Interval := 40;
  Watcher.OnTimer := WatchSelection;
  Watcher.Enabled := True;
end;

function TSmartIBANEdit.GetValid: Boolean;
begin
  Result := FState.Status = IbanValid;
end;

function TSmartIBANEdit.GetSuggestions: UnicodeString;
var I: Integer;
begin
  Result := '';
  if Length(FCompact) <> 1 then Exit;
  for I := Low(Formats) to High(Formats) do
    if WideChar(Formats[I][1]) = FCompact[1] then
    begin
      if Result <> '' then Result := Result + ' ';
      Result := Result + UnicodeString(Copy(Formats[I],1,2));
    end;
end;

procedure TSmartIBANEdit.Publish;
// KEYBOARD_VAR
begin
  // KEYBOARD_UPDATE
  if Assigned(FOnStateChange) then FOnStateChange(Self);
end;

procedure TSmartIBANEdit.Render(Start, Count: Integer);
begin
  FUpdating := True;
  try
    if Text <> FDisplay then Text := FDisplay;
    SelStart := Start;
    SelLength := Count;
    FStart := Start;
    FLength := Count;
  finally
    FUpdating := False;
  end;
  Publish;
end;

function TSmartIBANEdit.TrySetIBAN(const Input: UnicodeString; Caret: Integer): Boolean;
var Next: TIbanState;
begin
  if Caret < 0 then Caret := 0;
  Next := AnalyzeAt(Input, Caret);
  Result := Next.Status <> IbanFormat;
  if not Result then Exit;
  FState := Next;
  FCompact := UnicodeString(AnsiString(PAnsiChar(@Next.Value[0])));
  FDisplay := UnicodeString(AnsiString(PAnsiChar(@Next.Formatted[0])));
  Render(GroupedOffset(LogicalOffset(Input, Caret)), 0);
end;

procedure TSmartIBANEdit.SetGapHint;
var HintState: TIbanState;
begin
  HintState := Analyze(Copy(FDisplay, 1, FStart));
  FState.Keyboard := HintState.Keyboard;
  Move(HintState.Allowed, FState.Allowed, SizeOf(FState.Allowed));
end;

procedure TSmartIBANEdit.RefreshSelection;
begin
  if FUpdating or (Text <> FDisplay) then Exit;
  if (FStart = SelStart) and (FLength = SelLength) then Exit;
  FStart := SelStart;
  FLength := SelLength;
  if FState.Status = IbanFormat then SetGapHint
  else FState := AnalyzeAt(FDisplay, FStart);
  Publish;
end;

procedure TSmartIBANEdit.WatchSelection(Sender: TObject);
begin
  if // FOCUSED
    then RefreshSelection;
end;

procedure TSmartIBANEdit.TextEdited(Sender: TObject);
var Draft, Remaining: UnicodeString;
    Caret, Removed, I, Prefix, Suffix: Integer;
begin
  if FUpdating then Exit;
  Draft := Text;
  if Draft = FDisplay then Exit;
  // Some controls notify before updating the caret. Find the changed range,
  // preferring the actual caret for runs of identical digits.
  Prefix := 0;
  while (Prefix < Length(Draft)) and (Prefix < Length(FDisplay)) do
  begin
    if Draft[Prefix+1] <> FDisplay[Prefix+1] then Break;
    Inc(Prefix);
  end;
  Suffix := 0;
  while (Suffix < Length(Draft)-Prefix) and (Suffix < Length(FDisplay)-Prefix) do
  begin
    if Draft[Length(Draft)-Suffix] <> FDisplay[Length(FDisplay)-Suffix] then Break;
    Inc(Suffix);
  end;
  Caret := Length(Draft)-Suffix;
  Removed := Length(FDisplay)-Length(Draft);
  if (SelStart >= 0) and (SelStart <= Length(Draft)) and
     (SelStart+Removed >= 0) and (SelStart+Removed <= Prefix+FLength) and
     (Copy(Draft,SelStart+1,MaxInt) = Copy(FDisplay,SelStart+Removed+1,MaxInt)) then
    Caret := SelStart;

  // Deleting just a separator should remove the adjacent logical character.
  if (Removed = 1) and (FLength = 0) and (Copy(FDisplay,Caret+1,1) = ' ') then
  begin
    if FStart > Caret then Dec(Caret);
    Delete(Draft,Caret+1,1);
    Inc(Removed);
  end;
  if TrySetIBAN(Draft,Caret) then Exit;

  // Retain a temporary gap after a pure deletion in a mixed national mask.
  Remaining := FDisplay;
  if Removed > 0 then Delete(Remaining,Caret+1,Removed);
  if (Removed <= 0) or (Remaining <> Draft) then
  begin
    Render(FStart,FLength);
    Exit;
  end;
  FillChar(FState, SizeOf(FState), 0);
  FCompact := '';
  FDisplay := '';
  for I := 1 to Length(Draft) do
    if Draft[I] <> ' ' then
    begin
      if (Length(FCompact) > 0) and (Length(FCompact) mod 4 = 0) then
        FDisplay := FDisplay + ' ';
      FCompact := FCompact + Draft[I];
      FDisplay := FDisplay + Draft[I];
    end;
  for I := 1 to Length(FCompact) do FState.Value[I-1] := AnsiChar(FCompact[I]);
  for I := 1 to Length(FDisplay) do FState.Formatted[I-1] := AnsiChar(FDisplay[I]);
  FStart := GroupedOffset(LogicalOffset(Draft,Caret));
  SetGapHint;
  Render(FStart,0);
end;
