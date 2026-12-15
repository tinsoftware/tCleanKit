{ tCleanKit – bản dòng lệnh (không cần thư viện giao diện) – lịch dọn tự động, máy chủ, MCP cho trợ lý AI. }
program tckcli;

{$mode objfpc}{$H+}
{$R assets/tck_data.res}   // bộ quy tắc dọn data/rules.json – scripts/build-assets.sh

uses
  {$IFDEF UNIX}cthreads, cwstring,{$ENDIF}
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  SysUtils, tck_cli;

begin
  // mọi chuỗi trong chương trình là UTF-8 (đường dẫn tiếng Việt)
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  {$IFDEF WINDOWS}
  SetConsoleOutputCP(CP_UTF8);
  {$ENDIF}
  ExitCode := RunCli;
end.
