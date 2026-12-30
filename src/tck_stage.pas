{ tCleanKit – "sân khấu" của thẻ Dọn dẹp: một màn hình máy tính lớn kể lại việc dọn bằng hình.
    ssIdle     màn hình nền xanh gọn gàng + nút tròn kiểu công trường QUÉT RÁC
    ssScanning tia quét chạy dọc màn hình, rác (giấy vụn, tệp TMP, cookie, hộp cache, khối model AI…) lần lượt hiện ra,
               nền xỉn dần theo dung lượng tìm thấy; nút thành DỪNG + vòng tiến độ
    ssMessy    màn hình bừa bộn, rác nhấp nhô; bảng TÌM THẤY x GB + nhóm; nút xanh DỌN NGAY · Chọn từng mục
    ssCleaning robot hút bụi đội mũ bảo hộ chạy từng hàng, hút rác vào, để lại vệt sạch; số GB đã giải phóng tăng dần
    ssSpotless nền sáng, lấp lánh, hoa giấy; SẠCH BONG! + số liệu thật · Hoàn tác · Quét lại
  Hình là SVG tự vẽ (assets/stage) dựng sẵn thành PNG (ST_*), thu phóng mượt một lần mỗi cỡ rồi vẽ có kênh alpha.
  Mọi con số là số thật từ tck_scan / tck_clean; hoạt cảnh chỉ minh hoạ. Tắt hoạt cảnh (Anim = False): vẽ khung tĩnh.
  Không gọi lõi – cửa sổ chính đẩy số liệu vào bằng Set…; sự kiện bấm nút: OnMain / OnDetails / OnUndo / OnRescan. }
unit tck_stage;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, StrUtils, Controls, Graphics, ExtCtrls, Forms;

type
  TStageState = (ssIdle, ssScanning, ssMessy, ssCleaning, ssSpotless);
  TStageHit = (shNone, shMain, shDetails, shUndo, shRescan, shKit, shUptime, shRam, shClip, shShortcut);

  { lục giác app tKit hai bên màn hình lớn (giới thiệu – bấm mở app / trang) }
  TStageKit = record
    Key: string;          // tài nguyên ST_KIT_<KEY> (logo assets/brand/apps/<key>.svg)
    Name, Tag: string;    // tên thật (chữ t đỏ), câu giới thiệu ngắn
    Right: Boolean;       // bên phải màn hình
    Installed: Boolean;   // có trên máy (chấm xanh – bấm mở app)
    R: TRect;             // vùng bấm (tính khi vẽ)
  end;
  TStageKitEvent = procedure(Sender: TObject; Index: Integer) of object;

  TStageGroup = record
    Id: string;           // mã nhóm quy tắc (đổi ngôn ngữ ngay: lấy lại tên theo mã)
    Name, Icon: string;
    Bytes: Int64;
  end;
  TStageGroups = array of TStageGroup;

  { số liệu của màn hình lớn – chụp trước khi dựng lại giao diện (đổi ngôn ngữ / cỡ chữ ngay) rồi nạp vào TStage mới.
    Không gồm khay, app tKit, dòng chờ (cửa sổ chính đặt lại theo ngôn ngữ mới) }
  TStageSnap = record
    State: TStageState;
    Pct: Double;
    Bytes, Files, Freed, Quar: Int64;
    Failed: Integer;
    Cur: string;
    Groups, DoneGroups: TStageGroups;
    CleanDone: Boolean;
  end;

const
  { lối tắt trên màn hình mẫu: biểu tượng màn hình nền (0..3) · thanh tác vụ (4..8) }
  SC_STORAGE = 0;
  SC_RECYCLE = 1;
  SC_APPDATA = 2;
  SC_SOFTWARE = 3;
  SC_CUSTOM = 4;
  SC_BROWSER = 5;
  SC_ZALO = 6;
  SC_AI = 7;
  SC_HISTORY = 8;

type

  TJunk = record
    Kind: Integer;
    X, Y: Double;          // tâm, tỉ lệ 0..1 trong màn hình
    Size: Double;          // tỉ lệ theo chiều cao màn hình
    Born: Double;          // thời điểm hiện (giây, theo FClock)
    GoneAt: Double;        // thời điểm bị hút (-1 = chưa)
    Phase: Double;
  end;

  TParticle = record
    X, Y, VX, VY: Double;  // px
    Life, Age: Double;
    Color: TColor;
    Kind: Integer;         // 0 hoa giấy · 1 bụi
  end;

  TStage = class(TCustomControl)
  private
    FState: TStageState;
    FAnim: Boolean;
    FTimer: TTimer;
    FClock, FStateAt, FLastTick: Double;
    FBuf: TBitmap;
    FCache: TStringList;
    FJunk: array of TJunk;
    FParts: array of TParticle;
    FSparkles: array of TPointF;
    FHot, FDown: TStageHit;
    FMainC: TPoint;
    FMainR: Integer;
    FPillH: Integer;       // chiều cao nút phụ – theo cỡ màn hình
    // vùng có chữ / bảng / nút (vẽ ở khung trước) – rác không được nằm dưới
    FBlocks: array of TRect;
    FBlockSig: Int64;
    FDetRect, FUndoRect, FRescanRect: TRect;
    FScr: TRect;           // vùng màn hình (px, trong control)
    FMon: TRect;           // hình màn hình đầy đủ
    FDust: Double;         // 0 sạch … 1 bừa bộn (màu nền)
    FRobot: Double;        // vị trí robot trên đường chạy 0..1
    FRobotPt: TPointF;
    FRng: Cardinal;
    // số liệu
    FPct: Double;
    FBytes, FFiles, FFreed, FQuar: Int64;
    FFailed: Integer;
    FCur, FInfo, FInfo2: string;
    FGroups: array of TStageGroup;
    FDoneGroups: array of TStageGroup;   // màn SẠCH BONG: đã dọn theo nhóm
    FCleanDone: Boolean;
    FDoneAt: Double;
    FKits: array of TStageKit;
    FHotKit, FDownKit: Integer;
    // khay thanh tác vụ: thời gian hoạt động · RAM
    FUpText, FUpShort, FUpHint, FRamText, FRamHint: string;
    FUpWarn, FRamWarn: Boolean;
    FUpRect, FRamRect: TRect;
    FClipHint: string;
    FClipWarn, FClipOn: Boolean;
    FClipRect: TRect;
    // lối tắt: biểu tượng màn hình nền + thanh tác vụ (SC_*)
    FScRect: array[0..8] of TRect;
    FHotSc, FDownSc: Integer;
    function ShortcutAt(X, Y: Integer): Integer;
    procedure DrawShortcut(Cv: TCanvas; Id: Integer; const Ico: string; L, T, Sz, Pad: Integer; Light: Boolean);
    procedure DrawTrayItem(Cv: TCanvas; var R: TRect; RightX, CY, Th: Integer; const Ico, Cap: string; Warn, Hot, Light: Boolean);
    function KitAt(X, Y: Integer): Integer;
    function KitSide: Integer;
    procedure DrawKits(Cv: TCanvas);
    function Rnd: Double;
    function Spr(const AName: string; W, H: Integer): TRasterImage;
    procedure DrawSpr(Cv: TCanvas; const AName: string; CX, CY, W, H: Integer);
    procedure Tick(Sender: TObject);
    procedure Layout;
    procedure SpawnJunk(N: Integer; Instant: Boolean);
    procedure FitJunk(Target: Integer; Instant: Boolean);
    function JunkTarget(Bytes: Int64): Integer;
    function RobotAt(P: Double): TPointF;
    procedure DrawWallpaper(Cv: TCanvas);
    procedure DrawDesktop(Cv: TCanvas);
    procedure DrawJunk(Cv: TCanvas);
    procedure DrawRobot(Cv: TCanvas);
    procedure DrawParticles(Cv: TCanvas);
    procedure DrawSparkles(Cv: TCanvas);
    procedure DrawOverlay(Cv: TCanvas);
    procedure DrawMainButton(Cv: TCanvas; const Kind, Cap: string; Ring: Double);
    procedure DrawPill(Cv: TCanvas; var R: TRect; CX, CY: Integer; const Cap, Ico: string; Hot, Light: Boolean);
    function PillW(Cv: TCanvas; const Cap: string): Integer;
    procedure Blk(L, T, R, B: Integer);
    function Blocked(const R: TRect): Boolean;
    procedure TextC(Cv: TCanvas; const T: string; CX, Y: Integer; Clr: TColor; Shadow: Boolean);
    function HitAt(X, Y: Integer): TStageHit;
    procedure SetAnim(V: Boolean);
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
  public
    OnMain, OnDetails, OnUndo, OnRescan: TNotifyEvent;
    OnKit: TStageKitEvent;
    OnUptime, OnRam, OnClip: TNotifyEvent;
    { bấm biểu tượng màn hình nền / thanh tác vụ – Index = SC_* }
    OnShortcut: TStageKitEvent;
    { biểu tượng Bảng tạm trên khay (chỉ biểu tượng; Hint = loại / cỡ, không bao giờ nội dung); Warn = đang bị giữ }
    procedure SetClip(const AHint: string; Warn: Boolean);
    { khay thanh tác vụ: thời gian hoạt động (bấm: khởi động lại) · RAM (bấm: Phần mềm › Đang chạy); Warn = tô vàng }
    procedure SetTray(const UpText, UpShort, UpHint: string; UpWarn: Boolean; const RamText, RamHint: string; RamWarn: Boolean);
    { app tKit hai bên màn hình (trái: Right = False) – rỗng thì không vẽ }
    procedure SetKits(const Kits: array of TStageKit);
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetState(S: TStageState);
    { thông tin dưới nút ở trạng thái chờ (lần dọn trước, tổng đã giải phóng) }
    procedure SetIdleInfo(const Line1, Line2: string);
    procedure SetScanProgress(Pct: Double; Bytes, Files: Int64; const Cur: string);
    procedure SetFound(Bytes, Files: Int64; const Groups: array of TStageGroup);
    procedure SetCleanProgress(Pct: Double; Freed: Int64; const Cur: string);
    procedure SetCleanDone(Freed, Files, Quarantined: Int64; Failed: Integer);
    { màn SẠCH BONG: đã dọn bao nhiêu theo từng nhóm (lớn trước, hiện tối đa 4) – gọi trước SetCleanDone }
    procedure SetDoneGroups(const Groups: array of TStageGroup);
    { chụp / nạp số liệu (dựng lại giao diện): nạp thì vào thẳng trạng thái cũ, không chạy lại hoạt cảnh đầu }
    function Snapshot: TStageSnap;
    procedure RestoreSnap(const Sn: TStageSnap);
    property State: TStageState read FState;
    property Anim: Boolean read FAnim write SetAnim;
  end;

