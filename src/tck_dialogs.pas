{ tCleanKit – hộp thoại theo mẫu tGKIT (docs/tGKIT.md mục 7): thanh đầu · nội dung cuộn · chân cố định.
  - Giới thiệu (phiên bản, tác giả 1 dòng, quyền riêng tư, cam kết an toàn, phím tắt) – nút Kiểm tra bản mới · ĐÓNG
  - Có bản mới (ghi chú phát hành · Bỏ qua bản này · Để sau · CẬP NHẬT NGAY) và đếm ngược khởi động lại sau khi tải xong
    (cùng cách tự cập nhật của tFolderAudit / tVideoAuto) }
unit tck_dialogs;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, tck_field, tck_ui;

procedure ShowAbout(AOwner: TComponent; OnUpdate: TNotifyEvent = nil; OnGuide: TNotifyEvent = nil);

{ chân hộp thoại cố định (nút Tag = 1 xếp sát lề phải) – dùng chung cho hộp thoại ở unit khác }
function MakeFooter(F: TForm; W: Integer): TPanel;
function DlgButton(F: TForm; P: TWinControl; const Cap, Ico: string; K: TBtnKind; X: Integer; Ev: TNotifyEvent): TTckButton;
{ chiều cao đoạn chữ khi ngắt dòng theo độ rộng W }
function WrapH(const Txt: string; AFont: TFont; W: Integer): Integer;

type
  TUpdChoice = (ucLater, ucNow, ucSkip);

{ hộp "Có bản mới": SelfUpdate = tự tải & cài được (Windows / macOS, thư mục ghi được), không thì nút chính mở trang tải }
function ShowUpdateDialog(AOwner: TComponent; const Version, Notes: string; SelfUpdate: Boolean): TUpdChoice;
{ "Đã tải bản mới – khởi động lại sau N giây": True = khởi động lại (bấm ngay hoặc hết giờ) }
function ShowRestartCountdown(AOwner: TComponent; const Version: string; Seconds: Integer): Boolean;
{ hộp hỏi lại theo mẫu tGKIT (thanh đầu · nội dung · chân cố định): Danger = nút chính màu cảnh báo }
function AskConfirm(AOwner: TComponent; const Title, Txt, OkCap, OkIcon: string; Danger: Boolean = False): Boolean;
{ OkCap = '' → hộp thông báo một nút Đóng }
{ hộp nhập một dòng chữ (VD tên gợi nhớ tài khoản Zalo – dữ liệu cá nhân, ô chữ xanh lá) }
function AskText(AOwner: TComponent; const Title, Prompt: string; var Value: string; Personal: Boolean = False): Boolean;

implementation

uses
  Math, StrUtils, LCLIntf, tck_brand, tck_i18n, tck_sys, tck_license, tck_proform, tck_guideform;

{ độ rộng chữ theo phông của nhãn (nhãn chưa hiện thì AutoSize chưa tính được) }
function TextW(const Txt: string; AFont: TFont): Integer;
var
  b: TBitmap;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font.Assign(AFont);
    if b.Canvas.Font.Size = 0 then
      b.Canvas.Font.Size := FS(9);
    Result := b.Canvas.TextWidth(Txt);
  finally
    b.Free;
  end;
end;

