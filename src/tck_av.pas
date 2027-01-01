unit tck_av;

{ Bảo vệ khỏi phần mềm độc hại – CHỈ điều khiển công cụ bảo vệ CHÍNH THỨC của hệ điều hành, tCleanKit không phải trình diệt
  virus và không có bộ mẫu nhận diện riêng:
  - Windows: Microsoft Defender (trạng thái Get-MpComputerStatus / Get-MpPreference, lịch sử Get-MpThreatDetection + Get-MpThreat,
    quét MpCmdRun.exe -Scan, cập nhật -SignatureUpdate, quét ngoại tuyến Start-MpWDOScan); phần mềm diệt virus khác đọc từ
    root/SecurityCenter2 (Windows bản thường, không có trên Windows Server – bỏ qua lỗi).
  - Linux: ClamAV nếu đã cài (clamscan / freshclam) – quét CHỈ BÁO, không bao giờ --remove / --move.
  - macOS: XProtect – chỉ đọc phiên bản (tự quét, tự cập nhật).
  tCleanKit không tự xoá / cách ly gì: Defender tự xử lý theo chính sách của nó, ClamAV chỉ báo.
  StartupSuspects: dấu hiệu đáng xem lại trong mục khởi động cùng máy / tác vụ theo lịch – CHỈ ĐỌC, chỉ báo, lời lẽ trung tính.
  Các hàm Parse* không phụ thuộc hệ điều hành (thử được trên Linux với JSON mẫu của Defender). Không phụ thuộc LCL. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tck_sys;

type
  TAvEngine = (aeNone, aeDefender, aeThirdParty, aeClamAV, aeXProtect);

  TAvStatus = record
    Engine: TAvEngine;
    Name: string;               // 'Microsoft Defender' / tên phần mềm khác / 'ClamAV 1.x' / 'XProtect'
    RealTime, PuaOn: Boolean;   // bảo vệ thời gian thực, chặn ứng dụng không mong muốn (PUAProtection = 1)
    SigVersion: string;
    SigAge: Integer;            // ngày, -1 = không rõ
    LastQuick, LastFull: TDateTime;   // 0 = không rõ
    Passive: Boolean;           // Defender ở chế độ thụ động vì đã có phần mềm diệt virus khác (AMRunningMode)
    Others: string;             // phần mềm diệt virus khác (root/SecurityCenter2), '' = không có
    Err: string;                // lý do không đọc được trạng thái
  end;

  TAvThreat = record
    Name, Severity, Status, Path: string;   // Severity / Status đã dịch
    When: TDateTime;
  end;
  TAvThreats = array of TAvThreat;

  TAvScanKind = (askQuick, askFull, askCustom, askOffline);

  TSuspect = record
    Name, Command, Path, Why: string;   // Why đã dịch, nhiều lý do nối bằng '; '
    Where: string;                      // vị trí khởi động
  end;
  TSuspects = array of TSuspect;

  { thư mục Windows dùng cho WinSuspectWhy (đã mở rộng, dạng C:\…) }
  TWinDirs = record
    AppData, LocalAppData, Temp, Public, ProgramData, SystemRoot: string;
  end;

function AvStatus: TAvStatus;
function AvThreats(Days: Integer = 90): TAvThreats;
{ chạy công cụ quét chính thức và chờ xong (Cancel có thể nil; OnLine nhận từng dòng đầu ra).
  Offline = Start-MpWDOScan – KHỞI ĐỘNG LẠI MÁY, nơi gọi phải hỏi người dùng trước. Found = số mục bị phát hiện, -1 = lỗi }
function AvScan(Kind: TAvScanKind; const Path: string; Cancel: PBoolean; out Found: Integer; out Log, Err: string;
  OnLine: TLineEvent = nil): Boolean;
function AvUpdateSignatures(out Err: string): Boolean;
function AvEnablePua(out Err: string): Boolean;
function AvOpenSecurityApp: Boolean;
function StartupSuspects: TSuspects;
function AvEngineName(E: TAvEngine): string;

{ --- phân tích đầu ra (mọi hệ điều hành – dùng cho thử) --- }
function PsJsonDate(const S: string): TDateTime;           // "/Date(1700000000000)/" hoặc ISO 8601 → giờ máy; 0 = không rõ
procedure ParseDefenderStatus(const Json: string; var S: TAvStatus);   // JSON {Status, Pua, Av, Err} của AvStatus
function ParseDefenderThreats(const Json: string): TAvThreats;
function ThreatStatusText(Id: Integer): string;
function SeverityText(Id: Integer): string;
function ParseMpScan(const Output: string): Integer;      // MpCmdRun -Scan → số mối đe doạ, -1 = không rõ
function ParseClamScan(const Output: string): Integer;    // clamscan → số tệp nhiễm
procedure ParseClamVersion(const Output: string; var S: TAvStatus);
function LooksRandomName(const Base: string): Boolean;
function WinSuspectWhy(const Cmd: string; const D: TWinDirs; out Exe: string): string;
function UnixSuspectWhy(const Cmd, Home: string; out Exe: string): string;

implementation

uses
  StrUtils, DateUtils, fpjson, jsonparser, tck_i18n, tck_sysapps
  {$IFDEF WINDOWS}, Windows{$ENDIF};

const
  DEFENDER = 'Microsoft Defender';   {noi18n}
  STATUS_MS = 30000;
  UPDATE_MS = 10 * 60000;
  QUICK_MS = 2 * 3600000;
  FULL_MS = 12 * 3600000;

{ ---------- tiện ích ---------- }

function AvEngineName(E: TAvEngine): string;
begin
  case E of
    aeDefender: Result := DEFENDER;
    aeThirdParty: Result := _('Phần mềm diệt virus khác');
    aeClamAV: Result := 'ClamAV';   {noi18n}
    aeXProtect: Result := 'XProtect';   {noi18n}
  else
    Result := _('Chưa có công cụ bảo vệ');
  end;
end;

procedure InitStatus(out S: TAvStatus);
begin
  S := Default(TAvStatus);
  S.Engine := aeNone;
  S.SigAge := -1;
end;

function FirstLine(const S: string): string;
var
  p: Integer;
begin
  Result := Trim(S);
  p := Pos(#10, Result);
  if p > 0 then
    Result := Trim(Copy(Result, 1, p - 1));
  if Length(Result) > 200 then
    Result := Copy(Result, 1, 200) + '…';   {noi18n}
end;

function GetJsonSafe(const Json: string): TJSONData;
begin
  Result := nil;
  if Trim(Json) = '' then
    Exit;
  try
    Result := GetJSON(Json);
  except
    Result := nil;
  end;
end;

function JStr(O: TJSONObject; const Key: string): string;
var
  d: TJSONData;
begin
  Result := '';
  if (O = nil) or not O.Find(Key, d) then
    Exit;
  case d.JSONType of
    jtString, jtNumber, jtBoolean: Result := d.AsString;
    jtObject: Result := JStr(TJSONObject(d), 'value');   {noi18n} // DateTime có thuộc tính mở rộng (PS 5.1)
  end;
end;

function JInt(O: TJSONObject; const Key: string; Def: Integer): Integer;
var
  d: TJSONData;
begin
  Result := Def;
  if (O = nil) or not O.Find(Key, d) then
    Exit;
  case d.JSONType of
    jtNumber: Result := d.AsInteger;
    jtBoolean: Result := Ord(d.AsBoolean);
    jtString: Result := StrToIntDef(d.AsString, Def);
  end;
end;

function JBool(O: TJSONObject; const Key: string): Boolean;
var
  d: TJSONData;
begin
  Result := False;
  if (O = nil) or not O.Find(Key, d) then
    Exit;
  case d.JSONType of
    jtBoolean: Result := d.AsBoolean;
    jtNumber: Result := d.AsInteger <> 0;
    jtString: Result := SameText(d.AsString, 'true');   {noi18n}
  end;
end;

{ đối tượng đơn hoặc mảng → danh sách đối tượng (không sở hữu) }
procedure ObjectsOf(D: TJSONData; L: TList);
var
  i: Integer;
begin
  if D = nil then
    Exit;
  if D.JSONType = jtObject then
    L.Add(D)
  else if D.JSONType = jtArray then
    for i := 0 to D.Count - 1 do
      if D.Items[i].JSONType = jtObject then
        L.Add(D.Items[i]);
end;

function PsJsonDate(const S: string): TDateTime;
var
  t, num: string;
  p, i, y, mo, dd, hh, mi, ss, sign, oh, om: Integer;
  ms: Int64;
  frac: Double;
  utc: Boolean;
begin
  Result := 0;
  t := Trim(S);
  if t = '' then
    Exit;
  p := Pos('Date(', t);   {noi18n}
  if p > 0 then
  begin
    i := p + 5;
    num := '';
    if (i <= Length(t)) and (t[i] = '-') then
    begin
      num := '-';
      Inc(i);
    end;
    while (i <= Length(t)) and (t[i] in ['0'..'9']) do
    begin
      num := num + t[i];
      Inc(i);
    end;
    ms := StrToInt64Def(num, 0);
    if ms <= 0 then
      Exit;   // 0 / âm = chưa từng (Defender dùng 1601 / 0)
    Result := UniversalTimeToLocal(UnixToDateTime(ms div 1000) + (ms mod 1000) / MSecsPerDay);
    Exit;
  end;
  // ISO 8601: 2026-01-02T09:00:00[.fffffff][Z|±hh:mm]
  if (Length(t) < 19) or (t[5] <> '-') or (t[8] <> '-') or not (t[11] in ['T', ' ']) then
    Exit;
  y := StrToIntDef(Copy(t, 1, 4), 0);
  mo := StrToIntDef(Copy(t, 6, 2), 0);
  dd := StrToIntDef(Copy(t, 9, 2), 0);
  hh := StrToIntDef(Copy(t, 12, 2), -1);
  mi := StrToIntDef(Copy(t, 15, 2), -1);
  ss := StrToIntDef(Copy(t, 18, 2), -1);
  if (y < 1900) or (hh < 0) or (mi < 0) or (ss < 0) then
    Exit;
  if not TryEncodeDateTime(y, mo, dd, hh, mi, ss, 0, Result) then
    Exit(0);
  i := 20;
  if (i <= Length(t)) and (t[i] = '.') then
  begin
    Inc(i);
    frac := 0;
    p := 0;
    while (i <= Length(t)) and (t[i] in ['0'..'9']) do
    begin
      if p < 3 then
        frac := frac * 10 + Ord(t[i]) - 48;
      Inc(p);
      Inc(i);
    end;
    while p < 3 do
    begin
      frac := frac * 10;
      Inc(p);
    end;
    Result := Result + frac / MSecsPerDay;
  end;
  utc := False;
  if (i <= Length(t)) and (t[i] in ['Z', 'z']) then
    utc := True
  else if (i <= Length(t)) and (t[i] in ['+', '-']) then
  begin
    if t[i] = '-' then
      sign := -1
    else
      sign := 1;
    oh := StrToIntDef(Copy(t, i + 1, 2), 0);
    om := StrToIntDef(Copy(t, i + 4, 2), 0);
    Result := Result - sign * (oh * 60 + om) / MinsPerDay;   // về UTC
    utc := True;
  end;
  if utc then
    Result := UniversalTimeToLocal(Result);
  if Result < EncodeDate(2000, 1, 1) then
    Result := 0;
end;

function DaysSince(D: TDateTime): Integer;
begin
  if D <= 0 then
    Exit(-1);
  Result := Trunc(Now - D);
  if Result < 0 then
    Result := 0;
end;

{ ---------- Defender: phân tích JSON ---------- }

{ productState của SecurityCenter2: nhóm bit 12..15 = 1 → đang bật }
function AvProductOn(State: Integer): Boolean;
begin
  Result := ((State shr 12) and $F) in [1, 3];
end;

procedure ParseDefenderStatus(const Json: string; var S: TAvStatus);
var
  j: TJSONData;
  root, st, o: TJSONObject;
  d: TJSONData;
  l: TList;
  i: Integer;
  mode, nm, others: string;
begin
  j := GetJsonSafe(Json);
  if (j = nil) or (j.JSONType <> jtObject) then
  begin
    j.Free;
    if S.Err = '' then
      S.Err := _('Không đọc được trạng thái Microsoft Defender.');
    Exit;
  end;
  l := TList.Create;
  try
    root := TJSONObject(j);
    // phần mềm diệt virus khác
    others := '';
    if root.Find('Av', d) then   {noi18n}
    begin
      ObjectsOf(d, l);
      for i := 0 to l.Count - 1 do
      begin
        o := TJSONObject(l[i]);
        nm := Trim(JStr(o, 'displayName'));   {noi18n}
        if (nm = '') or ContainsText(nm, 'Windows Defender') or ContainsText(nm, DEFENDER) then   {noi18n}
          Continue;
        if not AvProductOn(JInt(o, 'productState', 0)) then   {noi18n}
          Continue;
        if Pos(nm, others) = 0 then
        begin
          if others <> '' then
            others := others + ', ';   {noi18n}
          others := others + nm;
        end;
      end;
    end;
    S.Others := others;
    S.PuaOn := JInt(root, 'Pua', 0) = 1;   {noi18n}
    st := nil;
    if root.Find('Status', d) then   {noi18n}
    begin
      l.Clear;
      ObjectsOf(d, l);
      if l.Count > 0 then
        st := TJSONObject(l[0]);
    end;
    if st <> nil then
    begin
      S.Engine := aeDefender;
      S.Name := DEFENDER;
      mode := JStr(st, 'AMRunningMode');   {noi18n}
      S.Passive := ContainsText(mode, 'Passive') or ContainsText(mode, 'Not running');   {noi18n}
      S.RealTime := JBool(st, 'RealTimeProtectionEnabled') and not S.Passive;   {noi18n}
      S.SigVersion := JStr(st, 'AntivirusSignatureVersion');   {noi18n}
      S.SigAge := JInt(st, 'AntivirusSignatureAge', -1);   {noi18n}
      if (S.SigAge < 0) or (S.SigAge > 60000) then
        S.SigAge := -1;   // 65535 = chưa có
      S.LastQuick := PsJsonDate(JStr(st, 'QuickScanEndTime'));   {noi18n}
      S.LastFull := PsJsonDate(JStr(st, 'FullScanEndTime'));   {noi18n}
      if S.Passive and (others <> '') then
      begin
        S.Engine := aeThirdParty;
        S.Name := others;
      end;
    end
    else
    begin
      if others <> '' then
      begin
        S.Engine := aeThirdParty;
        S.Name := others;
        S.Passive := True;
      end
      else if S.Err = '' then
      begin
        S.Err := _('Không đọc được trạng thái Microsoft Defender.');
        nm := FirstLine(JStr(root, 'Err'));   {noi18n}
        if nm <> '' then
          S.Err := S.Err + ' ' + nm;
      end;
    end;
  finally
    l.Free;
    j.Free;
  end;
end;

function ThreatStatusText(Id: Integer): string;
begin
  case Id of
    3: Result := _('đã cách ly');
    2, 4: Result := _('đã gỡ');
    5: Result := _('cho phép');
    6: Result := _('đã chặn');
    1, 102, 103, 104, 105, 106, 107: Result := _('cần xử lý');
  else
    Result := _('không rõ');
  end;
end;

function SeverityText(Id: Integer): string;
begin
  case Id of
    1: Result := _('thấp');
    2: Result := _('trung bình');
    4: Result := _('cao');
    5: Result := _('nghiêm trọng');
  else
    Result := _('không rõ');
  end;
end;

{ "file:_C:\a\b.exe" / "containerfile:_…" / "regkey:_…" → phần sau ":_" }
function ResourcePath(const R: string): string;
var
  p: Integer;
begin
  Result := R;
  p := Pos(':_', Result);   {noi18n}
  if (p > 0) and (p < 20) then
    Result := Copy(Result, p + 2, MaxInt);
end;

function ParseDefenderThreats(const Json: string): TAvThreats;
var
  j, d: TJSONData;
  l: TList;
  i, k, n: Integer;
  o: TJSONObject;
  t: TAvThreat;
  res: string;
begin
  Result := nil;
  j := GetJsonSafe(Json);
  if j = nil then
    Exit;
  l := TList.Create;
  try
    ObjectsOf(j, l);
    for i := 0 to l.Count - 1 do
    begin
      o := TJSONObject(l[i]);
      t := Default(TAvThreat);
      t.Name := JStr(o, 'Name');   {noi18n}
      if t.Name = '' then
        t.Name := JStr(o, 'Id');   {noi18n}
      t.Severity := SeverityText(JInt(o, 'Sev', 0));   {noi18n}
      t.Status := ThreatStatusText(JInt(o, 'Status', 0));   {noi18n}
      res := '';
      if o.Find('Res', d) then   {noi18n}
      begin
        if d.JSONType = jtString then
          res := ResourcePath(d.AsString)
        else if d.JSONType = jtArray then
          for k := 0 to d.Count - 1 do
            if d.Items[k].JSONType = jtString then
            begin
              if res <> '' then
                res := res + '; ';   {noi18n}
              res := res + ResourcePath(d.Items[k].AsString);
            end;
      end;
      t.Path := res;
      t.When := PsJsonDate(JStr(o, 'When'));   {noi18n}
      n := Length(Result);
      SetLength(Result, n + 1);
      Result[n] := t;
    end;
  finally
    l.Free;
    j.Free;
  end;
end;

{ ---------- đầu ra công cụ quét ---------- }

{ MpCmdRun: "found N threats" / "found no threats" / khối "Threat   : …" sau LIST OF DETECTED THREATS }
function ParseMpScan(const Output: string): Integer;
var
  sl: TStringList;
  ln, lo: string;
  p, q, n, list: Integer;
begin
  Result := -1;
  list := 0;
  sl := TStringList.Create;
  try
    sl.Text := Output;
    for ln in sl do
    begin
      lo := LowerCase(Trim(ln));
      if Pos('found no threats', lo) > 0 then   {noi18n}
        Result := 0
      else if (Pos('found ', lo) > 0) and (Pos(' threat', lo) > 0) then   {noi18n}
      begin
        p := Pos('found ', lo) + 6;   {noi18n}
        q := p;
        while (q <= Length(lo)) and (lo[q] in ['0'..'9']) do
          Inc(q);
        n := StrToIntDef(Copy(lo, p, q - p), -1);
        if n >= 0 then
          Result := n;
      end
      else if StartsStr('threat ', lo) and (Pos(':', lo) > 0) then   {noi18n}
        Inc(list);
    end;
    if (Result < 0) and (list > 0) then
      Result := list
    else if (Result >= 0) and (list > Result) then
      Result := list;
    if (Result < 0) and ContainsText(Output, 'Scan finished') then   {noi18n}
      Result := 0;
  finally
    sl.Free;
  end;
end;

{ clamscan: "/đường/dẫn: Tên-mẫu FOUND"; tóm tắt "Infected files: N" }
function ParseClamScan(const Output: string): Integer;
var
  sl: TStringList;
  ln: string;
  found, sum: Integer;
begin
  found := 0;
  sum := -1;
  sl := TStringList.Create;
  try
    sl.Text := Output;
    for ln in sl do
      if EndsStr(' FOUND', TrimRight(ln)) then   {noi18n}
        Inc(found)
      else if StartsStr('Infected files:', Trim(ln)) then   {noi18n}
        sum := StrToIntDef(Trim(Copy(Trim(ln), 16, MaxInt)), -1);
  finally
    sl.Free;
  end;
  if sum >= 0 then
    Result := sum
  else
    Result := found;
end;

{ "ClamAV 1.0.3/27150/Tue Jan  2 09:00:00 2026" }
procedure ParseClamVersion(const Output: string; var S: TAvStatus);
const
  MON: array[1..12] of string = ('jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec');   {noi18n}
var
  ln: string;
  parts, tok: TStringArray;
  i, m, d, y, hh, mi, ss: Integer;
  dt: TDateTime;
begin
  ln := FirstLine(Output);
  if not StartsText('ClamAV', ln) then   {noi18n}
  begin
    if S.Err = '' then
      S.Err := _('Không đọc được phiên bản ClamAV.');
    Exit;
  end;
  S.Engine := aeClamAV;
  S.RealTime := False;
  parts := ln.Split(['/']);
  S.Name := Trim(parts[0]);
  if Length(parts) >= 2 then
    S.SigVersion := Trim(parts[1]);
  if Length(parts) >= 3 then
  begin
    tok := Trim(parts[2]).Split([' '], TStringSplitOptions.ExcludeEmpty);
    // Tue Jan 2 09:00:00 2026
    if Length(tok) >= 5 then
    begin
      m := 0;
      for i := 1 to 12 do
        if SameText(Copy(tok[1], 1, 3), MON[i]) then
          m := i;
      d := StrToIntDef(tok[2], 0);
      y := StrToIntDef(tok[4], 0);
      hh := StrToIntDef(Copy(tok[3], 1, 2), 0);
      mi := StrToIntDef(Copy(tok[3], 4, 2), 0);
      ss := StrToIntDef(Copy(tok[3], 7, 2), 0);
      if (m > 0) and TryEncodeDateTime(y, m, d, hh, mi, ss, 0, dt) then
        S.SigAge := DaysSince(dt);
    end;
  end;
end;

{ ---------- dấu hiệu trong mục khởi động ---------- }

function LooksRandomName(const Base: string): Boolean;
var
  s: string;
  c: Char;
  vow, dig, run, maxRun: Integer;
begin
  s := LowerCase(Base);
  Result := False;
  if Length(s) < 8 then
    Exit;
  vow := 0;
  dig := 0;
  run := 0;
  maxRun := 0;
  for c in s do
  begin
    if not (c in ['a'..'z', '0'..'9']) then
      Exit;   // có dấu cách / gạch / chấm → tên do người đặt
    if c in ['a', 'e', 'i', 'o', 'u', 'y'] then
    begin
      Inc(vow);
      run := 0;
    end
    else
    begin
      if c in ['0'..'9'] then
        Inc(dig);
      Inc(run);
      if run > maxRun then
        maxRun := run;
    end;
  end;
  if dig = Length(s) then
    Exit;   // toàn số
  // ít nguyên âm (≤ 20 %) và có chuỗi phụ âm / số dài ≥ 5
  Result := (vow * 5 <= Length(s)) and (maxRun >= 5);
end;

procedure AddWhy(var W: string; const S: string);
begin
  if S = '' then
    Exit;
  if W <> '' then
    W := W + '; ';   {noi18n}
  W := W + S;
end;

{ tách tệp chạy khỏi tham số: "C:\a b\x.exe" -x  |  C:\a b\x.exe -x  |  x.exe -x }
procedure SplitWinCmd(const Cmd: string; out Exe, Args: string);
var
  t, lo: string;
  p: Integer;
begin
  t := Trim(Cmd);
  Exe := t;
  Args := '';
  if t = '' then
    Exit;
  if t[1] = '"' then
  begin
    p := PosEx('"', t, 2);
    if p > 0 then
    begin
      Exe := Copy(t, 2, p - 2);
      Args := Trim(Copy(t, p + 1, MaxInt));
    end
    else
      Exe := Copy(t, 2, MaxInt);
    Exit;
  end;
  lo := LowerCase(t);
  for p := 1 to Length(lo) - 3 do
    if (Copy(lo, p, 4) = '.exe') and ((p + 4 > Length(lo)) or (lo[p + 4] in [' ', #9, ','])) then   {noi18n}
    begin
      Exe := Copy(t, 1, p + 3);
      Args := Trim(Copy(t, p + 5, MaxInt));
      Exit;
    end;
  p := Pos(' ', t);
  if p > 0 then
  begin
    Exe := Copy(t, 1, p - 1);
    Args := Trim(Copy(t, p + 1, MaxInt));
  end;
end;

function NormWin(const P: string): string;
begin
  Result := LowerCase(StringReplace(Trim(P), '/', '\', [rfReplaceAll]));
  while (Result <> '') and (Result[Length(Result)] = '\') do
    SetLength(Result, Length(Result) - 1);
end;

function UnderWin(const FileLo, DirLo: string): Boolean;
begin
  Result := (DirLo <> '') and StartsStr(DirLo + '\', FileLo);
end;

function DirectlyIn(const FileLo, DirLo: string): Boolean;
begin
  Result := UnderWin(FileLo, DirLo) and (PosEx('\', FileLo, Length(DirLo) + 2) = 0);
end;

function WinSuspectWhy(const Cmd: string; const D: TWinDirs; out Exe: string): string;
var
  args, e, a, base, ext, tok: string;
  toks: TStringArray;
  sysLo: string;
begin
  Result := '';
  SplitWinCmd(Cmd, Exe, args);
  e := NormWin(Exe);
  a := LowerCase(args);
  base := ExtractFileName(StringReplace(e, '\', '/', [rfReplaceAll]));
  ext := ExtractFileExt(base);
  base := ChangeFileExt(base, '');
  sysLo := NormWin(D.SystemRoot);
  // trình chạy tập lệnh
  if (base = 'wscript') or (base = 'cscript') or (base = 'mshta') then   {noi18n}
    AddWhy(Result, Format(_('chạy tập lệnh qua %s'), [base + '.exe']))   {noi18n}
  else if (ext = '.vbs') or (ext = '.vbe') or (ext = '.js') or (ext = '.jse') or (ext = '.wsf') or (ext = '.hta') then   {noi18n}
    AddWhy(Result, Format(_('chạy tập lệnh qua %s'), ['Windows Script Host']))   {noi18n}
  else if (base = 'powershell') or (base = 'pwsh') then   {noi18n}
  begin
    toks := StringReplace(a, '/', '-', [rfReplaceAll]).Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
    for tok in toks do
      if (tok = '-ec') or ((Length(tok) >= 2) and StartsStr(tok, '-encodedcommand')) then   {noi18n}
      begin
        AddWhy(Result, _('PowerShell chạy lệnh đã mã hoá (-EncodedCommand)'));
        Break;
      end;
  end
  else if base = 'rundll32' then   {noi18n}
  begin
    if ((D.AppData <> '') and (Pos(NormWin(D.AppData) + '\', a) > 0)) or
       ((D.LocalAppData <> '') and (Pos(NormWin(D.LocalAppData) + '\', a) > 0)) or
       ((D.Temp <> '') and (Pos(NormWin(D.Temp) + '\', a) > 0)) then
      AddWhy(Result, _('rundll32 nạp tệp trong AppData / thư mục tạm'));
  end;
  // vị trí tệp chạy
  if UnderWin(e, NormWin(D.Temp)) or (Pos('\temp\', e) > 0) then   {noi18n}
    AddWhy(Result, _('chạy từ thư mục tạm'))
  else if DirectlyIn(e, NormWin(D.AppData)) or DirectlyIn(e, NormWin(D.LocalAppData)) then
    AddWhy(Result, _('nằm thẳng trong AppData, không trong thư mục của nhà phát hành'))
  else if UnderWin(e, NormWin(D.Public)) then
    AddWhy(Result, _('chạy từ thư mục Public (mọi tài khoản đều ghi được)'))
  else if DirectlyIn(e, NormWin(D.ProgramData)) then
    AddWhy(Result, _('nằm thẳng trong ProgramData, không trong thư mục của nhà phát hành'));
  // tên ngẫu nhiên – chỉ xét tệp ở chỗ tài khoản ghi được (AppData, Temp, Public, ProgramData)
  if not UnderWin(e, sysLo) and (UnderWin(e, NormWin(D.AppData)) or UnderWin(e, NormWin(D.LocalAppData)) or
    UnderWin(e, NormWin(D.Temp)) or UnderWin(e, NormWin(D.Public)) or UnderWin(e, NormWin(D.ProgramData))) and
    LooksRandomName(base) then
    AddWhy(Result, _('tên tệp trông như ngẫu nhiên'));
end;

{ Exec=… trong .desktop: bỏ "env A=B", mã %f/%u, dấu nháy }
function UnixSuspectWhy(const Cmd, Home: string; out Exe: string): string;
var
  toks: TStringArray;
  i: Integer;
  h: string;
begin
  Result := '';
  Exe := '';
  toks := Trim(Cmd).Split([' ', #9], '"', '"', TStringSplitOptions.ExcludeEmpty);
  i := 0;
  if (i < Length(toks)) and (toks[i] = 'env') then   {noi18n}
  begin
    Inc(i);
    while (i < Length(toks)) and (Pos('=', toks[i]) > 0) do
      Inc(i);
  end;
  if i >= Length(toks) then
    Exit;
  Exe := AnsiDequotedStr(toks[i], '"');
  if (Exe = 'sh') or (Exe = 'bash') or (Exe = '/bin/sh') or (Exe = '/bin/bash') then   {noi18n}
    // sh -c "…/tmp/x" – xem cả lệnh
    if (i + 2 < Length(toks)) and (toks[i + 1] = '-c') then   {noi18n}
      Exe := AnsiDequotedStr(Trim(toks[i + 2]), '"');
  h := ExcludeTrailingPathDelimiter(Home);
  if (h <> '') and StartsStr(h + '/.cache/', Exe) then   {noi18n}
    AddWhy(Result, _('chạy từ thư mục bộ nhớ đệm (.cache)'))
  else if StartsStr('/tmp/', Exe) or StartsStr('/var/tmp/', Exe) or StartsStr('/dev/shm/', Exe) then   {noi18n}
    AddWhy(Result, _('chạy từ thư mục tạm'));
  if (Exe <> '') and (Exe[1] = '/') and not FileExists(Exe) then
    AddWhy(Result, _('tệp không còn'));
end;

{$IFDEF WINDOWS}
{ ---------- Windows ---------- }

type
  TWinTrustFileInfo = record
    cbStruct: DWORD;
    pcwszFilePath: PWideChar;
    hFile: THandle;
    pgKnownSubject: PGUID;
  end;
  TWinTrustData = record
    cbStruct: DWORD;
    pPolicyCallbackData, pSIPClientData: Pointer;
    dwUIChoice, fdwRevocationChecks, dwUnionChoice: DWORD;
    pFile: Pointer;
    dwStateAction: DWORD;
    hWVTStateData: THandle;
    pwszURLReference: PWideChar;
    dwProvFlags, dwUIContext: DWORD;
    pSignatureSettings: Pointer;
  end;

const
  WINTRUST_ACTION_GENERIC_VERIFY_V2: TGUID = '{00AAC56B-CD44-11D0-8CC2-00C04FC295EE}';   {noi18n}
  TRUST_E_NOSIGNATURE = LongInt($800B0100);

function WinVerifyTrust(hwnd: HWND; const ActionID: TGUID; pWVTData: Pointer): LongInt; stdcall; external 'wintrust.dll';   {noi18n}

{ chỉ báo "không có chữ ký" khi chắc chắn không có (không tính chữ ký hết hạn / không kiểm tra được) }
function IsUnsigned(const FN: string): Boolean;
var
  fi: TWinTrustFileInfo;
  wd: TWinTrustData;
  w: UnicodeString;
  r: LongInt;
begin
  w := UTF8Decode(FN);
  fi := Default(TWinTrustFileInfo);
  fi.cbStruct := SizeOf(fi);
  fi.pcwszFilePath := PWideChar(w);
  wd := Default(TWinTrustData);
  wd.cbStruct := SizeOf(wd);
  wd.dwUIChoice := 2;            // WTD_UI_NONE
  wd.fdwRevocationChecks := 0;   // WTD_REVOKE_NONE
  wd.dwUnionChoice := 1;         // WTD_CHOICE_FILE
  wd.pFile := @fi;
  wd.dwStateAction := 1;         // WTD_STATEACTION_VERIFY
  wd.dwProvFlags := $1000;       // WTD_CACHE_ONLY_URL_RETRIEVAL – không lên mạng
  r := WinVerifyTrust(HWND(INVALID_HANDLE_VALUE), WINTRUST_ACTION_GENERIC_VERIFY_V2, @wd);
  wd.dwStateAction := 2;         // WTD_STATEACTION_CLOSE
  WinVerifyTrust(HWND(INVALID_HANDLE_VALUE), WINTRUST_ACTION_GENERIC_VERIFY_V2, @wd);
  Result := r = TRUST_E_NOSIGNATURE;
end;

function ExpandEnv(const S: string): string;
var
  w: UnicodeString;
  buf: array of WideChar;
  n: DWORD;
begin
  Result := S;
  if Pos('%', S) = 0 then
    Exit;
  w := UTF8Decode(S);
  SetLength(buf, 32768);
  n := ExpandEnvironmentStringsW(PWideChar(w), @buf[0], Length(buf));
  if (n > 0) and (n <= DWORD(Length(buf))) then
    Result := UTF8Encode(UnicodeString(PWideChar(@buf[0])));
end;

{ đầu ra schtasks ở bảng mã OEM → UTF-8 }
function OemToUtf8(const S: string): string;
var
  n: Integer;
  w: UnicodeString;
begin
  Result := S;
  if S = '' then
    Exit;
  n := MultiByteToWideChar(CP_OEMCP, 0, PChar(S), Length(S), nil, 0);
  if n <= 0 then
    Exit;
  SetLength(w, n);
  MultiByteToWideChar(CP_OEMCP, 0, PChar(S), Length(S), PWideChar(w), n);
  Result := UTF8Encode(w);
end;

function WinDirs: TWinDirs;
begin
  Result.AppData := EnvUtf8('APPDATA');   {noi18n}
  Result.LocalAppData := EnvUtf8('LOCALAPPDATA');   {noi18n}
  Result.Temp := ExcludeTrailingPathDelimiter(EnvUtf8('TEMP'));   {noi18n}
  Result.Public := EnvUtf8('PUBLIC');   {noi18n}
  Result.ProgramData := EnvUtf8('PROGRAMDATA');   {noi18n}
  Result.SystemRoot := EnvUtf8('SystemRoot');   {noi18n}
end;

function MpCmdRun: string;
var
  pf: string;
begin
  pf := EnvUtf8('ProgramW6432');   {noi18n}
  if pf = '' then
    pf := EnvUtf8('ProgramFiles');   {noi18n}
  Result := IncludeTrailingPathDelimiter(pf) + 'Windows Defender\MpCmdRun.exe';   {noi18n}
  if not FileExists(Result) then
    Result := '';
end;

function PowerShell(const Script: string; out Output: string; TimeoutMs: Integer): Integer;
var
  ps: string;
begin
  ps := FindTool('powershell');   {noi18n}
  if ps = '' then
    ps := EnvUtf8('SystemRoot') + '\System32\WindowsPowerShell\v1.0\powershell.exe';   {noi18n}
  if not FileExists(ps) then
  begin
    Output := _('Không tìm thấy PowerShell.');
    Exit(-1);
  end;
  // không dùng dấu nháy kép trong Script – tham số dòng lệnh Windows bao bằng nháy kép
  Result := RunCapture(ps, ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-Command',   {noi18n}
    '[Console]::OutputEncoding=[Text.Encoding]::UTF8; ' + Script], Output, TimeoutMs);   {noi18n}
end;

{ lấy phần JSON (bỏ dòng cảnh báo trước đó nếu có) }
function JsonPart(const S: string): string;
var
  p, q: Integer;
begin
  p := Pos('{', S);
  q := Pos('[', S);
  if (q > 0) and ((p = 0) or (q < p)) then
    p := q;
  if p = 0 then
    Exit('');
  Result := Copy(S, p, MaxInt);
end;

function NeedsAdmin(const Output: string): Boolean;
begin
  Result := ContainsText(Output, 'denied') or ContainsText(Output, '0x80070005') or   {noi18n}
    ContainsText(Output, 'PermissionDenied') or ContainsText(Output, 'administrator');   {noi18n}
end;
{$ENDIF}

{$IFNDEF WINDOWS}
{ clamscan / freshclam; biến môi trường TCK_CLAMSCAN / TCK_FRESHCLAM thay đường dẫn (thử) }
function ClamTool(const Base, EnvName: string): string;
begin
  Result := EnvUtf8(EnvName);
  if (Result <> '') and FileExists(Result) then
    Exit;
  Result := FindTool(Base);
  {$IFDEF LINUX}
  if Result = '' then
    for Result in ['/usr/bin/' + Base, '/usr/local/bin/' + Base] do   {noi18n}
      if FileExists(Result) then
        Exit;
  Result := FindTool(Base);
  {$ENDIF}
end;
{$ENDIF}

{ ---------- trạng thái ---------- }

function AvStatus: TAvStatus;
{$IFDEF WINDOWS}
const
  PS_STATUS =
    '$e=''''; $s=$null; $p=0; $o=@(); ' +   {noi18n}
    'try { $s=Get-MpComputerStatus -ErrorAction Stop | Select-Object AMRunningMode,RealTimeProtectionEnabled,' +   {noi18n}
    'AntivirusSignatureVersion,AntivirusSignatureAge,QuickScanEndTime,FullScanEndTime } catch { $e=$_.Exception.Message }; ' +   {noi18n}
    'try { $p=[int](Get-MpPreference -ErrorAction Stop).PUAProtection } catch {}; ' +   {noi18n}
    'try { $o=@(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop | ' +   {noi18n}
    'Select-Object displayName,productState) } catch {}; ' +   {noi18n}
    '[pscustomobject]@{Status=$s; Pua=$p; Av=$o; Err=$e} | ConvertTo-Json -Depth 4 -Compress';   {noi18n}
var
  o: string;
{$ENDIF}
{$IFDEF DARWIN}
const
  XP_PLIST = '/Library/Apple/System/Library/CoreServices/XProtect.bundle/Contents/Info.plist';   {noi18n}
var
  sl: TStringList;
  i: Integer;
  ln: string;
{$ENDIF}
{$IFDEF LINUX}
var
  exe, o: string;
{$ENDIF}
begin
  InitStatus(Result);
  {$IFDEF WINDOWS}
  if PowerShell(PS_STATUS, o, STATUS_MS) < 0 then
    Result.Err := FirstLine(o)
  else
    ParseDefenderStatus(JsonPart(o), Result);
  if (Result.Engine = aeDefender) and (MpCmdRun = '') then
    Result.Err := _('Không tìm thấy MpCmdRun.exe của Microsoft Defender.');
  {$ENDIF}
  {$IFDEF DARWIN}
  if FileExists(XP_PLIST) then
  begin
    Result.Engine := aeXProtect;
    Result.Name := 'XProtect';   {noi18n}
    Result.RealTime := True;
    Result.SigAge := DaysSince(FileDateToDateTime(FileAge(XP_PLIST)));
    sl := TStringList.Create;
    try
      try
        sl.LoadFromFile(XP_PLIST);
      except
      end;
      for i := 0 to sl.Count - 2 do
        if Pos('<key>CFBundleShortVersionString</key>', sl[i]) > 0 then   {noi18n}
        begin
          ln := Trim(sl[i + 1]);
          ln := StringReplace(StringReplace(ln, '<string>', '', []), '</string>', '', []);   {noi18n}
          Result.SigVersion := Trim(ln);
          Break;
        end;
    finally
      sl.Free;
    end;
  end
  else
    Result.Err := _('Không đọc được thông tin XProtect.');
  {$ENDIF}
  {$IFDEF LINUX}
  exe := ClamTool('clamscan', 'TCK_CLAMSCAN');   {noi18n}
  if exe = '' then
  begin
    Result.Err := _('Linux không có trình quét đi kèm; có thể cài ClamAV (gói clamav) để quét theo yêu cầu.');
    Exit;
  end;
  if RunCapture(exe, ['--version'], o, STATUS_MS) <> 0 then   {noi18n}
    Result.Err := FirstLine(o)
  else
    ParseClamVersion(o, Result);
  {$ENDIF}
end;

function AvThreats(Days: Integer): TAvThreats;
{$IFDEF WINDOWS}
var
  o: string;
{$ENDIF}
begin
  Result := nil;
  {$IFDEF WINDOWS}
  if Days <= 0 then
    Days := 90;
  if PowerShell(
    '$t=@{}; try { Get-MpThreat -ErrorAction Stop | ForEach-Object { $t[[string]$_.ThreatID]=$_ } } catch {}; ' +   {noi18n}
    '$since=(Get-Date).AddDays(-' + IntToStr(Days) + '); ' +   {noi18n}
    '$r=@(Get-MpThreatDetection -ErrorAction SilentlyContinue | Where-Object { $_.InitialDetectionTime -ge $since } | ' +   {noi18n}
    'ForEach-Object { $x=$t[[string]$_.ThreatID]; [pscustomobject]@{Id=[string]$_.ThreatID; Name=$x.ThreatName; ' +   {noi18n}
    'Sev=[int]$x.SeverityID; Status=[int]$_.ThreatStatusID; Ok=$_.ActionSuccess; Res=@($_.Resources); ' +   {noi18n}
    'When=$_.InitialDetectionTime.ToUniversalTime().ToString(''o'')} } | Sort-Object When -Descending); ' +   {noi18n}
    'ConvertTo-Json -InputObject $r -Depth 3 -Compress', o, STATUS_MS) = 0 then   {noi18n}
    Result := ParseDefenderThreats(JsonPart(o));
  {$ENDIF}
end;

{ ---------- quét ---------- }

type
  TScanSink = class
    Log: string;
    Fwd: TLineEvent;
    procedure Line(const S: string);
  end;

procedure TScanSink.Line(const S: string);
begin
  if Length(Log) < 4 * 1024 * 1024 then
    Log := Log + S + LineEnding;
  if Assigned(Fwd) then
    Fwd(S);
end;

{ chạy và chờ; False khi huỷ / quá giờ (Err đã điền) }
function RunScanner(const Exe: string; Args: TStrings; TimeoutMs: Int64; Cancel: PBoolean; Sink: TScanSink;
  out ExitCode: Integer; out Err: string): Boolean;
var
  lp: TLineProcess;
  t: QWord;
begin
  Result := False;
  ExitCode := -1;
  Err := '';
  lp := TLineProcess.Create(Exe, Args);
  try
    lp.OnLine := @Sink.Line;
    try
      lp.Start;
    except
      on E: Exception do
      begin
        Err := E.Message;
        Exit;
      end;
    end;
    t := GetTickCount64;
    while lp.Pump do
    begin
      if (Cancel <> nil) and Cancel^ then
      begin
        lp.Stop(3000);
        Err := _('Đã huỷ quét.');
        Exit;
      end;
      if GetTickCount64 - t > QWord(TimeoutMs) then
      begin
        lp.Stop(3000);
        Err := _('Quá thời gian chờ.');
        Exit;
      end;
      Sleep(50);
    end;
    ExitCode := lp.ExitCode;
    Result := True;
  finally
    lp.Free;
  end;
end;

function AvScan(Kind: TAvScanKind; const Path: string; Cancel: PBoolean; out Found: Integer; out Log, Err: string;
  OnLine: TLineEvent): Boolean;
{$IFNDEF WINDOWS}
const
  QUICK_DIRS: array[0..4] of string = ('~/Downloads', '~/Desktop', '~/.local/bin', '~/.config/autostart', '/tmp');   {noi18n}
{$ENDIF}
var
  sink: TScanSink;
  args: TStringList;
  exe: string;
  code: Integer;
  limit: Int64;
  {$IFDEF WINDOWS}
  o: string;
  {$ELSE}
  home, d: string;
  {$ENDIF}
begin
  Result := False;
  Found := -1;
  Log := '';
  Err := '';
  if (Kind = askCustom) and (Trim(Path) = '') then
  begin
    Err := _('Cần chọn thư mục hoặc tệp để quét.');
    Exit;
  end;
  sink := TScanSink.Create;
  args := TStringList.Create;
  try
    sink.Fwd := OnLine;
    {$IFDEF WINDOWS}
    if Kind = askOffline then
    begin
      // khởi động lại máy để quét trước khi Windows chạy – nơi gọi đã hỏi người dùng
      code := PowerShell('Start-MpWDOScan -ErrorAction Stop', o, 60000);   {noi18n}
      Log := o;
      if code = 0 then
      begin
        Found := 0;
        Exit(True);
      end;
      if NeedsAdmin(o) then
        Err := _('Cần quyền quản trị – bấm Chạy quyền quản trị rồi thử lại.')
      else
        Err := FirstLine(o);
      Exit;
    end;
    exe := MpCmdRun;
    if exe = '' then
    begin
      Err := _('Không tìm thấy MpCmdRun.exe của Microsoft Defender.');
      Exit;
    end;
    args.Add('-Scan');   {noi18n}
    args.Add('-ScanType');   {noi18n}
    case Kind of
      askQuick: args.Add('1');
      askFull: args.Add('2');
    else
      begin
        args.Add('3');
        args.Add('-File');   {noi18n}
        args.Add(ExpandFileName(Path));
      end;
    end;
    if Kind = askQuick then
      limit := QUICK_MS
    else
      limit := FULL_MS;
    if not RunScanner(exe, args, limit, Cancel, sink, code, Err) then
    begin
      // MpCmdRun chỉ nhờ dịch vụ Defender quét – dừng cả lượt quét đó
      RunCapture(exe, ['-Scan', '-Cancel'], o, 30000);   {noi18n}
      Log := sink.Log;
      Exit;
    end;
    Log := sink.Log;
    Found := ParseMpScan(Log);
    // 0 = không có mối đe doạ, 2 = có mối đe doạ (Defender đã xử lý theo chính sách)
    if (code <> 0) and (code <> 2) and (Found <= 0) then
    begin
      Found := -1;
      Err := Format(_('Công cụ quét báo lỗi (mã %d).'), [code]) + ' ' + FirstLine(Log);
      Exit;
    end;
    if (code = 2) and (Found <= 0) then
      Found := 1;
    if Found < 0 then
      Found := 0;
    Result := True;
    {$ELSE}
    if Kind = askOffline then
    begin
      Err := _('Quét ngoại tuyến chỉ có trên Windows (Microsoft Defender).');
      Exit;
    end;
    exe := ClamTool('clamscan', 'TCK_CLAMSCAN');   {noi18n}
    if exe = '' then
    begin
      {$IFDEF DARWIN}
      Err := _('macOS tự quét bằng XProtect, không có lệnh quét thủ công. Có thể cài ClamAV để quét theo yêu cầu.');
      {$ELSE}
      Err := _('Linux không có trình quét đi kèm; có thể cài ClamAV (gói clamav) để quét theo yêu cầu.');
      {$ENDIF}
      Exit;
    end;
    // CHỈ BÁO: không --remove / --move / --copy
    args.Add('-r');   {noi18n}
    args.Add('--infected');   {noi18n}
    home := ExcludeTrailingPathDelimiter(GetUserDir);
    case Kind of
      askQuick:
        for d in QUICK_DIRS do
          if DirectoryExists(IfThen(d[1] = '~', home + Copy(d, 2, MaxInt), d)) then
            args.Add(IfThen(d[1] = '~', home + Copy(d, 2, MaxInt), d));
      askFull: args.Add(home);
    else
      args.Add(ExpandFileName(Path));   // đường dẫn tuyệt đối – không bị hiểu nhầm là tuỳ chọn
    end;
    if args.Count = 2 then
      args.Add(home);
    if Kind = askQuick then
      limit := QUICK_MS
    else
      limit := FULL_MS;
    if not RunScanner(exe, args, limit, Cancel, sink, code, Err) then
    begin
      Log := sink.Log;
      Exit;
    end;
    Log := sink.Log;
    // 0 = sạch, 1 = có tệp nhiễm, 2 = lỗi (có thể vẫn quét được phần lớn – VD không đọc được vài tệp)
    Found := ParseClamScan(Log);
    if (code = 1) and (Found = 0) then
      Found := 1;
    if (code <> 0) and (code <> 1) and not ContainsText(Log, 'SCAN SUMMARY') then   {noi18n}
    begin
      Found := -1;
      Err := Format(_('Công cụ quét báo lỗi (mã %d).'), [code]) + ' ' + FirstLine(Log);
      Exit;
    end;
    Result := True;
    {$ENDIF}
  finally
    args.Free;
    sink.Free;
  end;
end;

function AvUpdateSignatures(out Err: string): Boolean;
var
  o, exe: string;
  code: Integer;
begin
  Result := False;
  Err := '';
  {$IFDEF WINDOWS}
  exe := MpCmdRun;
  if exe = '' then
  begin
    Err := _('Không tìm thấy MpCmdRun.exe của Microsoft Defender.');
    Exit;
  end;
  code := RunCapture(exe, ['-SignatureUpdate'], o, UPDATE_MS);   {noi18n}
  Result := code = 0;
  if not Result then
    if NeedsAdmin(o) then
      Err := _('Cần quyền quản trị – bấm Chạy quyền quản trị rồi thử lại.')
    else
      Err := Format(_('Công cụ quét báo lỗi (mã %d).'), [code]) + ' ' + FirstLine(o);
  {$ELSE}
  {$IFDEF DARWIN}
  Err := _('XProtect tự cập nhật qua Cập nhật phần mềm của macOS.');
  Exit;
  {$ENDIF}
  exe := ClamTool('freshclam', 'TCK_FRESHCLAM');   {noi18n}
  if exe = '' then
  begin
    Err := _('Linux không có trình quét đi kèm; có thể cài ClamAV (gói clamav) để quét theo yêu cầu.');
    Exit;
  end;
  code := RunCapture(exe, [], o, UPDATE_MS);
  Result := code = 0;
  if not Result then
    if ContainsText(o, 'Permission denied') or ContainsText(o, 'Can''t') or ContainsText(o, 'locked') then   {noi18n}
      Err := _('freshclam cần quyền quản trị (sudo) hoặc dịch vụ clamav-freshclam đang tự cập nhật.')
    else
      Err := Format(_('Công cụ quét báo lỗi (mã %d).'), [code]) + ' ' + FirstLine(o);
  {$ENDIF}
end;

function AvEnablePua(out Err: string): Boolean;
{$IFDEF WINDOWS}
var
  o: string;
{$ENDIF}
begin
  Result := False;
  Err := '';
  {$IFDEF WINDOWS}
  PowerShell('try { Set-MpPreference -PUAProtection Enabled -ErrorAction Stop } catch { Write-Output $_.Exception.Message }; ' +   {noi18n}
    'Write-Output (''PUA='' + [int](Get-MpPreference).PUAProtection)', o, STATUS_MS);   {noi18n}
  Result := Pos('PUA=1', o) > 0;   {noi18n}
  if not Result then
    if NeedsAdmin(o) then
      Err := _('Cần quyền quản trị – bấm Chạy quyền quản trị rồi thử lại.')
    else
      Err := Format(_('Không bật được chặn ứng dụng không mong muốn (PUA): %s'), [FirstLine(o)]);
  {$ELSE}
  Err := _('Chỉ có với Microsoft Defender trên Windows.');
  {$ENDIF}
end;

function AvOpenSecurityApp: Boolean;
begin
  {$IFDEF WINDOWS}
  Result := ShellExecuteW(0, 'open', 'windowsdefender://threat/', nil, nil, SW_SHOWNORMAL) > 32;   {noi18n}
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

{ ---------- mục khởi động ---------- }

procedure AddSuspect(var L: TSuspects; const Name, Cmd, Path, Why, Where: string);
var
  n: Integer;
begin
  n := Length(L);
  SetLength(L, n + 1);
  L[n].Name := Name;
  L[n].Command := Cmd;
  L[n].Path := Path;
  L[n].Why := Why;
  L[n].Where := Where;
end;

{$IFDEF WINDOWS}
{ lý do đầy đủ (gồm kiểm tra tệp còn không / chữ ký) cho một lệnh Windows }
function WinWhy(const Cmd: string; const D: TWinDirs; out Exe: string): string;
var
  e, lo: string;
begin
  Result := WinSuspectWhy(ExpandEnv(Cmd), D, Exe);
  e := Exe;
  if (Length(e) > 2) and (e[2] = ':') then
  begin
    if not FileExists(e) then
      AddWhy(Result, _('tệp không còn'))
    else
    begin
      lo := NormWin(e);
      // chỉ kiểm tra chữ ký cho tệp ở chỗ tài khoản ghi được (AppData, Temp, Public, ProgramData)
      if (UnderWin(lo, NormWin(D.AppData)) or UnderWin(lo, NormWin(D.LocalAppData)) or UnderWin(lo, NormWin(D.Temp)) or
        UnderWin(lo, NormWin(D.Public)) or UnderWin(lo, NormWin(D.ProgramData))) and
        SameText(ExtractFileExt(e), '.exe') and IsUnsigned(e) then   {noi18n}
        AddWhy(Result, _('không có chữ ký số'));
    end;
  end;
end;

{ CSV một dòng, có dấu nháy kép }
function CsvFields(const Line: string): TStringArray;
var
  i, n: Integer;
  cur: string;
  q: Boolean;
begin
  Result := nil;
  cur := '';
  q := False;
  i := 1;
  while i <= Length(Line) do
  begin
    if Line[i] = '"' then
    begin
      if q and (i < Length(Line)) and (Line[i + 1] = '"') then
      begin
        cur := cur + '"';
        Inc(i);
      end
      else
        q := not q;
    end
    else if (Line[i] = ',') and not q then
    begin
      n := Length(Result);
      SetLength(Result, n + 1);
      Result[n] := cur;
      cur := '';
    end
    else
      cur := cur + Line[i];
    Inc(i);
  end;
  n := Length(Result);
  SetLength(Result, n + 1);
  Result[n] := cur;
end;

{ schtasks /query /fo csv /v – cột cố định (tên cột dịch theo ngôn ngữ Windows): 1 TaskName, 8 Task To Run }
procedure ScanTasks(var L: TSuspects; const D: TWinDirs);
var
  o, hdr, why, exe, task, cmd: string;
  sl, seen: TStringList;
  f: TStringArray;
  i: Integer;
begin
  if RunCapture('schtasks', ['/query', '/fo', 'csv', '/v'], o, 60000) <> 0 then   {noi18n}
    Exit;
  o := OemToUtf8(o);
  sl := TStringList.Create;
  seen := TStringList.Create;
  try
    seen.Sorted := True;
    sl.Text := o;
    hdr := '';
    for i := 0 to sl.Count - 1 do
    begin
      if Trim(sl[i]) = '' then
        Continue;
      if hdr = '' then
      begin
        hdr := sl[i];
        Continue;
      end;
      if sl[i] = hdr then
        Continue;   // mỗi thư mục tác vụ lặp lại dòng tiêu đề
      f := CsvFields(sl[i]);
      if Length(f) < 9 then
        Continue;
      task := f[1];
      cmd := Trim(f[8]);
      if StartsText('\Microsoft\', task) or (cmd = '') or (Pos('\', cmd) = 0) and (Pos('.', cmd) = 0) then   {noi18n}
        Continue;   // tác vụ của Windows / COM handler
      if seen.IndexOf(task + #9 + cmd) >= 0 then
        Continue;
      seen.Add(task + #9 + cmd);
      why := WinWhy(cmd, D, exe);
      if why <> '' then
        AddSuspect(L, task, cmd, exe, why, _('Tác vụ theo lịch'));
    end;
  finally
    seen.Free;
    sl.Free;
  end;
end;
{$ENDIF}

function StartupSuspects: TSuspects;
var
  items: TStartupItems;
  it: TStartupItem;
  why, exe: string;
  {$IFDEF WINDOWS}
  d: TWinDirs;
  {$ENDIF}
begin
  Result := nil;
  items := ListStartup;
  {$IFDEF WINDOWS}
  d := WinDirs;
  for it in items do
  begin
    why := WinWhy(it.Command, d, exe);
    if why <> '' then
      AddSuspect(Result, it.Name, it.Command, exe, why, it.Where);
  end;
  ScanTasks(Result, d);
  {$ELSE}
  {$IFDEF LINUX}
  for it in items do
  begin
    why := UnixSuspectWhy(it.Command, GetUserDir, exe);
    if why <> '' then
      AddSuspect(Result, it.Name, it.Command, it.Path, why, it.Where);
  end;
  {$ENDIF}
  {$ENDIF}
end;

end.