implementation

uses
  IntfGraphics, LazCanvas, FPCanvas, FPImage, GraphType, tck_ui, tck_brand, tck_i18n, tck_sys, tck_assets;

const
  { rác = biểu tượng tệp thật (tệp tạm, nhật ký, bản ghi lỗi, tệp nén, model AI, video, bộ cài, bộ nhớ đệm, ảnh trùng, giấy vụn) }
  JUNK_KINDS: array[0..9] of string = ('j_tmp', 'j_log', 'j_dump', 'j_zip', 'j_model', 'j_video', 'j_package',
    'j_cache', 'j_photos', 'j_crumple');   {noi18n}
  // vùng màn hình trong ảnh monitor (hệ toạ độ 1000 × 720)
  MON_W = 1000;
  MON_H = 720;
  SCR_L = 40;
  SCR_T = 40;
  SCR_R = 960;
  SCR_B = 580;
  ROBOT_ROWS = 4;
  CONFETTI: array[0..5] of string = ('#F87171', '#FDE047', '#3D9BFF', '#22C55E', '#F97316', '#A78BFA');   {noi18n}

type
  TSprite = class
    Src: TPortableNetworkGraphic;
    Scaled: TStringList;   // "WxH" → TBitmap
    destructor Destroy; override;
  end;

destructor TSprite.Destroy;
var
  i: Integer;
begin
  if Scaled <> nil then
    for i := 0 to Scaled.Count - 1 do
      Scaled.Objects[i].Free;
  Scaled.Free;
  Src.Free;
  inherited Destroy;
end;

function MkPt(AX, AY: Double): TPointF;
begin
  Result.X := AX;
  Result.Y := AY;
end;

function Lerp(A, B, T: Double): Double; inline;
begin
  Result := A + (B - A) * T;
end;

function MixColor(A, B: TColor; T: Double): TColor;
var
  ca, cb: LongInt;
begin
  T := EnsureRange(T, 0, 1);
  ca := ColorToRGB(A);
  cb := ColorToRGB(B);
  Result := RGBToColor(Round(Lerp(Red(ca), Red(cb), T)), Round(Lerp(Green(ca), Green(cb), T)),
    Round(Lerp(Blue(ca), Blue(cb), T)));
end;

function EaseOut(T: Double): Double; inline;
begin
  T := EnsureRange(T, 0, 1);
  Result := 1 - (1 - T) * (1 - T) * (1 - T);
end;

{ bật ra hơi quá cỡ rồi về đúng cỡ }
function EaseBack(T: Double): Double;
const
  C1 = 1.70158;
  C3 = C1 + 1;
begin
  T := EnsureRange(T, 0, 1);
  Result := 1 + C3 * Power(T - 1, 3) + C1 * Power(T - 1, 2);
end;

{ LCL vẽ GradientFill bằng từng đường Pen: Pen.Style = psClear (để lại từ lần vẽ trước) làm Windows không vẽ gì
  → khung cũ còn nguyên trong bộ đệm (bóng ma khi mở / phóng to). Luôn đặt lại bút trước khi tô. }
procedure Grad(Cv: TCanvas; const R: TRect; A, B: TColor; Dir: TGradientDirection);
begin
  Cv.Pen.Style := psSolid;
  Cv.Pen.Width := 1;
  Cv.Pen.Mode := pmCopy;
  Cv.GradientFill(R, A, B, Dir);
end;

{ ---------- TStage ---------- }

constructor TStage.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  FHotKit := -1;
  FHotSc := -1;
  FDownSc := -1;
  FDownKit := -1;
  FBuf := TBitmap.Create;
  // 24 bit = đục hẳn: bản 32 bit trên Windows bị LCL coi là có alpha sau khi vẽ sprite PNG → nền gradient
  // (alpha 0) trong suốt, khung cũ lúc phóng to / thu nhỏ hiện chồng lên (bóng ma)
  FBuf.PixelFormat := pf24bit;
  FCache := TStringList.Create;
  FCache.OwnsObjects := True;
  FCache.Sorted := True;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 33;
  FTimer.OnTimer := @Tick;
  FTimer.Enabled := False;
  FAnim := True;
  FRng := 20261215;
  FLastTick := Now * 86400;
  SetState(ssIdle);
end;

destructor TStage.Destroy;
begin
  FTimer.Enabled := False;
  FCache.Free;
  FBuf.Free;
  inherited Destroy;
end;

function TStage.Rnd: Double;
begin
  // xorshift – cố định theo hạt giống để ảnh chụp lặp lại được
  FRng := FRng xor (FRng shl 13);
  FRng := FRng xor (FRng shr 17);
  FRng := FRng xor (FRng shl 5);
  Result := (FRng mod 100000) / 100000;
end;

procedure TStage.SetAnim(V: Boolean);
begin
  FAnim := V;
  FTimer.Enabled := V and (FState <> ssIdle);
  Invalidate;
end;

function TStage.Spr(const AName: string; W, H: Integer): TRasterImage;
var
  k, j: Integer;
  sp: TSprite;
  rs: TStream;
  src, dst: TLazIntfImage;
  desc: TRawImageDescription;
  cv: TLazCanvas;
  ip: TMitchelInterpolation;
  key: string;
begin
  Result := nil;
  if (W < 2) or (H < 2) then
    Exit;
  k := FCache.IndexOf(AName);
  if k < 0 then
  begin
    sp := TSprite.Create;
    sp.Scaled := TStringList.Create;
    rs := ResStream('ST_' + UpperCase(AName));
    if rs <> nil then
      try
        sp.Src := TPortableNetworkGraphic.Create;
        try
          sp.Src.LoadFromStream(rs);
        except
          FreeAndNil(sp.Src);
        end;
      finally
        rs.Free;
      end;
    FCache.AddObject(AName, sp);
  end
  else
    sp := TSprite(FCache.Objects[k]);
  if sp.Src = nil then
    Exit;
  key := IntToStr(W) + 'x' + IntToStr(H);
  j := sp.Scaled.IndexOf(key);
  if j >= 0 then
    Exit(TRasterImage(sp.Scaled.Objects[j]));
  if sp.Scaled.Count > 40 then
  begin
    for j := 0 to sp.Scaled.Count - 1 do
      sp.Scaled.Objects[j].Free;
    sp.Scaled.Clear;
  end;
  Result := TPortableNetworkGraphic.Create;   // ảnh có kênh alpha – Canvas.Draw tự trộn (như biểu tượng Lucide)
  src := sp.Src.CreateIntfImage;
  dst := TLazIntfImage.Create(0, 0, [riqfRGB, riqfAlpha]);
  try
    desc.Init_BPP32_B8G8R8A8_BIO_TTB(W, H);   // 32 bit có kênh alpha (GetDescriptionFromDevice trên gtk2 bỏ alpha)
    dst.DataDescription := desc;
    dst.FillPixels(colTransparent);
    cv := TLazCanvas.Create(dst);
    ip := TMitchelInterpolation.Create;
    try
      cv.Interpolation := ip;
      cv.StretchDraw(0, 0, W, H, src);
    finally
      cv.Free;
      ip.Free;
    end;
    Result.LoadFromIntfImage(dst);
  finally
    src.Free;
    dst.Free;
  end;
  sp.Scaled.AddObject(key, Result);
end;

procedure TStage.DrawSpr(Cv: TCanvas; const AName: string; CX, CY, W, H: Integer);
var
  b: TRasterImage;
begin
  b := Spr(AName, W, H);
  if b <> nil then
    Cv.Draw(CX - W div 2, CY - H div 2, b);
end;

{ bề rộng dành cho mỗi bên (lục giác app) – 0 nếu cửa sổ hẹp quá, không vẽ }
function TStage.KitSide: Integer;
begin
  Result := 0;
  if Length(FKits) = 0 then
    Exit;
  Result := S(150);
  if ClientWidth - 2 * Result < S(560) then
    Result := 0;
end;

procedure TStage.SetKits(const Kits: array of TStageKit);
var
  i: Integer;
begin
  SetLength(FKits, Length(Kits));
  for i := 0 to High(Kits) do
    FKits[i] := Kits[i];
  Layout;
  Invalidate;
end;

procedure TStage.Layout;
var
  aw, ah, mw, mh: Integer;
begin
  aw := ClientWidth - S(32) - 2 * KitSide;
  ah := ClientHeight - S(24);
  mw := aw;
  mh := Round(mw * MON_H / MON_W);
  if mh > ah then
  begin
    mh := ah;
    mw := Round(mh * MON_W / MON_H);
  end;
  mw := Max(mw, 200);
  mh := Max(mh, 144);
  FMon := Rect((ClientWidth - mw) div 2, S(12) + (ah - mh) div 2, 0, 0);
  FMon.Right := FMon.Left + mw;
  FMon.Bottom := FMon.Top + mh;
  FScr := Rect(FMon.Left + Round(mw * SCR_L / MON_W), FMon.Top + Round(mh * SCR_T / MON_H),
    FMon.Left + Round(mw * SCR_R / MON_W), FMon.Top + Round(mh * SCR_B / MON_H));
end;

procedure TStage.Resize;
begin
  inherited Resize;
  Layout;
  Invalidate;
end;

function TStage.JunkTarget(Bytes: Int64): Integer;
begin
  // 1 MB → ~1 món · 100 MB → ~6 · 1 GB → ~9 · 10 GB+ → 12 (thang log – vừa đủ thấy "bừa", không rối mắt)
  if Bytes <= 0 then
    Exit(0);
  Result := EnsureRange(Round(Ln(Bytes / 1048576 + 1) * 1.3), 1, 12);
end;

procedure TStage.SpawnJunk(N: Integer; Instant: Boolean);
var
  i, k, tries: Integer;
  j: TJunk;
  ok: Boolean;
  dx, dy: Double;
  base: Integer;
