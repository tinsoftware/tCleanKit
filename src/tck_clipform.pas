{ tCleanKit – hộp thoại "Bảng tạm" (mẫu hộp thoại tGKIT: thanh đầu · nội dung cuộn · chân cố định):
  nội dung hiện tại (ẩn ••••, bấm Hiện mới đọc, tự ẩn sau 10 giây; nội dung nhạy cảm không bao giờ hiện), chẩn đoán ứng dụng đang giữ
  bảng tạm + cách sửa (Kết thúc tác vụ… / Khởi động lại rdpclip – chỉ khi bấm), lịch sử bảng tạm Win+V (chỉ xem trạng thái, xoá khi bấm),
  Xoá bảng tạm (hỏi lại – không hoàn tác được). Mở từ biểu tượng bảng tạm trên thanh tác vụ màn hình lớn. }
unit tck_clipform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls;

procedure ShowClipboardDlg(AOwner: TComponent; Demo: Boolean);

implementation

uses
  Math, StrUtils, tck_ui, tck_i18n, tck_brand, tck_dialogs, tck_clip, tck_procs;

type
  TClipForm = class(TForm)
  private
    FDemo: Boolean;
    FInfo: TClipInfo;
    FShown: Boolean;
    LblSum, LblDiag, LblTip, LblHist, LblMsg: TLabel;
    Memo: TMemo;
    BtnEye, BtnEnd, BtnRdp, BtnHistClear, BtnSettings: TTckButton;
    Tmr: TTimer;
    procedure Refresh;
    procedure HideText;
    procedure Msg(const Txt: string; C: TColor);
    procedure EyeClick(Sender: TObject);
    procedure RetryClick(Sender: TObject);
    procedure EndClick(Sender: TObject);
    procedure RdpClick(Sender: TObject);
    procedure HistClearClick(Sender: TObject);
    procedure SettingsClick(Sender: TObject);
    procedure ClearClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure TmrTick(Sender: TObject);
  public
    constructor CreateDlg(AOwner: TComponent; Demo: Boolean);
  end;

const
  MASK = '••••••••••••••••';   {noi18n}

constructor TClipForm.CreateDlg(AOwner: TComponent; Demo: Boolean);
var
  hd: TTckHeader;
  sb: TScrollBox;
  ft: TPanel;
  b: TTckButton;
  x0, w, y, bx: Integer;

  function Lbl(const Cap: string; H: Integer; Clr: TColor): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := sb;
    Result.ShowAccelChar := False;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Caption := Cap;
    Result.Font.Color := Clr;
    Result.SetBounds(x0, y, w, Max(H, WrapH(Cap, Result.Font, w)));
    Inc(y, Result.Height + S(6));
  end;

  function Head(const Cap: string): TLabel;
  begin
    Inc(y, S(6));
    Result := Lbl(Cap, S(22), ClrInk);
    Result.Font.Name := UIFontHead;
    Result.Font.Style := [fsBold];
  end;

  function Btn(const Cap, Ic: string; X: Integer; Ev: TNotifyEvent; K: TBtnKind = bkLight): TTckButton;
  begin
    Result := TTckButton.Create(Self);
    Result.Parent := sb;
    Result.Kind := K;
    Result.Icon := Ic;
    Result.Caption := Cap;
    Result.Height := S(32);
    Result.FitWidth;
    Result.SetBounds(X, y, Result.Width, S(32));
    Result.OnClick := Ev;
  end;

