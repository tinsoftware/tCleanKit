{ tCleanKit – một cửa sổ (quy tắc chung tKit – skill tkit-link mục 7c, "Một cửa sổ hay cửa sổ mới"): mở tCleanKit lần nữa (menu chuột
  phải, tKit Link, bấm lối tắt) khi đã có cửa sổ đang chạy → chuyển tham số sang cửa sổ đó thay vì báo "tCleanKit đang chạy".
  Cách chuyển: tệp nhỏ trong DataDir/ipc/ (dùng được trên Windows lẫn Linux / macOS, cả giữa phiên quản trị và phiên thường vì cùng
  thư mục dữ liệu); cửa sổ đang chạy đọc mỗi 300 ms (đồng hồ sẵn có), xoá tệp rồi làm theo. Không ai nhận trong 4 giây → báo như cũ.
  Không phụ thuộc LCL. }
unit tck_single;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

{ gửi tham số dòng lệnh của tiến trình này sang cửa sổ đang chạy – True nếu đã được nhận }
function SingleSend: Boolean;
{ cửa sổ đang chạy: có lệnh chuyển sang thì trả tham số (đã xoá tệp) }
function SinglePoll(out Args: TStringArray): Boolean;
{ dọn tệp lệnh cũ còn sót (app trước tắt giữa chừng) – gọi khi mở cửa sổ }
procedure SingleCleanup;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  DateUtils, tck_sys;

const
  EXT = '.args';   {noi18n}

function IpcDir: string;
begin
  Result := DataDir + 'ipc' + PathDelim;   {noi18n}
end;

{$IFDEF WINDOWS}
function AllowSetForegroundWindow(dwProcessId: DWORD): BOOL; stdcall; external 'user32.dll';
{$ENDIF}

function SingleSend: Boolean;
var
  sl: TStringList;
  fn, tmp: string;
  i: Integer;
begin
  Result := False;
  try
    ForceDirectories(IpcDir);
    sl := TStringList.Create;
    try
      // Arg (UTF-16 → UTF-8): ParamStr trên Windows là bảng mã ANSI – thư mục "D:\Dự án" thành "D:\D? án"
      for i := 1 to ArgCount do
        sl.Add(Arg(i));
      fn := IpcDir + FormatDateTime('yyyymmddhhnnsszzz', Now) + '-' + IntToStr(GetProcessID) + EXT;
      tmp := fn + '.tmp';
      sl.SaveToFile(tmp);
      if not SysUtils.RenameFile(tmp, fn) then   // ghi xong mới đổi tên – bên nhận không đọc tệp dở
        Exit;
    finally
      sl.Free;
    end;
    {$IFDEF WINDOWS}
    AllowSetForegroundWindow(DWORD(-1));   // ASFW_ANY: cho cửa sổ đang chạy tự đưa lên trước
    {$ENDIF}
    for i := 1 to 40 do
    begin
      Sleep(100);
      if not FileExists(fn) then
        Exit(True);
    end;
    SysUtils.DeleteFile(fn);   // không ai nhận (cửa sổ treo / đang tắt)
  except
    Result := False;
  end;
end;

function SinglePoll(out Args: TStringArray): Boolean;
var
  sr: TSearchRec;
  fn: string;
  sl: TStringList;
  i: Integer;
begin
  Result := False;
  Args := nil;
  fn := '';
  if FindFirst(IpcDir + '*' + EXT, faAnyFile, sr) = 0 then
  begin
    repeat
      if (sr.Attr and faDirectory) <> 0 then
        Continue;   // thư mục tên *.args không chặn các lệnh sau
      // tệp không đọc được quá 30 giây (hỏng / sai quyền) → bỏ, không chặn hàng đợi mãi
      if (Now - FileDateToDateTime(sr.Time)) * 86400 > 30 then
      begin
        sl := TStringList.Create;
        try
          try
            sl.LoadFromFile(IpcDir + sr.Name);
          except
            SysUtils.DeleteFile(IpcDir + sr.Name);
            Continue;
          end;
        finally
          sl.Free;
        end;
      end;
      fn := IpcDir + sr.Name;
      Break;
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
  if fn = '' then
    Exit;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(fn);
    except
      Exit;   // đang ghi / bị khoá – lần sau đọc lại
    end;
    SysUtils.DeleteFile(fn);
    SetLength(Args, sl.Count);
    for i := 0 to sl.Count - 1 do
      Args[i] := sl[i];
    Result := True;
  finally
    sl.Free;
  end;
end;

procedure SingleCleanup;
var
  sr: TSearchRec;
begin
  if FindFirst(IpcDir + '*', faAnyFile, sr) = 0 then
  begin
    repeat
      if (sr.Attr and faDirectory) = 0 then
        SysUtils.DeleteFile(IpcDir + sr.Name);
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

end.
