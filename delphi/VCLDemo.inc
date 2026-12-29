System.SysUtils, Vcl.Forms, Vcl.Controls, Vcl.Graphics, Vcl.Clipbrd;
// FORM
function TDemoForm.AddLabel(Y, H: Integer; const Content: string): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := Self;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.SetBounds(16, Y, 328, H);
  Result.Caption := Content;
end;

function TDemoForm.AddButton(X, Y, W: Integer; const Content: string; Action: TNotifyEvent): TButton;
begin
  Result := TButton.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(X, Y, W, 40);
  Result.Caption := Content;
  Result.OnClick := Action;
end;

procedure TDemoForm.CopyValue(Sender: TObject);
begin
  if not Field.Valid then Exit;
  Clipboard.AsText := Field.Compact;
  StatusLabel.Caption := 'IBAN kopiert';
end;

procedure TDemoForm.ChangeTheme(Sender: TObject);
begin
  Theme := (Theme+1) mod 3;
  case Theme of
    1: begin Color := clWhite; Font.Color := clBlack; ThemeButton.Caption := 'Hell'; end;
    2: begin Color := $00282018; Font.Color := clWhite; ThemeButton.Caption := 'Dunkel'; end;
  else
    Color := clWindow;
    Font.Color := clWindowText;
    ThemeButton.Caption := 'System';
  end;
  Field.Color := Color;
  Field.Font.Color := Font.Color;
end;