begin
  inherited CreateNew(AOwner, 1);
  FDemo := Demo;
  Caption := _('Bảng tạm') + ' – ' + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(24);
  w := S(600);
  ClientWidth := w + 2 * x0 + S(16);
  hd := TTckHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.Height := S(60);
  hd.SubTitle := _('Bảng tạm (Clipboard)');

  ft := MakeFooter(Self, ClientWidth);
  DlgButton(Self, ft, _('Xoá bảng tạm…'), 'clipboard-x', bkWarn, S(24), @ClearClick);
  b := DlgButton(Self, ft, _('Đóng'), '', bkPrimary, 0, @CloseClick);
  b.Upper := True;
  b.Width := S(110);
  b.Tag := 1;   // lề phải – TFooterPanel.Resize

  sb := TScrollBox.Create(Self);
  sb.Parent := Self;
  sb.Align := alClient;
  sb.BorderStyle := bsNone;
  sb.Color := clWhite;
  sb.HorzScrollBar.Visible := False;
  sb.VertScrollBar.Tracking := True;
  sb.VertScrollBar.Increment := S(24);

  y := S(8);
  // nội dung hiện tại
  Head(_('Đang có gì'));
  LblSum := Lbl(' ', S(20), ClrText);
  Memo := TMemo.Create(Self);
  Memo.Parent := sb;
  Memo.SetBounds(x0, y, w, S(72));
  Memo.ReadOnly := True;
  Memo.WordWrap := True;
  Memo.ScrollBars := ssAutoVertical;
  Inc(y, S(80));
  BtnEye := Btn(_('Hiện nội dung'), 'eye', x0, @EyeClick);
  Inc(y, S(40));
  Lbl(_('Nội dung chỉ đọc khi bạn bấm Hiện, tự ẩn sau 10 giây, không lưu hay gửi đi đâu. Nội dung do trình quản lý mật khẩu chép (đánh dấu nhạy cảm) không bao giờ hiện.'),
    S(20), ClrMuted);

  // chẩn đoán
  Head(_('Chẩn đoán'));
  LblDiag := Lbl(' ', S(20), ClrInk);
  LblDiag.Font.Style := [fsBold];
  LblTip := Lbl(' ', S(40), ClrText);
  bx := Btn(_('Thử lại'), 'refresh-cw', x0, @RetryClick).BoundsRect.Right + S(8);
  BtnEnd := Btn(_('Kết thúc tác vụ…'), 'circle-x', bx, @EndClick);
  bx := BtnEnd.BoundsRect.Right + S(8);
  BtnRdp := Btn(_('Khởi động lại rdpclip'), 'rotate-ccw', bx, @RdpClick);
  Inc(y, S(40));

  // lịch sử bảng tạm (Windows)
  {$IFDEF WINDOWS}
  Head(_('Lịch sử bảng tạm (Win+V)'));
  LblHist := Lbl(' ', S(20), ClrText);
  BtnHistClear := Btn(_('Xoá lịch sử bảng tạm…'), 'clipboard-x', x0, @HistClearClick);
  bx := BtnHistClear.BoundsRect.Right + S(8);
  BtnSettings := Btn(_('Mở Cài đặt › Bảng tạm'), 'external-link', bx, @SettingsClick);
  Inc(y, S(40));
  {$ENDIF}
  LblMsg := Lbl(' ', S(22), ClrMuted);
  Inc(y, S(4));
  ClientHeight := Min(hd.Height + y + ft.Height, Screen.WorkAreaHeight * 85 div 100 - S(40));

  Tmr := TTimer.Create(Self);
  Tmr.Enabled := False;
  Tmr.Interval := 10000;
  Tmr.OnTimer := @TmrTick;
  Refresh;
end;

procedure TClipForm.Msg(const Txt: string; C: TColor);
begin
  LblMsg.Font.Color := C;
  LblMsg.Caption := Txt;
end;

procedure TClipForm.HideText;
begin
  Tmr.Enabled := False;
  FShown := False;
  if FInfo.Kind = ckEmpty then
    Memo.Text := ''
  else
    Memo.Text := MASK;
  BtnEye.Caption := _('Hiện nội dung');
  BtnEye.Icon := 'eye';   {noi18n}
  BtnEye.FitWidth;
end;

procedure TClipForm.Refresh;
var
  h: THistState;
  t: string;