begin
  // xoay vòng các loại – đủ đa dạng, không lặp toàn tệp tạm
  base := Length(FJunk) + Trunc(Rnd * Length(JUNK_KINDS));
  for i := 1 to N do
  begin
    j := Default(TJunk);
    j.Kind := (base + i) mod Length(JUNK_KINDS);
    j.Size := 0.14 + Rnd * 0.04;
    // rải đều, tránh chồng khít: thử vài chỗ, lấy chỗ đầu tiên đủ xa
    tries := 0;
    repeat
      // chỉ hai cột bên trái / phải – giữa là số liệu, nút lớn, nút phụ, chữ
      if Odd(Length(FJunk)) then
        j.X := 0.13 + Rnd * 0.09
      else
        j.X := 0.80 + Rnd * 0.10;
      j.Y := 0.13 + Rnd * 0.68;
      ok := True;
      if ok then
      for k := 0 to High(FJunk) do
      begin
        dx := FJunk[k].X - j.X;
        dy := (FJunk[k].Y - j.Y) * 0.6;
        if dx * dx + dy * dy < 0.009 then
        begin
          ok := False;
          Break;
        end;
      end;
      Inc(tries);
    until ok or (tries > 40);
    j.Phase := Rnd * 6.28;
    if Instant then
      j.Born := FClock - 10
    else
      j.Born := FClock + (i - 1) * 0.12;
    j.GoneAt := -1;
    SetLength(FJunk, Length(FJunk) + 1);
    FJunk[High(FJunk)] := j;
  end;
end;

procedure TStage.FitJunk(Target: Integer; Instant: Boolean);
begin
  if Target > Length(FJunk) then
    SpawnJunk(Target - Length(FJunk), Instant);
end;

procedure TStage.SetState(S: TStageState);
var
  i: Integer;
begin
  FState := S;
  FStateAt := FClock;
  FHot := shNone;
  case S of
    ssIdle:
      begin
        FJunk := nil;
        FParts := nil;
        FDust := 0;
        FBytes := 0;
        FPct := 0;
      end;
    ssScanning:
      begin
        FJunk := nil;
        FParts := nil;
        FRng := 20261215;
        FPct := 0;
        FBytes := 0;
        FFiles := 0;
        FCur := '';
      end;
    ssCleaning:
      begin
        FCleanDone := False;
        FFreed := 0;
        FRobot := 0;
        FPct := 0;
        FRobotPt := RobotAt(0);
      end;
    ssSpotless:
      begin
        FJunk := nil;
        FDust := 0;
        FParts := nil;
        SetLength(FSparkles, 9);
        for i := 0 to High(FSparkles) do
          FSparkles[i] := MkPt(0.08 + Rnd * 0.84, 0.10 + Rnd * 0.62);
        if FAnim then
          for i := 0 to 90 do
          begin
            SetLength(FParts, Length(FParts) + 1);
            with FParts[High(FParts)] do
            begin
              X := FScr.Left + Rnd * FScr.Width;
              Y := FScr.Top - Rnd * FScr.Height * 0.8;
              VX := (Rnd - 0.5) * 60;
              VY := 90 + Rnd * 120;
              Life := 4 + Rnd * 2;
              Age := 0;
              Color := HexToColor(CONFETTI[i mod Length(CONFETTI)]);
              Kind := 0;
            end;
          end;
      end;
  end;
  FTimer.Enabled := FAnim and (S <> ssIdle);
  Invalidate;
end;

function TStage.Snapshot: TStageSnap;
var
  i: Integer;
begin
  Result := Default(TStageSnap);
  Result.State := FState;
  Result.Pct := FPct;
  Result.Bytes := FBytes;
  Result.Files := FFiles;
  Result.Freed := FFreed;
  Result.Quar := FQuar;
  Result.Failed := FFailed;
  Result.Cur := FCur;
  Result.CleanDone := FCleanDone;
  SetLength(Result.Groups, Length(FGroups));
  for i := 0 to High(FGroups) do
    Result.Groups[i] := FGroups[i];
  SetLength(Result.DoneGroups, Length(FDoneGroups));
  for i := 0 to High(FDoneGroups) do
    Result.DoneGroups[i] := FDoneGroups[i];
end;

procedure TStage.RestoreSnap(const Sn: TStageSnap);
var
  st: TStageState;
begin
  st := Sn.State;
  // đang dọn mà robot đã xong (chờ hết hoạt cảnh) → vào thẳng SẠCH BONG
  if (st = ssCleaning) and Sn.CleanDone then
    st := ssSpotless;
  SetFound(Sn.Bytes, Sn.Files, Sn.Groups);
  SetDoneGroups(Sn.DoneGroups);
  SetState(st);
  case st of
    ssScanning:
      SetScanProgress(Sn.Pct, Sn.Bytes, Sn.Files, Sn.Cur);
    ssMessy:
      SetFound(Sn.Bytes, Sn.Files, Sn.Groups);
    ssCleaning:
      begin
        SetFound(Sn.Bytes, Sn.Files, Sn.Groups);
        SetCleanProgress(Sn.Pct, Sn.Freed, Sn.Cur);
        FRobot := Sn.Pct;
        FRobotPt := RobotAt(FRobot);
      end;
    ssSpotless:
      begin
        FFreed := Sn.Freed;
        FFiles := Sn.Files;
        FQuar := Sn.Quar;
        FFailed := Sn.Failed;
        FCleanDone := True;
        FPct := 1;
        FDoneAt := FClock;
        FParts := nil;   // không bắn lại hoa giấy
      end;
  end;
  Invalidate;
end;

procedure TStage.SetIdleInfo(const Line1, Line2: string);
begin
  FInfo := Line1;
  FInfo2 := Line2;
  Invalidate;
end;

procedure TStage.SetScanProgress(Pct: Double; Bytes, Files: Int64; const Cur: string);
begin
  FPct := Pct;
  FBytes := Bytes;
  FFiles := Files;
  FCur := Cur;
  FitJunk(JunkTarget(Bytes), not FAnim);
  FDust := EnsureRange(Length(FJunk) / 10, 0, 1);
  if not FAnim then
    Invalidate;
end;

procedure TStage.SetFound(Bytes, Files: Int64; const Groups: array of TStageGroup);
var
  i: Integer;
begin
  FBytes := Bytes;
  FFiles := Files;
  SetLength(FGroups, Length(Groups));
  for i := 0 to High(Groups) do
    FGroups[i] := Groups[i];
  FitJunk(JunkTarget(Bytes), True);
  if Bytes <= 0 then
    FJunk := nil;
  FDust := EnsureRange(Length(FJunk) / 10, 0, 1);
  Invalidate;
end;

procedure TStage.SetCleanProgress(Pct: Double; Freed: Int64; const Cur: string);
begin
  FPct := EnsureRange(Pct, 0, 1);
  FFreed := Freed;
  FCur := Cur;
  if not FAnim then
    Invalidate;
end;

procedure TStage.SetDoneGroups(const Groups: array of TStageGroup);
var
  i: Integer;
begin
  SetLength(FDoneGroups, Length(Groups));
  for i := 0 to High(Groups) do
    FDoneGroups[i] := Groups[i];
  Invalidate;
end;

procedure TStage.SetCleanDone(Freed, Files, Quarantined: Int64; Failed: Integer);
begin
  FFreed := Freed;
  FFiles := Files;
  FQuar := Quarantined;
  FFailed := Failed;
  FCleanDone := True;
  FPct := 1;
  FDoneAt := FClock;
  if not FAnim then
    SetState(ssSpotless);
end;

{ đường chạy của robot: từng hàng trái → phải → phải → trái (kiểu robot hút bụi thật), đi từ trên xuống }
function TStage.RobotAt(P: Double): TPointF;
var
  row: Integer;
  f, y0, y1: Double;
begin
  P := EnsureRange(P, 0, 1);
  row := Min(ROBOT_ROWS - 1, Trunc(P * ROBOT_ROWS));
  f := P * ROBOT_ROWS - row;
  y0 := 0.16 + row * (0.66 / (ROBOT_ROWS - 1));
  y1 := y0;
  if row < ROBOT_ROWS - 1 then
    y1 := 0.16 + (row + 1) * (0.66 / (ROBOT_ROWS - 1));
  // 85% quãng đi ngang, 15% cuối chuyển hàng
  if f < 0.85 then
  begin
    f := f / 0.85;
    if Odd(row) then
      f := 1 - f;
    Result.X := 0.08 + f * 0.84;
    Result.Y := y0;
  end
  else
  begin
    f := (f - 0.85) / 0.15;
    if Odd(row) then
      Result.X := 0.08
    else
      Result.X := 0.92;
    Result.Y := Lerp(y0, y1, f);
  end;
end;

procedure TStage.Tick(Sender: TObject);
var
  now_, dt, target, d: Double;
  i: Integer;
  sw, sh: Integer;
begin
  now_ := Now * 86400;
  dt := EnsureRange(now_ - FLastTick, 0, 0.1);
  FLastTick := now_;
  FClock := FClock + dt;
  sw := FScr.Width;
  sh := FScr.Height;
  case FState of
    ssCleaning:
      begin
        // robot đi theo tiến độ thật nhưng không nhanh hơn ~4,5 giây cho cả màn hình (để kịp nhìn)
        target := Min(FPct, (FClock - FStateAt) / 4.5);
        if FCleanDone then
          target := Min(1, (FClock - FStateAt) / 4.5);
        if target > FRobot then
          FRobot := Min(target, FRobot + dt * 0.45);
        FRobotPt := RobotAt(FRobot);
        for i := 0 to High(FJunk) do
          if FJunk[i].GoneAt < 0 then
          begin
            d := Sqr((FJunk[i].X - FRobotPt.X) * sw) + Sqr((FJunk[i].Y - FRobotPt.Y) * sh);
            if d < Sqr(sh * 0.17) then
            begin
              FJunk[i].GoneAt := FClock;
              // bụi bay khi hút
              SetLength(FParts, Length(FParts) + 1);
              with FParts[High(FParts)] do
              begin
                X := FScr.Left + FJunk[i].X * sw;
                Y := FScr.Top + FJunk[i].Y * sh;
                VX := (Rnd - 0.5) * 40;
                VY := -20 - Rnd * 30;
                Life := 0.7;
                Age := 0;
                Kind := 1;
              end;
            end;
          end;
        FDust := 0;
        for i := 0 to High(FJunk) do
          if FJunk[i].GoneAt < 0 then
            FDust := FDust + 1;
        FDust := EnsureRange(FDust / 10, 0, 1);
        if FCleanDone and (FRobot >= 0.999) and (FClock - FDoneAt > 0.3) then
        begin
          SetState(ssSpotless);
          Exit;
        end;
      end;
  end;
  for i := High(FParts) downto 0 do
  begin
    FParts[i].Age := FParts[i].Age + dt;
    FParts[i].X := FParts[i].X + FParts[i].VX * dt;
    FParts[i].Y := FParts[i].Y + FParts[i].VY * dt;
    if FParts[i].Kind = 0 then
      FParts[i].VX := FParts[i].VX + Sin(FClock * 3 + i) * 8 * dt;
    if (FParts[i].Age > FParts[i].Life) or (FParts[i].Y > FScr.Bottom) then
    begin
      FParts[i] := FParts[High(FParts)];
      SetLength(FParts, Length(FParts) - 1);
    end;
  end;
  // chỉ còn rác nhấp nhô nhẹ (bừa bộn / sạch bong, hết pháo giấy): 10 hình/giây là đủ mượt – đỡ tốn CPU / pin khi ngồi xem kết quả
  if (FState in [ssMessy, ssSpotless]) and (Length(FParts) = 0) then
    FTimer.Interval := 100
  else
    FTimer.Interval := 33;
  Invalidate;
