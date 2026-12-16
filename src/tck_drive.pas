unit tck_drive;

{ TDriveTile – ô ổ đĩa phía trên thẻ Dọn dẹp: vẽ hình ổ đĩa (vỏ, khe, đèn), tên ổ, thanh dung lượng, dung lượng trống.
  Rê chuột vào: ô nổi lên, hiện số phần trăm đã dùng cỡ lớn + gợi ý chi tiết. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, Math;

type
  TDriveTile = class(TCustomControl)
  private
    FName, FFree: string;
    FTotal, FFreeB: Int64;
    FPct: Double;
    FWarn: Integer;
    FHot: Boolean;
    procedure DrawDrive(Cv: TCanvas; X, Y, W, H: Integer);
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
  public
    Path: string;   // thư mục gốc ổ (VD "C:\\", "/") – mở trong tFolderAudit
    constructor Create(AOwner: TComponent); override;
    { ADrive = "C:" hoặc "/home"; AWarn = phần trăm đã dùng bắt đầu cảnh báo (đỏ) }
    procedure SetData(const ADrive: string; ATotal, AFree: Int64; AWarn: Integer);
    property Hot: Boolean read FHot;
  end;

implementation

uses
  tck_ui, tck_i18n, tck_sys;

constructor TDriveTile.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  DoubleBuffered := True;
  ShowHint := True;
  FWarn := 90;
  Height := S(56);
end;

procedure TDriveTile.SetData(const ADrive: string; ATotal, AFree: Int64; AWarn: Integer);
begin
  FName := ADrive;
  FTotal := ATotal;
  FFreeB := AFree;
  FWarn := AWarn;
  FPct := EnsureRange(100 - AFree * 100 / Max(1, ATotal), 0, 100);
  FFree := Format(_('trống %s / %s'), [HumanBytes(AFree), HumanBytes(ATotal)]);
  Hint := Format(_('Ổ %s: đã dùng %d%% (%s) · trống %s · tổng %s'), [ADrive, Round(FPct), HumanBytes(ATotal - AFree),
    HumanBytes(AFree), HumanBytes(ATotal)]) + LineEnding + _('Bấm: xem dung lượng / sức khoẻ ổ bằng tFolderAudit');
  Invalidate;
end;

procedure TDriveTile.MouseEnter;
begin
  inherited MouseEnter;
  FHot := True;
  Invalidate;
end;

procedure TDriveTile.MouseLeave;
begin
  inherited MouseLeave;
  FHot := False;
  Invalidate;
end;

{ hình ổ đĩa nhìn chéo nhẹ: mặt trên sáng, mặt trước tối có khe + đèn trạng thái }
procedure TDriveTile.DrawDrive(Cv: TCanvas; X, Y, W, H: Integer);
var
  body, led: TColor;
  fh, r: Integer;
begin
  r := Max(3, S(5));
  fh := H * 2 div 5;   // mặt trước
  // bóng đổ
  Cv.Pen.Style := psClear;
  Cv.Brush.Style := bsSolid;
  Cv.Brush.Color := IfThen(FHot, HexToColor('#BFDBFE'), HexToColor('#E2E8F0'));
  Cv.RoundRect(X + S(2), Y + S(3), X + W + S(2), Y + H + S(3), r * 2, r * 2);
  // thân
  if FHot then
    body := HexToColor('#E0F2FE')
  else
    body := HexToColor('#F1F5F9');
  Cv.Pen.Style := psSolid;
  Cv.Pen.Width := 1;
  Cv.Pen.Color := IfThen(FHot, HexToColor('#60A5FA'), HexToColor('#94A3B8'));
  Cv.Brush.Color := body;
  Cv.RoundRect(X, Y, X + W, Y + H, r * 2, r * 2);
  // mặt trước
  Cv.Brush.Color := IfThen(FHot, HexToColor('#3B82F6'), HexToColor('#64748B'));
  Cv.RoundRect(X, Y + H - fh, X + W, Y + H, r * 2, r * 2);
  Cv.Pen.Style := psClear;
  Cv.FillRect(Rect(X + 1, Y + H - fh, X + W - 1, Y + H - fh + r));
  // khe thông gió
  Cv.Pen.Style := psSolid;
  Cv.Pen.Color := IfThen(FHot, HexToColor('#1D4ED8'), HexToColor('#475569'));
  Cv.Line(X + S(6), Y + H - fh div 2, X + W * 3 div 5, Y + H - fh div 2);
  // đèn: xanh lá bình thường, cam khi sắp đầy, đỏ khi vượt ngưỡng
  if FPct >= FWarn then
    led := HexToColor('#EF4444')
  else if FPct >= FWarn - 10 then
    led := HexToColor('#F59E0B')
  else
    led := HexToColor('#22C55E');
  Cv.Pen.Style := psClear;
  Cv.Brush.Color := led;
  Cv.Ellipse(X + W - S(11), Y + H - fh div 2 - S(3), X + W - S(5), Y + H - fh div 2 + S(3));
  // nhãn trên mặt trên
  Cv.Brush.Style := bsClear;
  Cv.Font.Name := UIFontHead;
  Cv.Font.Style := [fsBold];
  Cv.Font.Size := FS(9);
  Cv.Font.Color := IfThen(FHot, ClrPrimary, ClrInk);
  Cv.TextOut(X + (W - Cv.TextWidth(FName)) div 2, Y + (H - fh - Cv.TextHeight(FName)) div 2, FName);
end;

procedure TDriveTile.Paint;
var
  cv: TCanvas;
  dw, dh, x, y, bw, bh, fw: Integer;
  bar: TColor;
  pct: string;
begin
  cv := Canvas;
  cv.Brush.Style := bsSolid;
  cv.Brush.Color := Color;
  cv.FillRect(ClientRect);
  if FHot then
  begin
    cv.Brush.Color := HexToColor('#F0F9FF');
    cv.Pen.Color := HexToColor('#BAE6FD');
    cv.Pen.Style := psSolid;
    cv.RoundRect(0, 0, ClientWidth, ClientHeight, S(12), S(12));
  end;
  dh := ClientHeight - S(14);
  dw := Min(Round(dh * 1.45), ClientWidth div 3);
  DrawDrive(cv, S(6), (ClientHeight - dh) div 2 - S(1), dw, dh);
  x := S(6) + dw + S(12);
  bw := ClientWidth - x - S(10);
  if bw < S(30) then
    Exit;
  // số % đã dùng: luôn hiện nhỏ; rê chuột thì to, đậm
  pct := Format('%d%%', [Round(FPct)]);
  cv.Brush.Style := bsClear;
  cv.Font.Name := UIFontHead;
  cv.Font.Style := [fsBold];
  if FHot then
    cv.Font.Size := FS(13)
  else
    cv.Font.Size := FS(10);
  if FPct >= FWarn then
    cv.Font.Color := HexToColor('#DC2626')
  else
    cv.Font.Color := IfThen(FHot, ClrPrimary, ClrInk);
  y := S(4);
  cv.TextOut(x, y, pct);
  fw := cv.TextWidth(pct);
  cv.Font.Name := UIFontBody;
  cv.Font.Style := [];
  cv.Font.Size := FS(8);
  cv.Font.Color := ClrMuted;
  cv.TextOut(x + fw + S(6), y + (cv.TextHeight('0') div 3) + IfThen(FHot, S(4), 0), _('đã dùng'));
  // thanh
  bh := S(7);
  y := ClientHeight div 2 + S(2);
  if FPct >= FWarn then
    bar := HexToColor('#EF4444')
  else
    bar := HexToColor('#3D9BFF');
  cv.Pen.Style := psClear;
  cv.Brush.Style := bsSolid;
  cv.Brush.Color := HexToColor('#E2E8F0');
  cv.RoundRect(x, y, x + bw, y + bh, bh, bh);
  cv.Brush.Color := bar;
  if FPct > 0 then
    cv.RoundRect(x, y, x + Max(bh, Round(bw * FPct / 100)), y + bh, bh, bh);
  // trống / tổng
  cv.Brush.Style := bsClear;
  cv.Font.Color := ClrMuted;
  cv.TextOut(x, y + bh + S(2), FFree);
end;

end.