begin
  if FDemo then
    FInfo := ClipDemo
  else
    FInfo := ClipInspect;
  LblSum.Caption := ClipSummary(FInfo);
  HideText;
  BtnEye.Enabled := (FInfo.Kind = ckText) and not FInfo.Sensitive;
  if FInfo.Busy then
  begin
    LblDiag.Font.Color := ClrWarn;
    if FInfo.Holder <> '' then
      LblDiag.Caption := Format(_('Bảng tạm đang bị giữ bởi: %s'), [FInfo.Holder])
    else
      LblDiag.Caption := _('Bảng tạm đang bị giữ (không rõ ứng dụng)');
    LblTip.Caption := ClipHolderTip(FInfo.HolderKey);
  end
  else
  begin
    LblDiag.Font.Color := ClrOk;
    LblDiag.Caption := _('Bảng tạm hoạt động bình thường – không ứng dụng nào đang giữ.');
    LblTip.Caption := _('Gặp lỗi "không chép được vì bảng tạm đang được ứng dụng khác dùng": mở lại cửa sổ này đúng lúc lỗi để xem ứng dụng nào đang giữ.');
  end;
  BtnEnd.Visible := FInfo.Busy and FInfo.HolderOwn and (FInfo.HolderPid > 0) and (FInfo.HolderKey <> 'rdpclip');   {noi18n}
  BtnRdp.Visible := {$IFDEF WINDOWS}FInfo.Remote or (FInfo.HolderKey = 'rdpclip'){$ELSE}False{$ENDIF};   {noi18n}
  if not BtnEnd.Visible then
    BtnRdp.Left := BtnEnd.Left;
  {$IFDEF WINDOWS}
  if FDemo then
  begin
    h := Default(THistState);
    h.Supported := True;
    h.Enabled := True;
  end
  else
    h := ClipHistory;
  if not h.Supported then
    t := _('Windows này chưa có Lịch sử bảng tạm (cần Windows 10 bản 1809 trở lên).')
  else if h.Policy then
    t := _('Lịch sử bảng tạm bị chính sách của tổ chức tắt.')
  else
  begin
    t := IfThen(h.Enabled, _('Lịch sử bảng tạm: đang bật'), _('Lịch sử bảng tạm: đang tắt')) + ' · ' +
      IfThen(h.Cloud, _('đồng bộ giữa các thiết bị: đang bật'), _('đồng bộ giữa các thiết bị: đang tắt'));
    if h.Enabled then
      t := t + '. ' + _('Win+V giữ tối đa 25 mục gần nhất (cả mật khẩu đã chép nếu ứng dụng không đánh dấu) – xoá khi dùng máy chung.');
  end;
  LblHist.Caption := t;
  BtnHistClear.Enabled := h.Supported and h.Enabled;
  {$ENDIF}
end;

procedure TClipForm.TmrTick(Sender: TObject);
begin
  HideText;
end;

procedure TClipForm.EyeClick(Sender: TObject);
var
  t: string;
begin
  if FShown then
  begin
    HideText;
    Exit;
  end;
  if FDemo then
    t := _('Bản mẫu: nội dung bảng tạm hiện ở đây khi bạn bấm Hiện.')
  else
    t := ClipText(4000);
  if t = '' then
  begin
    Msg(_('Không đọc được nội dung (bảng tạm đã đổi, nhạy cảm hoặc không phải văn bản).'), ClrWarn);
    Exit;
  end;
  Memo.Text := t;
  FShown := True;
  BtnEye.Caption := _('Ẩn');
  BtnEye.Icon := 'eye-off';   {noi18n}
  BtnEye.FitWidth;
  Tmr.Enabled := True;
end;

procedure TClipForm.RetryClick(Sender: TObject);
begin
  Msg(' ', ClrMuted);
  Refresh;
end;

procedure TClipForm.EndClick(Sender: TObject);
var
  a: TRunApps;
  r, hit: TRunApp;
  p, nLeft: Integer;
  found: Boolean;
  err: string;