{ chiều cao thật của đoạn chữ khi ngắt dòng theo độ rộng W – tính cả xuống dòng (LineEnding) và dòng trống }
function WrapH(const Txt: string; AFont: TFont; W: Integer): Integer;
var
  b: TBitmap;
  words, paras: TStringArray;
  line, t, para: string;
  i, n, lh: Integer;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font.Assign(AFont);
    if b.Canvas.Font.Size = 0 then
      b.Canvas.Font.Size := FS(9);
    lh := b.Canvas.TextHeight('ÁgỹQ') + S(1);  {noi18n}
    paras := StringReplace(Txt, #13#10, #10, [rfReplaceAll]).Split([#10]);
    n := 0;
    for para in paras do
    begin
    words := para.Split([' ']);
    Inc(n);
    line := '';
    for i := 0 to High(words) do
    begin
      if line = '' then
        t := words[i]
      else
        t := line + ' ' + words[i];
      if (line <> '') and (b.Canvas.TextWidth(t) > W - S(4)) then
      begin
        Inc(n);
        line := words[i];
      end
      else
        line := t;
    end;
    end;
    Result := Max(1, n) * lh + S(2);
  finally
    b.Free;
  end;
end;

type
  { chân hộp thoại: nút có Tag = 1 xếp sát lề phải trong Resize (không neo akRight lúc tạo – tGKIT, co giãn DPI Windows) }
  TFooterPanel = class(TPanel)
  protected
    procedure Resize; override;
  end;

procedure TFooterPanel.Resize;
var
  i: Integer;
  c: TControl;
begin
  inherited Resize;
  for i := 0 to ControlCount - 1 do
  begin
    c := Controls[i];
    if c.Tag = 1 then
      c.Left := ClientWidth - S(24) - c.Width;
  end;
end;

{ chân hộp thoại cố định: nền Soft, kẻ 1px Line }
function MakeFooter(F: TForm; W: Integer): TPanel;
var
  ln: TPanel;
begin
  Result := TFooterPanel.Create(F);
  Result.Parent := F;
  Result.Align := alBottom;
  Result.SetBounds(0, 0, W, S(60));
  Result.BevelOuter := bvNone;
  Result.Color := ClrSoft;
  Result.ParentColor := False;
  ln := TPanel.Create(F);
  ln.Parent := Result;
  ln.Align := alTop;
  ln.Height := 1;
  ln.BevelOuter := bvNone;
  ln.Color := ClrLine;
  ln.ParentColor := False;
end;

function MakeScroll(F: TForm): TScrollBox;
begin
  Result := TScrollBox.Create(F);
  Result.Parent := F;
  Result.Align := alClient;
  Result.BorderStyle := bsNone;
  Result.Color := clWhite;
  Result.HorzScrollBar.Visible := False;
  Result.VertScrollBar.Tracking := True;
  Result.VertScrollBar.Increment := S(24);
end;

{ ---------- Giới thiệu ---------- }

type
  TAboutForm = class(TForm)
  private
    FOnUpdate, FOnGuide: TNotifyEvent;
    FProLbl: TLabel;
    procedure UpdClick(Sender: TObject);
    procedure ProClick(Sender: TObject);
    procedure GuideClick(Sender: TObject);
    procedure CliGuideClick(Sender: TObject);
    procedure DonateClick(Sender: TObject);
    procedure LinkClick(Sender: TObject);
    procedure MailClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
  public
    constructor CreateDlg(AOwner: TComponent);
  end;

constructor TAboutForm.CreateDlg(AOwner: TComponent);
var
  hd: TTckHeader;
  sb: TScrollBox;
  ft: TPanel;
  x, y, w, tw, y0: Integer;
  btn: TTckButton;
  box, bar: TShape;
  lbl: TLabel;

  function L(const Cap: string; Bold: Boolean; Clr: TColor; H: Integer): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := sb;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.ShowAccelChar := False;
    Result.Caption := Cap;
    Result.Font.Color := Clr;
    if Bold then
    begin
      Result.Font.Name := UIFontHead;
      Result.Font.Style := [fsBold];
    end;
    H := Max(H, WrapH(Cap, Result.Font, tw));
    Result.SetBounds(S(24), y, tw, H);
    Inc(y, H + S(4));
  end;

  { mục trên một dòng: đặt nối tiếp từ x }
  function R(const Cap: string; Bold: Boolean; Clr: TColor; Click: TNotifyEvent): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := sb;
    Result.ShowAccelChar := False;
    Result.Caption := Cap;
    Result.Font.Color := Clr;
    if Bold then
    begin
      Result.Font.Name := UIFontHead;
      Result.Font.Style := [fsBold];
    end;
    if Assigned(Click) then
    begin
      Result.Cursor := crHandPoint;
      Result.Font.Style := Result.Font.Style + [fsUnderline];
      Result.OnClick := Click;
    end;
    Result.AutoSize := False;
    Result.SetBounds(x, y, TextW(Cap, Result.Font) + S(10), S(22));
    Inc(x, Result.Width);
  end;

  procedure Sep;
  begin
    R(' · ', False, ClrMuted, nil);
  end;

  { biểu tượng Lucide 16px đầu dòng, chữ bắt đầu sau đó }
  procedure Ico(const Name: string; C: Char);
  var
    im: TImage;
    pg: TPortableNetworkGraphic;
  begin
    im := TImage.Create(Self);
    im.Parent := sb;
    im.SetBounds(x, y + S(3), S(16), S(16));
    im.Stretch := True;
    pg := tck_ui.LoadIcon(Name, C, S(16));
    if pg <> nil then
      im.Picture.Assign(pg);
    Inc(x, S(24));
  end;

  procedure Gap;
  begin
    Inc(y, S(10));
  end;

begin
  inherited CreateNew(AOwner, 1);
  Caption := _('Giới thiệu ') + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  w := Min(S(640), Screen.WorkAreaWidth - S(40));   // tGKIT mục 7: Giới thiệu rộng 640px
  tw := w - S(48) - S(16);   // chừa chỗ thanh cuộn
  ClientWidth := w;
  hd := TTckHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.Height := S(60);

  ft := MakeFooter(Self, w);
  btn := TTckButton.Create(Self);
  btn.Parent := ft;
  btn.Caption := _('Kiểm tra bản mới');
  btn.Icon := 'refresh-cw';
  btn.Height := S(36);
  btn.FitWidth;
  btn.SetBounds(S(24), S(12), btn.Width, S(36));
  btn.OnClick := @UpdClick;
  DlgButton(Self, ft, _('Kích hoạt Pro'), 'key', bkLight, btn.BoundsRect.Right + S(8), @ProClick);
  btn := TTckButton.Create(Self);
  btn.Parent := ft;
  btn.Kind := bkPrimary;
  btn.Upper := True;
  btn.Caption := _('Đóng');
  btn.SetBounds(w - S(24) - S(110), S(12), S(110), S(36));
  btn.Tag := 1;   // lề phải – TFooterPanel.Resize
  btn.OnClick := @CloseClick;

  sb := MakeScroll(Self);
  y := S(14);
  L(_('Phiên bản ') + AppVersion + ' · ' + OSName, True, ClrInk, S(20));
  FProLbl := L(ProStatusText, True, ProStateColor, S(20));
  FProLbl.Cursor := crHandPoint;
  FProLbl.OnClick := @ProClick;
  L(_('Dọn rác hệ thống, trình duyệt, Zalo và ứng dụng, cache AI & lập trình, rác máy chủ – theo bộ quy tắc có giải thích.') + ' ' +
    _('Xem trước từng tệp, cách ly để hoàn tác, hướng dẫn tự dọn, lịch dọn tự động, phần mềm cũ.'), False, ClrText, S(20));
  // khối tác giả + Ủng hộ (tGKIT mục 7 – Chuẩn tKit 12/2026): nền nhạt, vạch màu thương hiệu bên trái (TShape tạo trước để nằm dưới chữ)
  Inc(y, S(4));
  box := TShape.Create(Self);
  box.Parent := sb;
  box.Shape := stRoundRect;
  box.Brush.Color := ClrSoft;
  box.Pen.Color := ClrLine;
  bar := TShape.Create(Self);
  bar.Parent := sb;
  bar.Brush.Color := ClrPrimary;
  bar.Pen.Style := psClear;
  y0 := y;
  Inc(y, S(8));
  x := S(40);
  Ico('code-xml', 'B');
  R(_('Phát triển bởi ') + Developer, True, ClrInk, nil);
  Sep;
  R(StringReplace(DeveloperUrl, 'https://', '', []), False, ClrPrimary, @LinkClick);
  Sep;
  R(DeveloperEmail, False, ClrPrimary, @MailClick);
  Inc(y, S(26));
  // Ủng hộ: đúng một dòng – không số tài khoản trong app, không nút / hộp nhắc, không liên quan Pro
  x := S(40);
  Ico('heart', 'R');
  R(_('Thấy app hữu ích?'), False, ClrText, nil);
  R(_('Ủng hộ tinsoftware'), True, ClrPrimary, @DonateClick);
  // phần trong ngoặc không vừa dòng (cỡ chữ lớn, tiếng Anh…) → xuống dòng, thẳng hàng chữ sau biểu tượng
  lbl := R(_('(cà phê giúp code chạy nhanh hơn)'), False, ClrMuted, nil);
  if lbl.Left + lbl.Width > S(24) + tw - S(8) then
  begin
    Inc(y, S(22));
    lbl.SetBounds(S(40) + S(24), y, lbl.Width, lbl.Height);
  end;
  Inc(y, S(22) + S(8));
  box.SetBounds(S(24), y0, tw, y - y0);
  bar.SetBounds(S(24), y0 + S(6), S(3), y - y0 - S(12));
  Inc(y, S(10));
  // Hướng dẫn: tiêu đề riêng, các link cùng một dòng
  L(_('Hướng dẫn'), True, ClrInk, S(20));
  x := S(24);
  Ico('book-open', 'D');
  R(_('Hướng dẫn sử dụng (F1)'), False, ClrPrimary, @GuideClick);
  Inc(x, S(16));
  Ico('square-terminal', 'D');
  R(_('Hướng dẫn dòng lệnh'), False, ClrPrimary, @CliGuideClick);
  Inc(y, S(24));
  Gap;
  L(_('Quyền riêng tư'), True, ClrInk, S(20));
  L(_(PrivacyNote), False, ClrText, S(20));
  L(_('Dữ liệu lưu tại: ') + DataDir + IfThen(IsPortable, _('  (portable – cạnh file exe)'), ''), False, ClrMuted, S(20));
  Gap;
  L(_('Cam kết an toàn'), True, ClrInk, S(20));
  L(_(ScopeNote), False, ClrOk, S(20));
  L(_('Mọi lần dọn được ghi vào nhật ký (clean-log) kèm danh sách tệp; tệp cách ly giữ lại theo số ngày trong Cài đặt.'), False, ClrText, S(20));
  Gap;
  L(_('Phím tắt'), True, ClrInk, S(20));
  L(_('F5 quét · Ctrl+Enter dọn · Esc dừng · Ctrl+F lọc · F1 hướng dẫn · Ctrl+, cài đặt'), False, ClrText, S(20));
  Gap;
  L(_('Dòng lệnh: tCleanKit-cli --help · máy chủ MCP cho trợ lý AI: tCleanKit-cli --mcp.'), False, ClrMuted, S(18));
  L(_('Phông Chakra Petch, Exo 2 (SIL OFL) · biểu tượng Lucide (ISC).'), False, ClrMuted, S(18));
  Inc(y, S(6));
  // cao vừa nội dung, tối đa 85% vùng làm việc của màn hình – phần còn lại cuộn
  ClientHeight := Min(hd.Height + y + ft.Height, Screen.WorkAreaHeight * 85 div 100 - S(40));
end;

procedure TAboutForm.UpdClick(Sender: TObject);
begin
  if Assigned(FOnUpdate) then
    FOnUpdate(Self);
end;

procedure TAboutForm.ProClick(Sender: TObject);
begin
  ShowProActivate(Self);
  FProLbl.Caption := ProStatusText;
  FProLbl.Font.Color := ProStateColor;
end;

procedure TAboutForm.GuideClick(Sender: TObject);
begin
  if Assigned(FOnGuide) then
    FOnGuide(Self);
end;

procedure TAboutForm.CliGuideClick(Sender: TObject);
begin
  ShowGuide(gkCli);
end;

{ trang Liên hệ & Ủng hộ chung của tinsoftware – tài khoản soạn ở Quản trị › Giới thiệu, đổi không cần phát hành lại app }
procedure TAboutForm.DonateClick(Sender: TObject);
begin
  OpenURL(IfThen(IsVi, 'https://tinsoftware.net/gioi-thieu#lien-he', 'https://tinsoftware.net/en/about#lien-he'));  {noi18n}
end;

procedure TAboutForm.LinkClick(Sender: TObject);
begin
  OpenURL(DeveloperUrl);
end;

procedure TAboutForm.MailClick(Sender: TObject);
begin
  OpenURL('mailto:' + DeveloperEmail + '?subject=' + AppName + '%20' + AppVersion);
end;

procedure TAboutForm.CloseClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure ShowAbout(AOwner: TComponent; OnUpdate: TNotifyEvent; OnGuide: TNotifyEvent);
var
  f: TAboutForm;
begin
  f := TAboutForm.CreateDlg(AOwner);
  f.FOnUpdate := OnUpdate;
  f.FOnGuide := OnGuide;
  try
    f.ShowModal;
  finally
    f.Free;
  end;
end;

{ ---------- Có bản mới ---------- }

type
  TUpdDlg = class(TForm)
  private
    procedure NowClick(Sender: TObject);
    procedure SkipClick(Sender: TObject);
    procedure LaterClick(Sender: TObject);
  end;

procedure TUpdDlg.NowClick(Sender: TObject);
begin
  ModalResult := mrYes;
end;

procedure TUpdDlg.SkipClick(Sender: TObject);
begin
  ModalResult := mrIgnore;
end;

procedure TUpdDlg.LaterClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function DlgButton(F: TForm; P: TWinControl; const Cap, Ico: string; K: TBtnKind; X: Integer;
  Ev: TNotifyEvent): TTckButton;
begin
  Result := TTckButton.Create(F);
  Result.Parent := P;
  Result.Kind := K;
  Result.Icon := Ico;
  Result.Caption := Cap;
  Result.Height := S(36);
  Result.FitWidth;
  Result.SetBounds(X, S(12), Result.Width, S(36));
  Result.OnClick := Ev;
end;

function ShowUpdateDialog(AOwner: TComponent; const Version, Notes: string; SelfUpdate: Boolean): TUpdChoice;
var
  f: TUpdDlg;
  hd: TTckHeader;
  sb: TScrollBox;
  ft: TPanel;
  w, y, lx, cw: Integer;
  lb: TLabel;
  m: TMemo;
  b: TTckButton;
  txt: string;
begin
  f := TUpdDlg.CreateNew(AOwner, 1);
  try
    f.Caption := _('Có bản mới');
    f.BorderStyle := bsDialog;
    f.Position := poOwnerFormCenter;
    f.Font.Name := UIFontBody;
    f.Font.Size := FS(9);
    f.Color := clWhite;
    w := S(600);
    f.ClientWidth := w;
    hd := TTckHeader.Create(f);
    hd.Parent := f;
    hd.Align := alTop;
    hd.Height := S(60);
    hd.SubTitle := _('Có bản mới');
    ft := MakeFooter(f, w);
    b := DlgButton(f, ft, _('Bỏ qua bản này'), '', bkLight, S(24), @f.SkipClick);
    DlgButton(f, ft, _('Để sau'), '', bkLight, b.Left + b.Width + S(8), @f.LaterClick);
    if SelfUpdate then
      b := DlgButton(f, ft, _('Cập nhật ngay'), 'cloud-download', bkPrimary, 0, @f.NowClick)
    else
      b := DlgButton(f, ft, _('Mở trang tải'), 'external-link', bkPrimary, 0, @f.NowClick);
    b.Upper := True;
    b.FitWidth;
    b.Left := w - S(24) - b.Width;
    b.Tag := 1;   // lề phải – TFooterPanel.Resize
    sb := MakeScroll(f);
    lx := S(24);
    cw := w - S(48);
    y := S(16);
    lb := TLabel.Create(f);
    lb.Parent := sb;
    lb.ShowAccelChar := False;
    lb.Font.Name := UIFontHead;
    lb.Font.Size := FS(13);
    lb.Font.Style := [fsBold];
    lb.Font.Color := ClrInk;
    lb.Caption := AppName + ' ' + Version;
    lb.SetBounds(lx, y, cw, S(28));
    Inc(y, S(32));
    if SelfUpdate then
      txt := Format(_('Bạn đang dùng bản %s. Bản mới được tải từ trang phát hành chính thức, kiểm tra mã SHA-256 rồi cài; tCleanKit tự mở lại.'), [AppVersion])
    else
      txt := Format(_('Bạn đang dùng bản %s. Bản này không tự cài được (Linux hoặc thư mục app không ghi được) – mở trang tải để tải bản mới.'), [AppVersion]);
    lb := TLabel.Create(f);
    lb.Parent := sb;
    lb.AutoSize := False;
    lb.WordWrap := True;
    lb.ShowAccelChar := False;
    lb.Font.Color := ClrMuted;
    lb.Caption := txt;
    lb.SetBounds(lx, y, cw, WrapH(txt, lb.Font, cw));
    Inc(y, lb.Height + S(14));
    lb := TLabel.Create(f);
    lb.Parent := sb;
    lb.ShowAccelChar := False;
    lb.Font.Name := UIFontHead;
    lb.Font.Style := [fsBold];
    lb.Font.Color := ClrText;
    lb.Caption := _('Có gì mới');
    lb.SetBounds(lx, y, cw, S(22));
    Inc(y, S(28));
    m := TMemo.Create(f);
    m.Parent := sb;
    m.ReadOnly := True;
    m.ScrollBars := ssAutoVertical;
    m.WordWrap := True;
    m.SetBounds(lx, y, cw, S(200));
    if Trim(Notes) = '' then
      m.Text := _('Chưa có ghi chú cho bản này.')
    else
      m.Text := Trim(Notes);
    Inc(y, S(216));
    f.ClientHeight := Min(hd.Height + y + ft.Height, Screen.WorkAreaHeight * 85 div 100 - S(40));
    f.ActiveControl := b;
    case f.ShowModal of
      mrYes: Result := ucNow;
      mrIgnore: Result := ucSkip;
    else
      Result := ucLater;
    end;
  finally
    f.Free;
  end;
end;

{ ---------- Đếm ngược khởi động lại ---------- }

type
  TRestartDlg = class(TForm)
  private
    FLeft: Integer;
    FVer: string;
    Lbl: TLabel;
    Tmr: TTimer;
    procedure Tick(Sender: TObject);
    procedure NowClick(Sender: TObject);
    procedure LaterClick(Sender: TObject);
    procedure UpdateText;
  end;

procedure TRestartDlg.UpdateText;
begin
  Lbl.Caption := Format(_('Đã tải và kiểm tra xong tCleanKit %s. App sẽ khởi động lại sau %d giây để cài bản mới.'), [FVer, FLeft]);
end;

procedure TRestartDlg.Tick(Sender: TObject);
begin
  Dec(FLeft);
  if FLeft <= 0 then
  begin
    Tmr.Enabled := False;
    ModalResult := mrYes;
  end
  else
    UpdateText;
end;

procedure TRestartDlg.NowClick(Sender: TObject);
begin
  Tmr.Enabled := False;
  ModalResult := mrYes;
end;

procedure TRestartDlg.LaterClick(Sender: TObject);
begin
  Tmr.Enabled := False;
  ModalResult := mrCancel;
end;

function ShowRestartCountdown(AOwner: TComponent; const Version: string; Seconds: Integer): Boolean;
var
  f: TRestartDlg;
  hd: TTckHeader;
  ft: TPanel;
  w: Integer;
  b: TTckButton;
  note: TLabel;
  txt: string;
begin
  f := TRestartDlg.CreateNew(AOwner, 1);
  try
    f.Caption := _('Cập nhật tCleanKit');
    f.BorderStyle := bsDialog;
    f.Position := poOwnerFormCenter;
    f.Font.Name := UIFontBody;
    f.Font.Size := FS(9);
    f.Color := clWhite;
    f.FormStyle := fsStayOnTop;
    w := S(520);
    f.ClientWidth := w;
    f.FVer := Version;
    f.FLeft := Seconds;
    hd := TTckHeader.Create(f);
    hd.Parent := f;
    hd.Align := alTop;
    hd.Height := S(60);
    hd.SubTitle := _('Cập nhật tCleanKit');
    ft := MakeFooter(f, w);
    DlgButton(f, ft, _('Để sau'), '', bkLight, S(24), @f.LaterClick);
    b := DlgButton(f, ft, _('Khởi động lại ngay'), 'refresh-cw', bkPrimary, 0, @f.NowClick);
    b.Upper := True;
    b.FitWidth;
    b.Left := w - S(24) - b.Width;
    b.Tag := 1;
    f.Lbl := TLabel.Create(f);
    f.Lbl.Parent := f;
    f.Lbl.AutoSize := False;
    f.Lbl.WordWrap := True;
    f.Lbl.ShowAccelChar := False;
    f.Lbl.Font.Color := ClrInk;
    f.UpdateText;
    f.Lbl.SetBounds(S(24), hd.Height + S(18), w - S(48), WrapH(f.Lbl.Caption, f.Lbl.Font, w - S(48)) + S(4));
    txt := _('Để sau: bản mới sẽ được cài khi bạn thoát tCleanKit.');
    note := TLabel.Create(f);
    note.Parent := f;
    note.AutoSize := False;
    note.WordWrap := True;
    note.ShowAccelChar := False;
    note.Font.Color := ClrMuted;
    note.Caption := txt;
    note.SetBounds(S(24), f.Lbl.Top + f.Lbl.Height + S(8), w - S(48), WrapH(txt, note.Font, w - S(48)));
    f.ClientHeight := note.Top + note.Height + S(20) + ft.Height;
    f.Tmr := TTimer.Create(f);
    f.Tmr.Interval := 1000;
    f.Tmr.OnTimer := @f.Tick;
    f.Tmr.Enabled := True;
    f.ActiveControl := b;
    Result := f.ShowModal = mrYes;
  finally
    f.Free;
  end;
end;

type
  TAskDlg = class(TForm)
  public
    procedure OkClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
  end;

procedure TAskDlg.OkClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure TAskDlg.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function MakeAsk(AOwner: TComponent; const Title: string; W: Integer; out Hd: TTckHeader; out Ft: TPanel;
  const OkCap, OkIcon: string; Danger: Boolean): TAskDlg;
var
  b: TTckButton;
begin
  Result := TAskDlg.CreateNew(AOwner, 1);
  Result.Caption := Title;
  Result.BorderStyle := bsDialog;
  Result.Position := poOwnerFormCenter;
  Result.Font.Name := UIFontBody;
  Result.Font.Size := FS(9);
  Result.Color := clWhite;
  Result.ClientWidth := W;
  Hd := TTckHeader.Create(Result);
  Hd.Parent := Result;
  Hd.Align := alTop;
  Hd.Height := S(60);
  Hd.SubTitle := Title;
  Ft := MakeFooter(Result, W);
  if OkCap = '' then
  begin
    { hộp thông báo: chỉ một nút Đóng }
    b := DlgButton(Result, Ft, _('Đóng'), '', bkPrimary, 0, @Result.OkClick);
    b.FitWidth;
    b.Left := W - S(24) - b.Width;
    b.Tag := 1;
    Result.ActiveControl := b;
    Exit;
  end;
  DlgButton(Result, Ft, _('Huỷ'), '', bkLight, S(24), @Result.CancelClick);
  if Danger then
    b := DlgButton(Result, Ft, OkCap, OkIcon, bkWarn, 0, @Result.OkClick)
  else
    b := DlgButton(Result, Ft, OkCap, OkIcon, bkPrimary, 0, @Result.OkClick);
  b.Upper := True;
  b.FitWidth;
  b.Left := W - S(24) - b.Width;
  b.Tag := 1;
  Result.ActiveControl := b;
end;

function AskConfirm(AOwner: TComponent; const Title, Txt, OkCap, OkIcon: string; Danger: Boolean): Boolean;
var
  f: TAskDlg;
  hd: TTckHeader;
  ft: TPanel;
  l: TLabel;
  w: Integer;
begin
  w := S(560);
  f := MakeAsk(AOwner, Title, w, hd, ft, OkCap, OkIcon, Danger);
  try
    l := TLabel.Create(f);
    l.Parent := f;
    l.AutoSize := False;
    l.WordWrap := True;
    l.ShowAccelChar := False;
    l.Font.Color := ClrInk;
    l.Caption := Txt;
    l.SetBounds(S(24), hd.Height + S(18), w - S(48), WrapH(Txt, l.Font, w - S(48)) + S(4));
    f.ClientHeight := Min(Screen.WorkAreaHeight - S(80), l.Top + l.Height + S(20) + ft.Height);
    Result := f.ShowModal = mrOk;
  finally
    f.Free;
  end;
end;

function AskText(AOwner: TComponent; const Title, Prompt: string; var Value: string; Personal: Boolean): Boolean;
var
  f: TAskDlg;
  hd: TTckHeader;
  ft: TPanel;
  l: TLabel;
  e: TEdit;
  w: Integer;
begin
  w := S(520);
  f := MakeAsk(AOwner, Title, w, hd, ft, _('Lưu'), 'check', False);
  try
    l := TLabel.Create(f);
    l.Parent := f;
    l.AutoSize := False;
    l.WordWrap := True;
    l.ShowAccelChar := False;
    l.Font.Color := ClrText;
    l.Caption := Prompt;
    l.SetBounds(S(24), hd.Height + S(16), w - S(48), WrapH(Prompt, l.Font, w - S(48)) + S(2));
    e := TEdit.Create(f);
    e.Parent := f;
    e.Text := Value;
    if Personal then
      e.Font.Color := HexToColor(HexMy);
    e.SetBounds(S(24), l.Top + l.Height + S(8), w - S(48), S(30));
    f.ActiveControl := e;
    f.ClientHeight := e.Top + e.Height + S(24) + ft.Height;
    Result := f.ShowModal = mrOk;
    if Result then
      Value := Trim(e.Text);
  finally
    f.Free;
  end;
end;

end.