end;

{ ---------- vẽ ---------- }

procedure TStage.DrawWallpaper(Cv: TCanvas);
var
  cTop, cBot, t1, t2: TColor;
  r: TRect;
  i, y, sy: Integer;
begin
  // nền xanh gọn gàng → xỉn nâu xám khi bừa → sáng trong khi sạch bong
  case FState of
    ssSpotless:
      begin
        cTop := HexToColor('#38BDF8');
        cBot := HexToColor('#E0F2FE');
      end;
  else
    cTop := MixColor(HexToColor('#1E40AF'), HexToColor('#57534E'), FDust);
    cBot := MixColor(HexToColor('#0B1E4A'), HexToColor('#292524'), FDust);
  end;
  r := FScr;
  Grad(Cv, r, cTop, cBot, Graphics.gdVertical);
  // vệt sạch sau robot: các hàng đã đi qua sáng hơn
  if FState = ssCleaning then
  begin
    t1 := MixColor(HexToColor('#38BDF8'), cTop, 0.35);
    t2 := HexToColor('#E0F2FE');
    sy := Round(FScr.Height * 0.66 / (ROBOT_ROWS - 1));
    for i := 0 to ROBOT_ROWS - 1 do
    begin
      y := FScr.Top + Round(FScr.Height * (0.16 + i * 0.66 / (ROBOT_ROWS - 1)));
      if FRobot * ROBOT_ROWS >= i + 0.85 then
        Grad(Cv, Rect(FScr.Left, Max(FScr.Top, y - sy div 2), FScr.Right, Min(FScr.Bottom, y + sy div 2 + 1)),
          t1, MixColor(t1, t2, 0.4), Graphics.gdVertical)
      else if FRobot * ROBOT_ROWS > i then
      begin
        // hàng đang đi: phần đã qua
        if Odd(i) then
          Grad(Cv, Rect(FScr.Left + Round(FRobotPt.X * FScr.Width), Max(FScr.Top, y - sy div 2), FScr.Right,
            Min(FScr.Bottom, y + sy div 2 + 1)), t1, MixColor(t1, t2, 0.4), Graphics.gdVertical)
        else
          Grad(Cv, Rect(FScr.Left, Max(FScr.Top, y - sy div 2), FScr.Left + Round(FRobotPt.X * FScr.Width),
            Min(FScr.Bottom, y + sy div 2 + 1)), t1, MixColor(t1, t2, 0.4), Graphics.gdVertical);
      end;
    end;
  end;
end;

{ thanh tác vụ + biểu tượng trên màn hình nền – cho ra dáng màn hình máy tính thật }
procedure TStage.DrawDesktop(Cv: TCanvas);
var
  th, ip, x, y, i, iconsEnd: Integer;
  bar: TColor;
  light: Boolean;
  function TrayW(const Cap: string): Integer;
  begin
    Cv.Font.Name := UIFontHead;
    Cv.Font.Size := Max(7, th div 3);
    Cv.Font.Style := [fsBold];
    Result := S(8) + Min(S(16), th - 8) + S(6) + Cv.TextWidth(Cap) + S(10);
  end;
const
  DESK: array[0..3] of string = ('hard-drive', 'trash-2', 'folder-open', 'package');   {noi18n}
  TASK: array[0..3] of string = ('globe', 'message-circle', 'terminal', 'history');   {noi18n}
begin
  for i := 0 to High(FScRect) do
    FScRect[i] := Rect(0, 0, 0, 0);
  light := FState = ssSpotless;
  th := Max(S(22), FScr.Height div 14);
  if light then
    bar := HexToColor('#F8FAFC')
  else
    bar := MixColor(HexToColor('#0F172A'), HexToColor('#1C1917'), FDust);
  Cv.Brush.Style := bsSolid;
  Cv.Brush.Color := bar;
  Cv.Pen.Style := psClear;
  Cv.FillRect(Rect(FScr.Left, FScr.Bottom - th, FScr.Right, FScr.Bottom));
  ip := Min(S(18), th - 6);
  x := FScr.Left + th div 2;
  // nút "bắt đầu" (Dọn tuỳ chọn) + ứng dụng ghim trên thanh tác vụ – đều là lối tắt
  DrawShortcut(Cv, SC_CUSTOM, 'sparkles', x - ip div 2, FScr.Bottom - th div 2 - ip div 2, ip, (th - ip) div 2, light);   {noi18n}
  Inc(x, th + S(6));
  for i := 0 to High(TASK) do
  begin
    DrawShortcut(Cv, SC_BROWSER + i, TASK[i], x - ip div 2, FScr.Bottom - th div 2 - ip div 2, ip, (th - ip) div 2, light);
    Inc(x, th);
  end;
  iconsEnd := x;
  Cv.Font.Name := UIFontHead;
  Cv.Font.Size := Max(7, th div 3);
  Cv.Font.Style := [];
  Cv.Font.Color := IfThen(light, ClrText, clWhite);
  Cv.Brush.Style := bsClear;
  x := FScr.Right - Cv.TextWidth('00:00') - th div 2;
  Cv.TextOut(x, FScr.Bottom - th div 2 - Cv.TextHeight('0') div 2, FormatDateTime('hh:nn', Now));   {noi18n}
  // khay: RAM · thời gian hoạt động (phải → trái)
  FRamRect := Rect(0, 0, 0, 0);
  FUpRect := Rect(0, 0, 0, 0);
  if (FRamText <> '') and (x - TrayW(FRamText) > iconsEnd + S(8)) then
  begin
    DrawTrayItem(Cv, FRamRect, x - th div 2, FScr.Bottom - th div 2, th, 'memory-stick', FRamText, FRamWarn, FHot = shRam, light);   {noi18n}
    x := FRamRect.Left;
  end;
  FClipRect := Rect(0, 0, 0, 0);
  if FClipOn and (x - TrayW('') > iconsEnd + S(8)) then
  begin
    DrawTrayItem(Cv, FClipRect, x - S(2), FScr.Bottom - th div 2, th, 'clipboard', '', FClipWarn, FHot = shClip, light);   {noi18n}
    x := FClipRect.Left;
  end;
  if (FUpText <> '') and (x - S(4) - TrayW(FUpText) > iconsEnd + S(8)) then
    DrawTrayItem(Cv, FUpRect, x - S(4), FScr.Bottom - th div 2, th, 'clock', FUpText, FUpWarn, FHot = shUptime, light)   {noi18n}
  else if (FUpShort <> '') and (x - S(4) - TrayW(FUpShort) > iconsEnd + S(8)) then
    DrawTrayItem(Cv, FUpRect, x - S(4), FScr.Bottom - th div 2, th, 'clock', FUpShort, FUpWarn, FHot = shUptime, light);   {noi18n}
  // biểu tượng màn hình nền (cột trái)
  if FScr.Height < S(220) then
    Exit;
  y := FScr.Top + S(12);
  for i := 0 to High(DESK) do
  begin
    DrawShortcut(Cv, SC_STORAGE + i, DESK[i], FScr.Left + S(16), y, S(24), S(7), light);
    Inc(y, S(44));
  end;
end;

{ một lối tắt: nền sáng khi rê chuột, ghi vùng bấm }
procedure TStage.DrawShortcut(Cv: TCanvas; Id: Integer; const Ico: string; L, T, Sz, Pad: Integer; Light: Boolean);
var
  r: TRect;
begin
  r := Rect(L - Pad, T - Pad, L + Sz + Pad, T + Sz + Pad);
  FScRect[Id] := r;
  if Id = FHotSc then
  begin
    Cv.Brush.Style := bsSolid;
    Cv.Brush.Color := IfThen(Light, HexToColor('#CBD5E1'), HexToColor('#475569'));
    Cv.Pen.Style := psClear;
    Cv.RoundRect(r, S(8), S(8));
    Cv.Pen.Style := psSolid;
  end;
  if (Id = SC_CUSTOM) and not Light then
    DrawIcon(Cv, Ico, 'W', L, T, Sz)
  else if Id = SC_CUSTOM then
    DrawIcon(Cv, Ico, 'B', L, T, Sz)
  else
    DrawIcon(Cv, Ico, IfThen(Light, 'D', 'W')[1], L, T, Sz);
end;

function TStage.ShortcutAt(X, Y: Integer): Integer;
var
  i: Integer;
begin
  Result := -1;
  for i := 0 to High(FScRect) do
    if PtInRect(FScRect[i], Point(X, Y)) then
      Exit(i);
end;

function ShortcutHint(Id: Integer): string;
begin
  case Id of
    SC_STORAGE: Result := _('Dung lượng – chuyển dữ liệu sang ổ khác, nén, thu gọn ổ ảo');
    SC_RECYCLE: Result := _('Thùng rác – xem dung lượng và dọn');
    SC_APPDATA: Result := _('Dữ liệu ứng dụng – ứng dụng nào chiếm chỗ, Zalo');
    SC_SOFTWARE: Result := _('Phần mềm – đã cài đặt, khởi động cùng máy, đang chạy');
    SC_CUSTOM: Result := _('Dọn tuỳ chọn – chọn từng mục để dọn');
    SC_BROWSER: Result := _('Bộ nhớ đệm trình duyệt');
    SC_ZALO: Result := _('Zalo – dung lượng, tài khoản, chuyển sang ổ khác');
    SC_AI: Result := _('AI & Lập trình – model AI, bộ nhớ đệm lập trình, dự án ít dùng');
    SC_HISTORY: Result := _('Lịch sử & cách ly – hoàn tác lần dọn');
  else
    Result := '';
  end;
end;

procedure TStage.DrawTrayItem(Cv: TCanvas; var R: TRect; RightX, CY, Th: Integer; const Ico, Cap: string;
  Warn, Hot, Light: Boolean);
