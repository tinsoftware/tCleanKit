{ tCleanKit – tính năng Pro (cùng cách tFolderAudit / tVideoAuto / tNetKit).
  Mở khi: đã kích hoạt mã Pro còn hạn (tck_license), hoặc đang trong 30 ngày dùng thử tính từ lần chạy đầu.
  Nguyên tắc: quét & dọn tay trên máy này luôn miễn phí; Pro = tự động hoá, máy chủ nhiều người dùng, gộp model AI, AI được thao tác.
  Không phụ thuộc LCL (dùng chung giao diện, dòng lệnh, MCP). }
unit tck_pro;

{$mode objfpc}{$H+}

interface

type
  TProFeat = (
    pfSchedule,    // dọn tự động theo lịch / khi máy rảnh / khi ổ sắp đầy (Task Scheduler, systemd, launchd)
    pfServer,      // gói máy chủ: dọn mọi hồ sơ người dùng (RDS), log IIS, WSUS, kho thành phần (DISM)
    pfAiDedup,     // gộp model AI trùng nhau bằng hard link (Ollama · LM Studio · ComfyUI…)
    pfMcpWrite,    // trợ lý AI (MCP) được dọn / hoàn tác (công cụ chỉ đọc luôn miễn phí)
    pfCleanReport  // báo cáo sạch: không ghi tên / logo / chân trang tCleanKit (quy tắc chung tKit – docs/tGKIT.md)
  );

{ Được dùng tính năng F không (đã kích hoạt, hoặc còn dùng thử). TCK_PRO_TEST=locked: giả lập hết dùng thử (tck_license). }
function ProAllowed(F: TProFeat): Boolean;
{ Báo cáo sạch: B and ProAllowed(pfCleanReport) – mọi bộ ghi báo cáo đọc qua đây (docs/tGKIT.md › Báo cáo sạch). }
function ProClean(B: Boolean): Boolean;
{ Đã kích hoạt bản Pro (mã kích hoạt còn hạn). }
function ProUnlocked: Boolean;
{ "<tên> là tính năng PRO. <tình trạng>. Kích hoạt: …" }
function ProLockedMsg(F: TProFeat): string;
{ Nhãn gắn cạnh tính năng Pro: "PRO" hoặc "PRO · dùng thử". }
function ProTag: string;
function ProFeatName(F: TProFeat): string;
{ Nhãn ngắn để ghép vào chữ: " · PRO" }
function ProSuffix: string;
{ Danh sách tính năng PRO, mỗi mục một dòng "• …" (hộp Kích hoạt Pro, --license). }
function ProFeatList: string;

implementation

uses
  SysUtils, tck_license, tck_i18n;

function ProUnlocked: Boolean;
begin
  Result := ProState = psLicensed;
end;

function ProAllowed(F: TProFeat): Boolean;
begin
  Result := ProState in [psLicensed, psTrial];
end;

function ProClean(B: Boolean): Boolean;
begin
  Result := B and ProAllowed(pfCleanReport);
end;

function ProTag: string;
begin
  if ProState = psTrial then
    Result := _('PRO · dùng thử')
  else
    Result := 'PRO';   {noi18n}
end;

function ProLockedMsg(F: TProFeat): string;
begin
  Result := Format(_('%s là tính năng PRO.'), [ProFeatName(F)]) + ' ' + ProUnlockHint;
end;

function ProSuffix: string;
begin
  Result := ' · PRO';   {noi18n}
end;

function ProFeatName(F: TProFeat): string;
begin
  case F of
    pfSchedule: Result := _('Dọn tự động theo lịch, khi máy rảnh hoặc khi ổ sắp đầy');
    pfServer: Result := _('Gói máy chủ: mọi hồ sơ người dùng (RDS), log IIS, WSUS, kho thành phần');
    pfAiDedup: Result := _('Gộp model AI trùng nhau bằng hard link');
    pfMcpWrite: Result := _('Trợ lý AI (MCP) được dọn và hoàn tác');
    pfCleanReport: Result := _('Báo cáo sạch (không ghi tên, logo tCleanKit)');
  else
    Result := '';
  end;
end;

function ProFeatList: string;
var
  f: TProFeat;
begin
  Result := '';
  for f := Low(TProFeat) to High(TProFeat) do
  begin
    if Result <> '' then
      Result := Result + LineEnding;
    Result := Result + '• ' + ProFeatName(f);
  end;
end;

end.
