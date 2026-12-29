System.SysUtils, System.Rtti, System.UITypes, FMX.Forms, FMX.Controls,
  FMX.StdCtrls, FMX.Graphics, FMX.Platform;
// FORM
function TDemoForm.AddLabel(Y, H: Integer; const Content: string): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(16, Y, ClientWidth-32, H);
  Result.Anchors := [TAnchorKind.akLeft, TAnchorKind.akTop, TAnchorKind.akRight];
  Result.WordWrap := True;
  Result.Text := Content;
end;

function TDemoForm.AddButton(X, Y, W: Integer; const Content: string; Action: TNotifyEvent): TButton;
begin
  Result := TButton.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(X, Y, W, 40);
  Result.Text := Content;
  Result.OnClick := Action;
end;

procedure TDemoForm.CopyValue(Sender: TObject);
var Service: IFMXClipboardService;
begin
  if not Field.Valid then Exit;
  if TPlatformServices.Current.SupportsPlatformService(IFMXClipboardService, Service) then
  begin
    Service.SetClipboard(TValue.From<string>(Field.Compact));
    StatusLabel.Text := 'IBAN kopiert';
  end
  else StatusLabel.Text := 'Zwischenablage nicht verf'#252'gbar';
end;

procedure TDemoForm.ChangeTheme(Sender: TObject);
var I: Integer; L: TLabel; Ink: TAlphaColor;
begin
  Theme := (Theme+1) mod 3;
  Ink := $FF131B23;
  Fill.Kind := TBrushKind.Solid;
  case Theme of
    1: begin Fill.Color := $FFFFFFFF; ThemeButton.Text := 'Hell'; end;
    2: begin Fill.Color := $FF182028; Ink := $FFFFFFFF; ThemeButton.Text := 'Dunkel'; end;
  else
    Fill.Kind := TBrushKind.None;
    ThemeButton.Text := 'System';
  end;
  for I := 0 to ComponentCount-1 do
    if Components[I] is TLabel then
    begin
      L := TLabel(Components[I]);
      if Theme = 0 then L.StyledSettings := L.StyledSettings + [TStyledSetting.FontColor]
      else
      begin
        L.StyledSettings := L.StyledSettings - [TStyledSetting.FontColor];
        L.TextSettings.FontColor := Ink;
      end;
    end;
end;