var
  ip, tw, w: Integer;
  clr: TColor;
  key: Char;
begin
  ip := Min(S(16), Th - 8);
  Cv.Font.Name := UIFontHead;
  Cv.Font.Size := Max(7, Th div 3);
  Cv.Font.Style := [];
  tw := Cv.TextWidth(Cap);
  if Cap = '' then
    w := S(8) + ip + S(8)
  else
    w := S(8) + ip + S(6) + tw + S(10);
  R := Rect(RightX - w, CY - Th div 2 + 3, RightX, CY + Th div 2 - 3);
  if Hot then
  begin
    Cv.Brush.Style := bsSolid;
    Cv.Brush.Color := IfThen(Light, HexToColor('#E2E8F0'), HexToColor('#334155'));
    Cv.Pen.Style := psClear;
    Cv.RoundRect(R, S(8), S(8));
  end;
  if Warn then
  begin
    clr := IfThen(Light, HexToColor('#B45309'), HexToColor('#FBBF24'));
    key := 'G';
  end
  else
  begin
    clr := IfThen(Light, ClrText, clWhite);
    key := IfThen(Light, 'D', 'W')[1];
  end;
  DrawIcon(Cv, Ico, key, R.Left + S(8), CY - ip div 2, ip);
  Cv.Brush.Style := bsClear;
  Cv.Font.Color := clr;
  if Warn then
    Cv.Font.Style := [fsBold];
  Cv.TextOut(R.Left + S(8) + ip + S(6), CY - Cv.TextHeight('0') div 2, Cap);
  Cv.Font.Style := [];
  Cv.Brush.Style := bsSolid;
end;

procedure TStage.SetClip(const AHint: string; Warn: Boolean);
begin
  if FClipOn and (AHint = FClipHint) and (Warn = FClipWarn) then
    Exit;
  FClipOn := True;
  FClipHint := AHint;
  FClipWarn := Warn;
  Invalidate;
end;

procedure TStage.SetTray(const UpText, UpShort, UpHint: string; UpWarn: Boolean; const RamText, RamHint: string; RamWarn: Boolean);
begin
  if (UpText = FUpText) and (RamText = FRamText) and (UpWarn = FUpWarn) and (RamWarn = FRamWarn) and
    (UpHint = FUpHint) and (RamHint = FRamHint) then
    Exit;
  FUpText := UpText;
  FUpShort := UpShort;
  FUpHint := UpHint;
  FUpWarn := UpWarn;
  FRamText := RamText;
  FRamHint := RamHint;
  FRamWarn := RamWarn;
  Invalidate;
end;

procedure TStage.Blk(L, T, R, B: Integer);
begin
  SetLength(FBlocks, Length(FBlocks) + 1);
  FBlocks[High(FBlocks)] := Rect(L - S(6), T - S(6), R + S(6), B + S(6));
end;

function TStage.Blocked(const R: TRect): Boolean;
var
  b, x: TRect;
begin
  for b in FBlocks do
    if IntersectRect(x, b, R) then
      Exit(True);
  Result := False;
end;

procedure TStage.DrawJunk(Cv: TCanvas);
var
  i, px, py, sz: Integer;
  j: TJunk;
  a, g, sc: Double;
  q: Integer;
begin
  for i := 0 to High(FJunk) do
  begin
    j := FJunk[i];
    a := FClock - j.Born;
    if a < 0 then
      Continue;
    sc := EaseBack(a / 0.35);
    px := FScr.Left + Round(j.X * FScr.Width);
    py := FScr.Top + Round(j.Y * FScr.Height);
    if FState = ssMessy then
      py := py + Round(Sin(FClock * 2.2 + j.Phase) * FScr.Height * 0.006);
    if j.GoneAt >= 0 then
    begin
      g := (FClock - j.GoneAt) / 0.35;
      if g >= 1 then
        Continue;
      g := EaseOut(g);
      sc := sc * (1 - g);
      px := Round(Lerp(px, FScr.Left + FRobotPt.X * FScr.Width, g));
      py := Round(Lerp(py, FScr.Top + FRobotPt.Y * FScr.Height, g));
    end;
    if not FAnim then
      sc := 1;
    // cỡ lượng tử hoá 10% để bộ đệm hình không phình
    q := Max(1, Round(sc * 10));
    sz := Round(j.Size * FScr.Height * q / 10);
    if sz < 4 then
      Continue;
    // không để chữ / bảng / nút đè lên rác: dạt ra mép ngoài cùng phía, vẫn vướng thì không vẽ
    if (j.GoneAt < 0) and Blocked(Rect(px - sz div 2, py - sz div 2, px + sz div 2, py + sz div 2)) then
    begin
      if px < (FScr.Left + FScr.Right) div 2 then
        px := FScr.Left + S(52) + S(8) + sz div 2
      else
        px := FScr.Right - S(8) - sz div 2;
      if Blocked(Rect(px - sz div 2, py - sz div 2, px + sz div 2, py + sz div 2)) then
        Continue;
    end;
    DrawSpr(Cv, JUNK_KINDS[j.Kind], px, py, sz, sz);
  end;
end;

procedure TStage.DrawRobot(Cv: TCanvas);
var
  sz, px, py: Integer;
begin
  if FState <> ssCleaning then
    Exit;
  sz := Round(FScr.Height * 0.26);
  px := FScr.Left + Round(FRobotPt.X * FScr.Width);
  py := FScr.Top + Round(FRobotPt.Y * FScr.Height);
  if FAnim then
    py := py + Round(Sin(FClock * 18) * 1.5);
  DrawSpr(Cv, 'robot', px, py, sz, sz);
end;

procedure TStage.DrawParticles(Cv: TCanvas);
var
  i, w, h, sz: Integer;
begin
  Cv.Pen.Style := psClear;
  Cv.Brush.Style := bsSolid;
  for i := 0 to High(FParts) do
    with FParts[i] do
      if Kind = 0 then
      begin
        w := S(5);
        h := Max(2, Round(Abs(Sin(Age * 6 + i)) * S(9)));
        Cv.Brush.Color := Color;
        Cv.FillRect(Round(X), Round(Y), Round(X) + w, Round(Y) + h);
      end
      else
      begin
        sz := Round(FScr.Height * 0.08 * (0.6 + Age / Life));
        if sz > 6 then
          DrawSpr(Cv, 'puff', Round(X), Round(Y), sz, sz);
      end;
end;

procedure TStage.DrawSparkles(Cv: TCanvas);
var
  i, sz, q: Integer;
  t: Double;
begin
  if FState <> ssSpotless then
    Exit;
  for i := 0 to High(FSparkles) do
  begin
    if FAnim then
      t := 0.5 + 0.5 * Sin(FClock * 3 + i * 1.7)
    else
      t := 0.8;
    q := Max(2, Round(t * 6));
    sz := Round(FScr.Height * 0.035 * q);
    DrawSpr(Cv, 'sparkle', FScr.Left + Round(FSparkles[i].X * FScr.Width),
      FScr.Top + Round(FSparkles[i].Y * FScr.Height), sz, sz);
  end;
end;

procedure TStage.TextC(Cv: TCanvas; const T: string; CX, Y: Integer; Clr: TColor; Shadow: Boolean);
var
  w: Integer;
begin
  Cv.Brush.Style := bsClear;
  w := Cv.TextWidth(T);
  if Shadow then
  begin
    Cv.Font.Color := HexToColor('#020617');
    Cv.TextOut(CX - w div 2 + Max(1, S(2) div 2), Y + Max(1, S(2) div 2), T);
  end;
  Cv.Font.Color := Clr;
  Cv.TextOut(CX - w div 2, Y, T);
end;

procedure TStage.DrawMainButton(Cv: TCanvas; const Kind, Cap: string; Ring: Double);
var
  nm: string;
  d, th, tw, k: Integer;
  hr, hy, done, f: Double;
  pts: array[0..6] of TPoint;
begin
  d := FMainR * 2;
  nm := 'btn_' + Kind;
  if FDown = shMain then
    nm := nm + '_down'
  else if FHot = shMain then
    nm := nm + '_hot';
  // vòng tiến độ quanh nút (đang quét / đang dọn) – chạy theo đường lục giác như nút
  if Ring >= 0 then
  begin
    hr := FMainR * 116 / 128 + S(9);
    hy := FMainC.Y - FMainR * 4 / 128;
    for k := 0 to 6 do
      pts[k] := Point(Round(FMainC.X + hr * Cos((-90 + 60 * k) * Pi / 180)),
        Round(hy + hr * Sin((-90 + 60 * k) * Pi / 180)));
    Cv.Pen.Style := psSolid;
    Cv.Pen.Width := Max(3, d div 34);
    Cv.Pen.JoinStyle := pjsRound;
    Cv.Pen.Color := HexToColor('#1E293B');
    Cv.Polyline(pts);
    Cv.Pen.Color := HexToColor('#22D3EE');
    done := EnsureRange(Ring, 0, 1) * 6;
    for k := 0 to 5 do
      if done >= k + 1 then
        Cv.Line(pts[k], pts[k + 1])
      else if done > k then
      begin
        f := done - k;
        Cv.Line(pts[k], Point(Round(pts[k].X + (pts[k + 1].X - pts[k].X) * f), Round(pts[k].Y + (pts[k + 1].Y - pts[k].Y) * f)));
      end;
    Cv.Pen.Width := 1;
  end;
  DrawSpr(Cv, nm, FMainC.X, FMainC.Y, d, d);
  Cv.Font.Name := UIFontHead;
  Cv.Font.Style := [fsBold];
  Cv.Font.Height := -Max(10, d div 8);   // theo pixel – không phình khi Windows phóng to chữ
  tw := Cv.TextWidth(Cap);
  while (tw > d * 0.58) and (Cv.Font.Height < -8) do
  begin
    Cv.Font.Height := Cv.Font.Height + 1;
    tw := Cv.TextWidth(Cap);
  end;
  th := Cv.TextHeight(Cap);
  TextC(Cv, Cap, FMainC.X, FMainC.Y - th div 2 + IfThen(FDown = shMain, S(2), 0) - S(2), clWhite, True);
end;

function TStage.PillW(Cv: TCanvas; const Cap: string): Integer;
var
  h: Integer;
begin
  h := IfThen(FPillH > 0, FPillH, S(38));
  Cv.Font.Name := UIFontHead;
  Cv.Font.Style := [fsBold];
  Cv.Font.Height := -Max(10, Round(h * 0.42));
  Result := Cv.TextWidth(Cap) + Round(h * 0.47) + Round(h * 1.05);
