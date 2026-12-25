{ tCleanKit – dọn rác máy tính an toàn (tinsoftware). Bản giao diện.
  Có tham số --scan / --clean / --mcp … thì chạy chế độ dòng lệnh (không mở cửa sổ). }
program tck;

{$mode objfpc}{$H+}
{$R assets/tck_assets.res}
{$R assets/tck_data.res}    // bộ quy tắc dọn (data/rules.json) – scripts/build-assets.sh
{$R assets/tck_guide.res}   // Hướng dẫn sử dụng (scripts/build-guide.sh)

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Dialogs, SysUtils, tck_sys,
  tck_brand, tck_cli, tck_ui, tck_i18n, tck_model, tck_update, tck_kitlink, tck_rules, tck_single, tck_xmenu, tck_main;

{$R *.res}

function RelaunchLock: Boolean;
var
  i: Integer;
  again: Boolean;
begin
  again := False;
  for i := 1 to ParamCount do
    if ParamStr(i) = '--relaunch' then
      again := True;
  // --relaunch: phiên cũ đang thoát (dừng quét / dọn, lưu dữ liệu) → chờ tối đa ~20 giây
  Result := AcquireInstanceLock;
  i := 0;
  while (not Result) and (i < 80) and again do
  begin
    Sleep(250);
    Inc(i);
    Result := AcquireInstanceLock;
  end;
end;

function RelaunchArg: Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 1 to ParamCount do
    if ParamStr(i) = '--relaunch' then   {noi18n}
      Result := True;
end;

begin
  if IsCliMode then
  begin
    ExitCode := RunCli;
    Halt(ExitCode);
  end;
  Store.Load;
  I18nInit(Store.Settings.Lang);
  TranslateLclStrings;
  LoadRules;     // bộ quy tắc dọn: DataDir/rules.json (bản tải mới) hoặc bản nhúng
  KitLinkInit;   // tKit Link: ghi danh tCleanKit để app tinsoftware khác tìm thấy
  if not RelaunchLock then
  begin
    // đã có cửa sổ đang chạy: chuyển lệnh (menu chuột phải, tKit Link, mở lại) sang cửa sổ đó
    // (không áp dụng cho --relaunch: cửa sổ cũ đang thoát)
    if not RelaunchArg and SingleSend then
      Halt(0);
    Application.Initialize;
    MessageDlg(AppName, _('tCleanKit đang chạy.'), mtInformation, [mbOK], 0);
    Halt(0);
  end;
  CleanupUpdate;
  SingleCleanup;
  XMenuRefresh(Store.Settings.XMenuOff);   // menu chuột phải: exe dời chỗ / đổi ngôn ngữ → ghi lại
  UiZoom := Store.Settings.Zoom;
  RequireDerivedFormResource := False;
  // giao diện dựng bằng code đã nhân DPI qua S() – tắt tự phóng của LCL
  Application.Scaled := False;
  Application.Title := AppName;
  Application.Initialize;
  RegisterBrandFonts;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
