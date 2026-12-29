type
  TDemoForm = class(TForm)
  private
    Field: TSmartIBANEdit;
    TitleLabel, StatusLabel, HintLabel, CountryLabel, ValueLabel: TLabel;
    CopyButton, ThemeButton: TButton;
    Theme: Integer;
    function AddLabel(Y, H: Integer; const Content: string): TLabel;
    function AddButton(X, Y, W: Integer; const Content: string; Action: TNotifyEvent): TButton;
    procedure UpdateInfo(Sender: TObject);
    procedure Example(Sender: TObject);
    procedure CopyValue(Sender: TObject);
    procedure ChangeTheme(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
  end;

var DemoForm: TDemoForm;

// PLATFORM

procedure TDemoForm.UpdateInfo(Sender: TObject);
var MessageText, LayoutName: string;
begin
  case Field.IbanState.Status of
    IbanValid: MessageText := 'IBAN g'#252'ltig';
    IbanChecksum: MessageText := 'Pr'#252'fsumme falsch';
    IbanFormat: MessageText := 'Bitte Eingabe korrigieren';
  else
    MessageText := 'IBAN unvollst'#228'ndig';
  end;
  case Field.IbanState.Keyboard of
    IbanAlpha: LayoutName := 'Buchstaben';
    IbanNumeric: LayoutName := 'Ziffern';
    IbanAlphanumeric: LayoutName := 'Buchstaben und Ziffern';
  else
    LayoutName := 'Ende der IBAN';
  end;
  StatusLabel.CAPTION_PROP := MessageText;
  HintLabel.CAPTION_PROP := 'Tastatur: ' + LayoutName;
  if Field.Suggestions <> '' then
    CountryLabel.CAPTION_PROP := 'L'#228'nder: ' + Field.Suggestions
  else
    CountryLabel.CAPTION_PROP := 'Zeichen: ' + IntToStr(Length(Field.Compact));
  ValueLabel.CAPTION_PROP := Field.Compact;
  CopyButton.Enabled := Field.Valid;
end;

procedure TDemoForm.Example(Sender: TObject);
begin
  case TButton(Sender).Tag of
    1: Field.TrySetIBAN('gb82west12345698765432');
    2: Field.TrySetIBAN('DE89370400440532013000');
    3: Field.TrySetIBAN('DE89370400440532013001');
  else
    Field.TrySetIBAN('');
  end;
  Field.SetFocus;
  Field.SelStart := Length(Field.Text);
  Field.RefreshSelection;
end;

constructor TDemoForm.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := 'SmartIBAN - PLATFORM_NAME';
  ClientWidth := 360;
  ClientHeight := 396;
  // FORM_SETUP
  TitleLabel := AddLabel(16, 28, 'IBAN eingeben');
  Field := TSmartIBANEdit.Create(Self);
  Field.Parent := Self;
  Field.SetBounds(16, 52, 328, 40);
  // FIELD_SETUP
  CountryLabel := AddLabel(96, 38, '');
  StatusLabel := AddLabel(140, 24, '');
  HintLabel := AddLabel(168, 24, '');
  ValueLabel := AddLabel(198, 40, '');
  AddButton(16, 246, 60, 'GB', Example).Tag := 1;
  AddButton(84, 246, 60, 'DE', Example).Tag := 2;
  AddButton(152, 246, 76, 'Fehler', Example).Tag := 3;
  AddButton(236, 246, 74, 'Leeren', Example);
  CopyButton := AddButton(16, 296, 150, 'IBAN kopieren', CopyValue);
  ThemeButton := AddButton(174, 296, 136, 'System', ChangeTheme);
  Field.OnStateChange := UpdateInfo;
  Field.TrySetIBAN('');
end;

begin
  Application.Initialize;
  Application.CreateForm(TDemoForm, DemoForm);
  Application.Run;
end.