end;

procedure TStage.DrawPill(Cv: TCanvas; var R: TRect; CX, CY: Integer; const Cap, Ico: string; Hot, Light: Boolean);
var
  w, h, ipx: Integer;
begin
  h := IfThen(FPillH > 0, FPillH, S(38));
  w := PillW(Cv, Cap);   // đặt luôn phông
  ipx := Round(h * 0.47);
  R := Rect(CX - w div 2, CY - h div 2, CX - w div 2 + w, CY - h div 2 + h);
  Cv.Pen.Style := psSolid;
  Cv.Pen.Width := 1;
  if Light then
  begin
    Cv.Brush.Color := IfThen(Hot, HexToColor('#E0F2FE'), clWhite);
    Cv.Pen.Color := HexToColor('#93C5FD');
  end
  else
  begin
    Cv.Brush.Color := IfThen(Hot, HexToColor('#334155'), HexToColor('#1E293B'));
    Cv.Pen.Color := HexToColor('#475569');
  end;
  Cv.Brush.Style := bsSolid;
  Cv.RoundRect(R, h, h);
  DrawIcon(Cv, Ico, IfThen(Light, 'B', 'W')[1], R.Left + Round(h * 0.42), CY - ipx div 2, ipx);
  Cv.Brush.Style := bsClear;
  Cv.Font.Color := IfThen(Light, ClrPrimary, clWhite);
  Cv.TextOut(R.Left + Round(h * 0.42) + ipx + Round(h * 0.21), CY - Cv.TextHeight(Cap) div 2, Cap);
end;

{ cỡ chữ theo PIXEL (không theo điểm): Windows phóng to 125 % / 150 % thì chữ và khoảng cách vẫn cùng tỉ lệ với màn hình }
procedure PxFont(Cv: TCanvas; Px: Integer; Head, Bold: Boolean);
begin
  if Head then
    Cv.Font.Name := UIFontHead
  else
    Cv.Font.Name := UIFontBody;
  if Bold then
    Cv.Font.Style := [fsBold]
  else
    Cv.Font.Style := [];
  Cv.Font.Height := -Max(9, Px);
end;

{ thu chữ cho vừa W }
procedure FitWidth(Cv: TCanvas; const T: string; W: Integer);
begin
  while (Cv.TextWidth(T) > W) and (Cv.Font.Height < -9) do
    Cv.Font.Height := Cv.Font.Height + 1;
end;

{ chữ giữa có nền tối bo tròn – đọc được cả khi rác / tia quét chạy phía sau; trả chiều cao đã dùng }
function TextBgC(Cv: TCanvas; const T: string; CX, Y: Integer; Clr: TColor): Integer;
var
  w, h, px, py: Integer;
begin
  w := Cv.TextWidth(T);
  h := Cv.TextHeight('Ag');
  px := Max(8, h div 2);
  py := Max(2, h div 8);
  Cv.Brush.Style := bsSolid;
  Cv.Brush.Color := HexToColor('#0F172A');
  Cv.Pen.Style := psClear;
  Cv.RoundRect(CX - w div 2 - px, Y - py, CX + w div 2 + px, Y + h + py, h, h);
  Cv.Pen.Style := psSolid;
  Cv.Brush.Style := bsClear;
  Cv.Font.Color := Clr;
  Cv.TextOut(CX - w div 2, Y, T);
  Result := h + 2 * py;
end;

{ dãy ô nhóm (tối đa 4) giữa màn hình, tự thu chữ cho vừa bề ngang; trả đáy dãy }
var
  GChipsW: Integer = 0;   // bề ngang dãy ô nhóm vừa vẽ (vùng cấm rác)

function DrawChips(Cv: TCanvas; const G: array of TStageGroup; CX, Y, MaxW, H: Integer; Light: Boolean): Integer;
var
  n, i, gw, x, ip, pad, gap: Integer;
  t: string;
begin
  n := Min(4, Length(G));
  Result := Y;
  GChipsW := 0;
  if n = 0 then
    Exit;
  PxFont(Cv, Round(H * 0.46), False, True);
  ip := Round(H * 0.52);
  pad := Round(H * 0.4);
  gap := Round(H * 0.3);
  repeat
    gw := 0;
    for i := 0 to n - 1 do
      Inc(gw, Cv.TextWidth(G[i].Name + '  ' + HumanBytes(G[i].Bytes)) + ip + 3 * pad + gap);
    if (gw > MaxW) and (Cv.Font.Height < -9) then
      Cv.Font.Height := Cv.Font.Height + 1
    else if gw > MaxW then
      Dec(n)
    else
      Break;
  until n = 0;
  x := CX - gw div 2;
  GChipsW := gw;
  for i := 0 to n - 1 do
  begin
    t := G[i].Name + '  ' + HumanBytes(G[i].Bytes);
    Cv.Brush.Style := bsSolid;
    if Light then
    begin
      Cv.Brush.Color := HexToColor('#F0FDF4');
      Cv.Pen.Color := HexToColor('#86EFAC');
    end
    else
    begin
      Cv.Brush.Color := HexToColor('#1E293B');
      Cv.Pen.Color := HexToColor('#475569');
    end;
    Cv.RoundRect(x, Y, x + Cv.TextWidth(t) + ip + 3 * pad, Y + H, H, H);
    DrawIcon(Cv, G[i].Icon, IfThen(Light, 'D', 'W')[1], x + pad, Y + (H - ip) div 2, ip);
    Cv.Brush.Style := bsClear;
    Cv.Font.Color := IfThen(Light, HexToColor('#166534'), clWhite);
    Cv.TextOut(x + pad + ip + pad, Y + (H - Cv.TextHeight(t)) div 2, t);
    Inc(x, Cv.TextWidth(t) + ip + 3 * pad + gap);
  end;
  Result := Y + H;
end;

procedure TStage.DrawOverlay(Cv: TCanvas);
var
  cx, y, x, pw, ph, H, cb, tb, h1, h2, h3, pad, ch, avail: Integer;
  big, sub: string;
  r: TRect;
  sig: Int64;
  i: Integer;