begin
  if not AskConfirm(Self, _('Kết thúc tác vụ'), Format(_('Đóng %s để nhả bảng tạm?'), [FInfo.Holder]) + LineEnding + LineEnding +
    _('tCleanKit gửi lệnh đóng như khi bạn bấm X: ứng dụng còn tài liệu chưa lưu sẽ hỏi bạn. Nếu không thoát, bạn sẽ được hỏi có buộc kết thúc không.'),
    VnUpper(_('Kết thúc')), 'circle-x') then
    Exit;
  if FDemo then
  begin
    Msg(_('Bản mẫu: không chạy thật.'), ClrMuted);
    Exit;
  end;
  Screen.Cursor := crHourGlass;
  try
    found := False;
    a := ListRunning(200);
    for r in a do
      for p in r.Pids do
        if p = FInfo.HolderPid then
        begin
          hit := r;
          found := True;
        end;
    if not found then
    begin
      Msg(_('Ứng dụng đã thoát.'), ClrOk);
      Refresh;
      Exit;
    end;
    if EndApp(hit, False, 5000, nLeft, err) then
      Msg(Format(_('Đã kết thúc %s.'), [hit.Name]), ClrOk)
    else if (err = '') and AskConfirm(Self, _('Kết thúc tác vụ'),
      Format(_('%s chưa thoát (%d tiến trình còn chạy) – có thể đang hỏi lưu tài liệu, hoặc chỉ thu xuống khay hệ thống.'),
      [hit.Name, nLeft]) + LineEnding + LineEnding + _('Xem cửa sổ của ứng dụng trước. Buộc kết thúc thì dữ liệu chưa lưu sẽ mất.'),
      VnUpper(_('Buộc kết thúc')), 'circle-x', True) then
    begin
      if EndApp(hit, True, 3000, nLeft, err) then
        Msg(Format(_('Đã kết thúc %s.'), [hit.Name]), ClrOk)
      else
        Msg(_('Lỗi:') + ' ' + err, ClrDanger);
    end
    else if err <> '' then
      Msg(_('Lỗi:') + ' ' + err, ClrDanger);
  finally
    Screen.Cursor := crDefault;
  end;
  Refresh;
end;

procedure TClipForm.RdpClick(Sender: TObject);
var
  err: string;
begin
  if FDemo then
  begin
    Msg(_('Bản mẫu: không chạy thật.'), ClrMuted);
    Exit;
  end;
  if RestartRdpclip(err) then
    Msg(_('Đã khởi động lại rdpclip – thử chép / dán lại.'), ClrOk)
  else
    Msg(_('Lỗi:') + ' ' + err, ClrDanger);
  Refresh;
end;

procedure TClipForm.HistClearClick(Sender: TObject);
var
  err: string;
begin
  if not AskConfirm(Self, _('Xoá lịch sử bảng tạm'),
    _('Xoá mọi mục trong Lịch sử bảng tạm (Win+V) – như Cài đặt › Hệ thống › Bảng tạm › Xoá. Mục đã ghim vẫn giữ.') + LineEnding +
    _('Không hoàn tác được.'), VnUpper(_('Xoá')), 'clipboard-x', True) then
    Exit;
  if FDemo then
  begin
    Msg(_('Bản mẫu: không chạy thật.'), ClrMuted);
    Exit;
  end;
  Screen.Cursor := crHourGlass;
  try
    if ClipHistoryClear(err) then
      Msg(_('Đã xoá lịch sử bảng tạm (trừ mục đã ghim).'), ClrOk)
    else
      Msg(_('Lỗi:') + ' ' + err, ClrDanger);
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TClipForm.SettingsClick(Sender: TObject);
begin
  ClipOpenSettings;
end;

procedure TClipForm.ClearClick(Sender: TObject);
var
  err: string;
begin
  if not AskConfirm(Self, _('Xoá bảng tạm'), _('Xoá nội dung đang có trong bảng tạm?') + ' ' + ClipSummary(FInfo) + LineEnding + LineEnding +
    _('Không hoàn tác được – bảng tạm không phải tệp nên không vào cách ly. Lịch sử bảng tạm (Win+V) không bị xoá.'),
    VnUpper(_('Xoá')), 'clipboard-x', True) then
    Exit;
  if FDemo then
  begin
    Msg(_('Bản mẫu: không chạy thật.'), ClrMuted);
    Exit;
  end;
  if ClipClear(err) then
    Msg(_('Đã xoá bảng tạm.'), ClrOk)
  else
    Msg(_('Lỗi:') + ' ' + err, ClrDanger);
  Refresh;
end;

procedure TClipForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure ShowClipboardDlg(AOwner: TComponent; Demo: Boolean);
var
  f: TClipForm;
begin
  f := TClipForm.CreateDlg(AOwner, Demo);
  try
    f.ShowModal;
  finally
    f.Memo.Clear;   // không giữ nội dung trong bộ nhớ của hộp thoại
    f.Free;
  end;
end;

end.
