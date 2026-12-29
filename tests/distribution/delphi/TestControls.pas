unit TestControls;
{$mode delphiunicode}
interface
uses Classes;
type
  TVirtualKeyboardType = (Default, Alphabet, NumberPad);
  TTimer = class(TComponent)
  public
    Enabled: Boolean;
    Interval: Integer;
    OnTimer: TNotifyEvent;
  end;
  TEdit = class(TComponent)
  private
    FText: UnicodeString;
    procedure SetText(const S: UnicodeString);
    procedure SetSelection(const S: UnicodeString);
  public
    KeyboardType: TVirtualKeyboardType;
    OnChange, OnChangeTracking: TNotifyEvent;
    SelStart, SelLength: Integer;
    Focused, IsFocused: Boolean;
    property Text: UnicodeString read FText write SetText;
    property SelText: UnicodeString write SetSelection;
  end;
implementation
procedure TEdit.SetText(const S: UnicodeString);
begin
  FText := S;
  if Assigned(OnChange) then OnChange(Self);
  if Assigned(OnChangeTracking) then OnChangeTracking(Self);
end;
procedure TEdit.SetSelection(const S: UnicodeString);
var Draft: UnicodeString;
begin
  Draft := Copy(Text,1,SelStart)+S+Copy(Text,SelStart+SelLength+1,MaxInt);
  Inc(SelStart,Length(S));
  SelLength := 0;
  SetText(Draft);
end;
end.