begin
  cx := (FScr.Left + FScr.Right) div 2;
  H := FScr.Height;
  tb := Max(S(22), H div 14);              // thanh tác vụ (DrawDesktop)
  cb := FScr.Bottom - tb;                  // đáy vùng nội dung
  FMainR := EnsureRange(Round(H * 0.17), S(40), S(120));
  FPillH := EnsureRange(Round(H * 0.075), S(26), S(40));
  FDetRect := Rect(0, 0, 0, 0);
  FUndoRect := FDetRect;
  FRescanRect := FDetRect;
  sig := FBlockSig;
  SetLength(FBlocks, 0);
  // cột biểu tượng màn hình nền + thanh tác vụ
  Blk(FScr.Left, FScr.Top, FScr.Left + S(52), FScr.Top + S(12) + 4 * S(44));
  Blk(FScr.Left, cb, FScr.Right, FScr.Bottom);
  case FState of
    ssIdle:
      begin
        PxFont(Cv, Round(H * 0.06), True, True);
        FitWidth(Cv, _('Máy của bạn đang chứa bao nhiêu rác?'), FScr.Width - S(120));
        y := FScr.Top + Round(H * 0.06);
        TextC(Cv, _('Máy của bạn đang chứa bao nhiêu rác?'), cx, y, clWhite, True);
        h1 := Cv.TextHeight('Ag');
        x := Cv.TextWidth(_('Máy của bạn đang chứa bao nhiêu rác?'));
        Blk(cx - x div 2, y, cx + x div 2, y + h1);
        PxFont(Cv, Round(H * 0.034), False, False);
        h2 := Cv.TextHeight('Ag');
        FMainC := Point(cx, Max(y + h1 + FMainR + S(16), FScr.Top + (cb - FScr.Top) * 47 div 100));
        // hai dòng dưới nút phải còn chỗ trên thanh tác vụ
        if FMainC.Y + FMainR + S(10) + 2 * h2 + S(6) > cb then
          FMainC.Y := cb - S(6) - 2 * h2 - S(10) - FMainR;
        DrawMainButton(Cv, 'scan', VnUpper(_('Quét rác')), -1);
        PxFont(Cv, Round(H * 0.034), False, False);
        y := FMainC.Y + FMainR + S(10);
        TextC(Cv, FInfo, cx, y, HexToColor('#E0F2FE'), True);
        TextC(Cv, FInfo2, cx, y + h2 + S(2), HexToColor('#93C5FD'), True);
        x := Max(Cv.TextWidth(FInfo), Cv.TextWidth(FInfo2));
        Blk(cx - x div 2, y, cx + x div 2, y + 2 * h2 + S(2));
      end;
    ssScanning:
      begin
        PxFont(Cv, Round(H * 0.10), True, True);
        y := FScr.Top + Round(H * 0.035);
        TextC(Cv, HumanBytes(FBytes), cx, y, HexToColor('#FDE047'), True);
        x := Cv.TextWidth(HumanBytes(FBytes));
        h1 := y;
        Inc(y, Cv.TextHeight('0'));
        PxFont(Cv, Round(H * 0.034), False, False);
        x := Max(x, Cv.TextWidth(Format(_('rác tìm thấy · %d tệp'), [FFiles])) + S(24));
        Inc(y, TextBgC(Cv, Format(_('rác tìm thấy · %d tệp'), [FFiles]), cx, y, clWhite));
        Blk(cx - x div 2, h1, cx + x div 2, y);
        // dòng "Đang quét" sát thanh tác vụ, nút ở giữa khoảng còn lại
        PxFont(Cv, Round(H * 0.032), False, False);
        h3 := Cv.TextHeight('Ag');
        avail := (cb - S(10) - h3 - S(6)) - (y + S(10));
        FMainR := Min(FMainR, (avail - 2 * S(10)) div 2);
        FMainR := Max(FMainR, S(30));
        FMainC := Point(cx, y + S(10) + avail div 2);
        DrawMainButton(Cv, 'stop', VnUpper(_('Dừng')), FPct);
        PxFont(Cv, Round(H * 0.032), False, False);
        sub := _('Đang quét:') + ' ' + FCur;
        FitWidth(Cv, sub, FScr.Width - S(100));
        TextBgC(Cv, sub, cx, cb - S(8) - h3, HexToColor('#E0F2FE'));
        x := Cv.TextWidth(sub) + S(24);
        Blk(cx - x div 2, cb - S(12) - h3, cx + x div 2, cb);
      end;
    ssMessy:
      begin
        // bảng kết quả trên cùng (nền tối đặc để chữ nổi trên đống rác) – cao theo nội dung
        pad := Max(S(8), Round(H * 0.02));
        PxFont(Cv, Round(H * 0.040), True, True);
        h1 := Cv.TextHeight('A');
        PxFont(Cv, Round(H * 0.095), True, True);
        h2 := Cv.TextHeight('0');
        sub := Format(_('rác có thể dọn trong %d tệp – bạn chọn, tCleanKit dọn'), [FFiles]);
        PxFont(Cv, Round(H * 0.030), False, False);
        pw := Min(FScr.Width - S(40), Max(Round(FScr.Width * 0.5), Cv.TextWidth(sub) + 4 * pad));
        FitWidth(Cv, sub, pw - 2 * pad);
        h3 := Cv.TextHeight('Ag');
        if FBytes > 0 then
          ph := pad + h1 + h2 + h3 + pad + pad div 2
        else
          ph := pad + h2 + pad;
        r := Rect(cx - pw div 2, FScr.Top + Round(H * 0.03), cx + pw div 2, FScr.Top + Round(H * 0.03) + ph);
        Cv.Brush.Style := bsSolid;
        Cv.Brush.Color := HexToColor('#0F172A');
        Cv.Pen.Color := HexToColor('#F97316');
        Cv.Pen.Width := Max(2, S(2));
        Cv.RoundRect(r, S(18), S(18));
        Cv.Pen.Width := 1;
        y := r.Top + pad;
        if FBytes > 0 then
        begin
          PxFont(Cv, Round(H * 0.040), True, True);
          TextC(Cv, VnUpper(_('Tìm thấy')), cx, y, HexToColor('#FDBA74'), False);
          Inc(y, h1);
          PxFont(Cv, Round(H * 0.095), True, True);
          big := HumanBytes(FBytes);
          TextC(Cv, big, cx, y, HexToColor('#FDE047'), False);
          Inc(y, h2);
          PxFont(Cv, Round(H * 0.030), False, False);
          FitWidth(Cv, sub, pw - 2 * pad);
          TextC(Cv, sub, cx, y, HexToColor('#E2E8F0'), False);
        end
        else
        begin
          PxFont(Cv, Round(H * 0.08), True, True);
          TextC(Cv, _('Máy đã sạch!'), cx, r.Top + pad, HexToColor('#86EFAC'), False);
        end;
        // nhóm dưới bảng, rồi nút ở giữa khoảng còn lại
        ch := Max(S(24), Round(H * 0.058));
        y := r.Bottom + Max(S(8), Round(H * 0.02));
        Blk(r.Left, r.Top, r.Right, r.Bottom);
        if Length(FGroups) > 0 then
        begin
          h1 := y;
          y := DrawChips(Cv, FGroups, cx, y, FScr.Width - S(120), ch, False);
          Blk(cx - GChipsW div 2, h1, cx + GChipsW div 2, y);
        end;
        avail := cb - S(8) - (y + S(8));
        // nút phụ hai bên nút chính; không đủ bề ngang thì xếp hàng dưới nút chính
        x := PillW(Cv, _('Chọn từng mục'));
        pw := PillW(Cv, _('Quét lại'));
        FMainR := Min(FMainR, (avail - 2 * S(10)) div 2);
        FMainR := Max(FMainR, S(30));
        if (FBytes > 0) and (2 * FMainR + 2 * S(24) + 2 * Max(x, pw) > FScr.Width - S(40)) then
        begin
          // hàng dưới: nút chính nhỏ lại để chừa chỗ
          FMainR := Max(S(30), Min(FMainR, (avail - FPillH - 3 * S(8)) div 2));
          FMainC := Point(cx, y + S(8) + FMainR + S(6));
          DrawMainButton(Cv, 'clean', VnUpper(_('Dọn ngay')), -1);
          ph := FMainC.Y + FMainR + S(8) + FPillH div 2;
          DrawPill(Cv, FRescanRect, cx - S(8) - pw div 2, ph, _('Quét lại'), 'refresh-cw', FHot = shRescan, False);
          DrawPill(Cv, FDetRect, cx + S(8) + x div 2, ph, _('Chọn từng mục'), 'list-checks', FHot = shDetails, False);
        end
        else if FBytes > 0 then
        begin
          FMainC := Point(cx, y + S(8) + avail div 2);
          DrawMainButton(Cv, 'clean', VnUpper(_('Dọn ngay')), -1);
          DrawPill(Cv, FDetRect, FMainC.X + FMainR + S(24) + x div 2, FMainC.Y, _('Chọn từng mục'), 'list-checks',
            FHot = shDetails, False);
          DrawPill(Cv, FRescanRect, FMainC.X - FMainR - S(24) - pw div 2, FMainC.Y, _('Quét lại'), 'refresh-cw',
            FHot = shRescan, False);
        end
        else
        begin
          FMainC := Point(cx, y + S(8) + avail div 2);
          DrawPill(Cv, FRescanRect, cx, FMainC.Y, _('Quét lại'), 'refresh-cw', FHot = shRescan, False);
        end;
      end;
    ssCleaning:
      begin
        PxFont(Cv, Round(H * 0.10), True, True);
        y := FScr.Top + Round(H * 0.03);
        TextC(Cv, HumanBytes(FFreed), cx, y, HexToColor('#86EFAC'), True);
        Inc(y, Cv.TextHeight('0'));
        PxFont(Cv, Round(H * 0.034), False, False);
        h1 := TextBgC(Cv, Format(_('đã giải phóng / %s · đang dọn…'), [HumanBytes(FBytes)]), cx, y, clWhite);
        x := Cv.TextWidth(Format(_('đã giải phóng / %s · đang dọn…'), [HumanBytes(FBytes)])) + S(24);
        Blk(cx - x div 2, FScr.Top, cx + x div 2, y + h1);
      end;
    ssSpotless:
      begin
        pad := Max(S(10), Round(H * 0.025));
        PxFont(Cv, Round(H * 0.085), True, True);
        h1 := Cv.TextHeight('A');
        PxFont(Cv, Round(H * 0.048), True, True);
        h2 := Cv.TextHeight('A');
        PxFont(Cv, Round(H * 0.030), False, False);
        h3 := Cv.TextHeight('Ag');
        ph := pad + h1 + h2 + S(4) + h3 + IfThen(FQuar > 0, h3 + S(2), 0) + pad;
        pw := Min(FScr.Width - S(40), Max(Round(FScr.Width * 0.5), S(420)));
        r := Rect(cx - pw div 2, FScr.Top + Round(H * 0.08), cx + pw div 2, FScr.Top + Round(H * 0.08) + ph);
        Cv.Brush.Style := bsSolid;
        Cv.Brush.Color := clWhite;
        Cv.Pen.Color := HexToColor('#15803D');
        Cv.Pen.Width := Max(3, S(3));
        Cv.RoundRect(r, S(22), S(22));
        Cv.Pen.Width := 1;
        y := r.Top + pad;
        PxFont(Cv, Round(H * 0.085), True, True);
        TextC(Cv, VnUpper(_('Sạch bong!')), cx, y, HexToColor('#15803D'), False);
        Inc(y, h1);
        PxFont(Cv, Round(H * 0.048), True, True);
        TextC(Cv, Format(_('Đã giải phóng %s'), [HumanBytes(FFreed)]), cx, y, ClrInk, False);
        Inc(y, h2 + S(4));
        PxFont(Cv, Round(H * 0.030), False, False);
        sub := Format(_('%d tệp đã dọn'), [FFiles]) + IfThen(FFailed > 0, ' · ' + Format(_('%d mục đang dùng nên bỏ qua'),
          [FFailed]), '');
        FitWidth(Cv, sub, pw - 2 * pad);
        TextC(Cv, sub, cx, y, ClrText, False);
        Inc(y, h3 + S(2));
        if FQuar > 0 then
        begin
          PxFont(Cv, Round(H * 0.030), False, False);
          sub := Format(_('%s đang cách ly – hoàn tác được trong vài ngày'), [HumanBytes(FQuar)]);
          FitWidth(Cv, sub, pw - 2 * pad);
          TextC(Cv, sub, cx, y, HexToColor('#B45309'), False);
        end;
        // đã dọn theo nhóm dưới bảng, rồi các nút
        ch := Max(S(24), Round(H * 0.058));
        y := r.Bottom + Max(S(8), Round(H * 0.025));
        Blk(r.Left, r.Top, r.Right, r.Bottom);
        if Length(FDoneGroups) > 0 then
        begin
          h1 := y;
          y := DrawChips(Cv, FDoneGroups, cx, y, FScr.Width - S(120), ch, True);
          Blk(cx - GChipsW div 2, h1, cx + GChipsW div 2, y);
        end;
        y := Min(y + S(12) + FPillH div 2, cb - S(8) - FPillH div 2);
        if FQuar > 0 then
        begin
          DrawPill(Cv, FUndoRect, cx - S(110), y, _('Hoàn tác'), 'undo-2', FHot = shUndo, True);
          DrawPill(Cv, FRescanRect, cx + S(110), y, _('Quét lại'), 'refresh-cw', FHot = shRescan, True);
        end
        else
          DrawPill(Cv, FRescanRect, cx, y, _('Quét lại'), 'refresh-cw', FHot = shRescan, True);
        FMainC := Point(-1000, -1000);
      end;
  end;
  // nút chính + nút phụ
  if FMainC.X > -500 then
    Blk(FMainC.X - FMainR - S(12), FMainC.Y - FMainR - S(12), FMainC.X + FMainR + S(12), FMainC.Y + FMainR + S(12));
  for r in [FDetRect, FRescanRect, FUndoRect] do
    if r.Right > r.Left then
      Blk(r.Left, r.Top, r.Right, r.Bottom);
  // vùng cấm đổi (đổi cỡ / trạng thái) → vẽ lại để rác dạt đúng chỗ ngay
  FBlockSig := Length(FBlocks);
  for i := 0 to High(FBlocks) do
    FBlockSig := FBlockSig * 31 + FBlocks[i].Left + FBlocks[i].Top * 7 + FBlocks[i].Right * 13 + FBlocks[i].Bottom * 17;
  if FBlockSig <> sig then
    Invalidate;
end;

procedure TStage.Paint;
var
  cv: TCanvas;
  by, bh: Integer;
  b: TRasterImage;
begin
  if (ClientWidth < 10) or (ClientHeight < 10) then
    Exit;
  if FScr.Width <= 0 then
    Layout;
  if (FBuf.Width <> ClientWidth) or (FBuf.Height <> ClientHeight) then
    FBuf.SetSize(ClientWidth, ClientHeight);
  cv := FBuf.Canvas;
  cv.Brush.Style := bsSolid;
  cv.Brush.Color := HexToColor('#E2E8F0');
  cv.FillRect(Rect(0, 0, ClientWidth, ClientHeight));
  // bàn làm việc: nền sáng nhẹ
  Grad(cv, Rect(0, 0, ClientWidth, ClientHeight), HexToColor('#F8FAFC'), HexToColor('#E2E8F0'), Graphics.gdVertical);
  DrawWallpaper(cv);
  DrawDesktop(cv);
  DrawSparkles(cv);
  DrawJunk(cv);
  // tia quét
  if (FState = ssScanning) and FAnim then
  begin
    bh := Max(8, FScr.Height div 8);
    by := FScr.Top + Round(Frac((FClock - FStateAt) / 1.6) * (FScr.Height - bh));
    b := Spr('beam', FScr.Width, bh);
    if b <> nil then
      cv.Draw(FScr.Left, by, b);
  end;
  DrawRobot(cv);
  DrawParticles(cv);
  DrawOverlay(cv);
  DrawKits(cv);
  // khung màn hình (bezel) vẽ sau cùng: che phần rác / hạt tràn ra ngoài màn hình
  b := Spr('monitor', FMon.Width, FMon.Height);
  if b <> nil then
    cv.Draw(FMon.Left, FMon.Top, b);
  Canvas.Draw(0, 0, FBuf);
end;

procedure TStage.DrawKits(Cv: TCanvas);
var
  i, side, n, k, cx, cy, sz, gap, y0, colH, tw, x, lh: Integer;
  ts: TTextStyle;
  rest: string;
begin
  for i := 0 to High(FKits) do
    FKits[i].R := Rect(0, 0, 0, 0);
  side := KitSide;
  if side = 0 then
    Exit;
  sz := EnsureRange(Min(side - S(56), FMon.Height div 5), S(48), S(84));
  lh := S(62);    // tên + câu giới thiệu (2 dòng) dưới logo
  gap := S(26);
  for k := 0 to 1 do
  begin
    n := 0;
    for i := 0 to High(FKits) do
      if FKits[i].Right = (k = 1) then
        Inc(n);
    if n = 0 then
      Continue;
    colH := n * (sz + lh) + (n - 1) * gap;
    y0 := FMon.Top + (FMon.Height - colH) div 2;
    if k = 0 then
      cx := (FMon.Left) div 2 + S(4)
    else
      cx := FMon.Right + (ClientWidth - FMon.Right) div 2 - S(4);
    for i := 0 to High(FKits) do
    begin
      if FKits[i].Right <> (k = 1) then
        Continue;
      cy := y0 + sz div 2;
      FKits[i].R := Rect(cx - side div 2 + S(6), y0 - S(6), cx + side div 2 - S(6), y0 + sz + lh);
      if (i = FHotKit) then
      begin
        // nền nổi khi rê chuột
        Cv.Pen.Style := psClear;
        Cv.Brush.Style := bsSolid;
        Cv.Brush.Color := clWhite;
        Cv.RoundRect(FKits[i].R, S(14), S(14));
        Cv.Pen.Style := psSolid;
        DrawSpr(Cv, 'kit_' + LowerCase(FKits[i].Key), cx, cy - S(2), sz + S(6), sz + S(6));
      end
      else
        DrawSpr(Cv, 'kit_' + LowerCase(FKits[i].Key), cx, cy, sz, sz);
      // tên: chữ t đỏ + phần còn lại xanh (thương hiệu)
      Cv.Brush.Style := bsClear;
      Cv.Font.Name := UIFontHead;
      Cv.Font.Style := [fsBold];
      Cv.Font.Size := FS(11);
      rest := Copy(FKits[i].Name, 2, MaxInt);
      tw := Cv.TextWidth(FKits[i].Name);
      x := cx - tw div 2;
      Cv.Font.Color := HexToColor('#F87171');
      Cv.TextOut(x, y0 + sz + S(4), Copy(FKits[i].Name, 1, 1));
      Inc(x, Cv.TextWidth(Copy(FKits[i].Name, 1, 1)));
      Cv.Font.Color := HexToColor('#3D9BFF');
      Cv.TextOut(x, y0 + sz + S(4), rest);
      if FKits[i].Installed then
      begin
        Cv.Brush.Style := bsSolid;
        Cv.Brush.Color := HexToColor('#22C55E');
        Cv.Pen.Color := clWhite;
        Cv.Ellipse(cx + sz div 2 - S(12), y0 + S(2), cx + sz div 2, y0 + S(14));
        Cv.Brush.Style := bsClear;
      end;
      Cv.Font.Name := UIFontBody;
      Cv.Font.Style := [];
      Cv.Font.Size := FS(8);
      Cv.Font.Color := HexToColor('#64748B');
      ts := Cv.TextStyle;
      ts.Alignment := taCenter;
      ts.Layout := tlTop;
      ts.WordBreak := True;
      ts.SingleLine := False;
      ts.Clipping := True;
      ts.EndEllipsis := False;
      Cv.TextRect(Rect(cx - side div 2 + S(10), y0 + sz + S(26), cx + side div 2 - S(10), y0 + sz + lh),
        cx - side div 2 + S(10), y0 + sz + S(26), FKits[i].Tag, ts);
      Cv.Brush.Style := bsSolid;
      Inc(y0, sz + lh + gap);
    end;
  end;
end;

function TStage.KitAt(X, Y: Integer): Integer;
var
  i: Integer;
begin
  Result := -1;
  for i := 0 to High(FKits) do
    if PtInRect(FKits[i].R, Point(X, Y)) then
      Exit(i);
end;

{ ---------- chuột ---------- }

function TStage.HitAt(X, Y: Integer): TStageHit;
begin
  Result := shNone;
  if (FState in [ssIdle, ssScanning, ssMessy]) and (Sqr(X - FMainC.X) + Sqr(Y - FMainC.Y) <= Sqr(FMainR)) then
    if (FState <> ssMessy) or (FBytes > 0) then
      Exit(shMain);
  if PtInRect(FDetRect, Point(X, Y)) then
    Exit(shDetails);
  if PtInRect(FUndoRect, Point(X, Y)) then
    Exit(shUndo);
  if PtInRect(FRescanRect, Point(X, Y)) then
    Exit(shRescan);
  if PtInRect(FUpRect, Point(X, Y)) then
    Exit(shUptime);
  if PtInRect(FRamRect, Point(X, Y)) then
    Exit(shRam);
  if PtInRect(FClipRect, Point(X, Y)) then
    Exit(shClip);
  if ShortcutAt(X, Y) >= 0 then
    Exit(shShortcut);
end;

procedure TStage.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  h: TStageHit;
  k: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  h := HitAt(X, Y);
  k := KitAt(X, Y);
  if k <> FHotKit then
  begin
    FHotKit := k;
    Application.CancelHint;
    if k >= 0 then
    begin
      Hint := FKits[k].Name + ' – ' + FKits[k].Tag + LineEnding +
        IfThen(FKits[k].Installed, _('Bấm để mở'), _('Bấm để xem giới thiệu'));
      ShowHint := True;
    end
    else
      ShowHint := False;
    if h = shNone then
      Invalidate;
  end;
  // lối tắt: đổi từ biểu tượng này sang biểu tượng khác cũng phải đổi nền sáng + chú thích
  if ShortcutAt(X, Y) <> FHotSc then
  begin
    FHotSc := ShortcutAt(X, Y);
    if FHotSc >= 0 then
    begin
      Application.CancelHint;
      Hint := ShortcutHint(FHotSc);
      ShowHint := True;
    end;
    Invalidate;
  end;
  if (h <> FHot) or ((h = shNone) and (k >= 0) <> (Cursor = crHandPoint)) then
  begin
    if (h in [shUptime, shRam, shClip, shShortcut]) or (FHot in [shUptime, shRam, shClip, shShortcut]) then
    begin
      Application.CancelHint;
      if h = shUptime then
        Hint := FUpHint
      else if h = shRam then
        Hint := FRamHint
      else if h = shClip then
        Hint := FClipHint
      else if h = shShortcut then
        Hint := ShortcutHint(ShortcutAt(X, Y));
      ShowHint := h in [shUptime, shRam, shClip, shShortcut];
    end;
    FHot := h;
    if (h = shNone) and (k < 0) then
      Cursor := crDefault
    else
      Cursor := crHandPoint;
    Invalidate;
  end;
end;

procedure TStage.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button = mbLeft then
  begin
    FDown := HitAt(X, Y);
    FDownKit := KitAt(X, Y);
    FDownSc := ShortcutAt(X, Y);
    Invalidate;
  end;
end;

procedure TStage.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  h, d: TStageHit;
begin
  inherited MouseUp(Button, Shift, X, Y);
  d := FDown;
  FDown := shNone;
  Invalidate;
  if Button <> mbLeft then
    Exit;
  if (d = shNone) and (FDownKit >= 0) and (KitAt(X, Y) = FDownKit) then
  begin
    FDownKit := -1;
    if Assigned(OnKit) then
      OnKit(Self, KitAt(X, Y));
    Exit;
  end;
  FDownKit := -1;
  h := HitAt(X, Y);
  if (h = shNone) or (h <> d) then
    Exit;
  case h of
    shMain: if Assigned(OnMain) then OnMain(Self);
    shDetails: if Assigned(OnDetails) then OnDetails(Self);
    shUndo: if Assigned(OnUndo) then OnUndo(Self);
    shRescan: if Assigned(OnRescan) then OnRescan(Self);
    shUptime: if Assigned(OnUptime) then OnUptime(Self);
    shRam: if Assigned(OnRam) then OnRam(Self);
    shClip: if Assigned(OnClip) then OnClip(Self);
    shShortcut:
      if (FDownSc >= 0) and (ShortcutAt(X, Y) = FDownSc) and Assigned(OnShortcut) then
        OnShortcut(Self, FDownSc);
  end;
end;

procedure TStage.MouseLeave;
begin
  inherited MouseLeave;
  if (FHot <> shNone) or (FHotKit >= 0) or (FHotSc >= 0) then
  begin
    FHot := shNone;
    FHotKit := -1;
    FHotSc := -1;
    Cursor := crDefault;
    Invalidate;
  end;
end;

end.
