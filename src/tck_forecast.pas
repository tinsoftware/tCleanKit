unit tck_forecast;

{ Dự báo dung lượng: mỗi ngày ghi chỗ trống / tổng của từng ổ cứng (tck_jobs.Disks) vào DataDir/space-history.tsv
  (`yyyy-mm-dd<TAB>ổ<TAB>trống<TAB>tổng`, giữ tối đa 400 ngày, ghi nguyên tử tệp tạm → ReplaceFileWith), rồi ước lượng xu hướng
  bằng bình phương tối thiểu trên 30 ngày gần nhất. Cần ≥ 5 mẫu trải ≥ 5 ngày khác nhau; ít hơn → DaysLeft = -1 (chưa đủ dữ liệu).
  Chỉ đọc ổ đĩa, không xoá gì; không bao giờ ném lỗi ra ngoài. Không phụ thuộc LCL. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TDriveForecast = record
    Drive: string;
    Free, Total: Int64;
    SlopePerDay: Double;   // bytes/day change of free space (negative = filling up)
    DaysLeft: Integer;     // estimated days until full; -1 = not filling / not enough data
    Samples: Integer;      // number of daily samples used
  end;
  TDriveForecasts = array of TDriveForecast;

{ append today's free/total for every fixed drive (tck_jobs.Disks) to DataDir/space-history.tsv if not already recorded today;
  keep at most 400 days; never raises }
procedure ForecastRecord;
{ least-squares slope over the last 30 days per drive; needs ≥ 5 samples spanning ≥ 5 days, else DaysLeft = -1 }
function ForecastAll: TDriveForecasts;
{ True when the system drive (Windows %SystemDrive%, else '/') is estimated full within WarnDays or already < 10 % free; Msg translated }
function ForecastWarning(out Msg: string; WarnDays: Integer = 30): Boolean;

const
  FORECAST_FILE = 'space-history.tsv';   {noi18n}
  FORECAST_KEEP_DAYS = 400;
  FORECAST_WINDOW = 30;
  FORECAST_MIN_SAMPLES = 5;
  FORECAST_MAX_DAYS = 3650;   // xa hơn 10 năm coi như không đầy (nhiễu)

implementation

uses
  {$IFDEF UNIX}BaseUnix, Unix,{$ENDIF}
  Math, tck_sys, tck_i18n, tck_jobs;

{ DiskFreeOf('/') của tck_sys bỏ dấu "/" cuối thành '' → không đọc được gốc; Unix đọc thẳng fpStatFS }
function FreeOf(const Dir: string; out Total: Int64): Int64;
{$IFDEF UNIX}
var
  st: TStatFs;
{$ENDIF}
begin
  {$IFDEF UNIX}
  if Dir = '/' then
  begin
    Total := 0;
    Result := -1;
    if fpStatFS(PChar('/'), @st) = 0 then
    begin
      Result := Int64(st.bavail) * Int64(st.bsize);
      Total := Int64(st.blocks) * Int64(st.bsize);
    end;
    Exit;
  end;
  {$ENDIF}
  Result := DiskFreeOf(Dir, Total);
end;

type
  TSample = record
    Day: Integer;      // số ngày (Trunc(TDateTime))
    Drive: string;
    Free, Total: Int64;
  end;
  TSamples = array of TSample;

function HistFile: string;
begin
  Result := DataDir + FORECAST_FILE;
end;

function ParseDay(const S: string; out Day: Integer): Boolean;
var
  y, m, d: Integer;
  dt: TDateTime;
begin
  Result := (Length(S) = 10) and (S[5] = '-') and (S[8] = '-') and
    TryStrToInt(Copy(S, 1, 4), y) and TryStrToInt(Copy(S, 6, 2), m) and TryStrToInt(Copy(S, 9, 2), d) and
    TryEncodeDate(y, m, d, dt);
  if Result then
    Day := Trunc(dt)
  else
    Day := 0;
end;

function ParseLine(const L: string; out Sm: TSample): Boolean;
var
  p: TStringArray;
begin
  Result := False;
  p := L.Split([#9]);
  if Length(p) < 4 then
    Exit;
  Sm.Drive := p[1];
  Result := (Sm.Drive <> '') and ParseDay(p[0], Sm.Day) and TryStrToInt64(p[2], Sm.Free) and
    TryStrToInt64(p[3], Sm.Total) and (Sm.Free >= 0) and (Sm.Total > 0);
end;

function ReadLines: TStringList;
begin
  Result := TStringList.Create;
  try
    if FileExists(HistFile) then
      Result.LoadFromFile(HistFile);
  except
    Result.Clear;
  end;
end;

procedure ForecastRecord;
var
  sl, outl: TStringList;
  sm: TSample;
  today, i: Integer;
  ds: string;
  d: TDiskInfo;
  have: Boolean;
  changed: Boolean;
  tmp: string;
  {$IFDEF UNIX}
  rf, rt: Int64;
  {$ENDIF}
begin
  sl := nil;
  outl := nil;
  try
    try
      today := Trunc(Date);
      ds := FormatDateTime('yyyy-mm-dd', Date);   {noi18n}
      sl := ReadLines;
      outl := TStringList.Create;
      changed := False;
      // giữ dòng hợp lệ trong 400 ngày gần nhất
      for i := 0 to sl.Count - 1 do
        if ParseLine(sl[i], sm) and (sm.Day > today - FORECAST_KEEP_DAYS) and (sm.Day <= today) then
          outl.Add(sl[i])
        else if Trim(sl[i]) <> '' then
          changed := True;
      for d in Disks do
      begin
        if (d.Path = '') or (Pos(#9, d.Path) > 0) or (Pos(#10, d.Path) > 0) or (Pos(#13, d.Path) > 0) then
          Continue;
        have := False;
        for i := 0 to outl.Count - 1 do
          if outl[i].StartsWith(ds + #9 + d.Path + #9) then
          begin
            have := True;
            Break;
          end;
        if have then
          Continue;
        outl.Add(ds + #9 + d.Path + #9 + IntToStr(d.Free) + #9 + IntToStr(d.Total));
        changed := True;
      end;
      {$IFDEF UNIX}
      // ổ hệ thống '/' luôn có mẫu (Disks có thể chỉ trả thư mục nhà) – ForecastWarning tra theo '/'
      have := False;
      for i := 0 to outl.Count - 1 do
        if outl[i].StartsWith(ds + #9'/'#9) then
          have := True;
      if not have then
      begin
        rf := FreeOf('/', rt);
        if (rf >= 0) and (rt > 0) then
        begin
          outl.Add(ds + #9'/'#9 + IntToStr(rf) + #9 + IntToStr(rt));
          changed := True;
        end;
      end;
      {$ENDIF}
      if not changed then
        Exit;
      ForceDirectories(DataDir);
      tmp := HistFile + '.' + IntToStr(GetProcessID) + '.tmp';   {noi18n}
      outl.SaveToFile(tmp);
      if not ReplaceFileWith(tmp, HistFile) then
        SysUtils.DeleteFile(tmp);
    except
      // không bao giờ ném lỗi – lịch sử dung lượng chỉ là phụ
    end;
  finally
    sl.Free;
    outl.Free;
  end;
end;

function ForecastAll: TDriveForecasts;
var
  sl: TStringList;
  all: TSamples;
  sm: TSample;
  drives: TStringList;
  i, j, k, today, n, last: Integer;
  f: TDriveForecast;
  sx, sy, sxx, sxy, x, den: Double;
  minD, maxD: Integer;
begin
  Result := nil;
  sl := nil;
  drives := TStringList.Create;
  try
    try
      today := Trunc(Date);
      sl := ReadLines;
      all := nil;
      for i := 0 to sl.Count - 1 do
        if ParseLine(sl[i], sm) and (sm.Day <= today) and (sm.Day > today - FORECAST_KEEP_DAYS) then
        begin
          // một mẫu mỗi ngày mỗi ổ – dòng sau thay dòng trước
          k := -1;
          for j := High(all) downto 0 do
            if (all[j].Day = sm.Day) and (all[j].Drive = sm.Drive) then
            begin
              k := j;
              Break;
            end;
          if k >= 0 then
            all[k] := sm
          else
          begin
            SetLength(all, Length(all) + 1);
            all[High(all)] := sm;
          end;
          if drives.IndexOf(sm.Drive) < 0 then
            drives.Add(sm.Drive);
        end;
      for i := 0 to drives.Count - 1 do
      begin
        f.Drive := drives[i];
        f.Free := -1;
        f.Total := 0;
        f.SlopePerDay := 0;
        f.DaysLeft := -1;
        f.Samples := 0;
        sx := 0; sy := 0; sxx := 0; sxy := 0;
        n := 0;
        last := Low(Integer);
        minD := High(Integer);
        maxD := Low(Integer);
        for sm in all do
        begin
          if sm.Drive <> f.Drive then
            Continue;
          if sm.Day >= last then
          begin
            last := sm.Day;
            f.Free := sm.Free;
            f.Total := sm.Total;
          end;
          if sm.Day <= today - FORECAST_WINDOW then
            Continue;
          x := sm.Day - today;
          sx := sx + x;
          sy := sy + sm.Free;
          sxx := sxx + x * x;
          sxy := sxy + x * sm.Free;
          Inc(n);
          minD := Min(minD, sm.Day);
          maxD := Max(maxD, sm.Day);
        end;
        f.Samples := n;
        if (n >= FORECAST_MIN_SAMPLES) and (maxD - minD + 1 >= FORECAST_MIN_SAMPLES) then
        begin
          den := n * sxx - sx * sx;
          if den > 0 then
          begin
            f.SlopePerDay := (n * sxy - sx * sy) / den;
            if (f.SlopePerDay < 0) and (f.Free >= 0) then
            begin
              x := f.Free / -f.SlopePerDay;
              if x <= FORECAST_MAX_DAYS then
                f.DaysLeft := Max(0, Floor(x));
            end;
          end;
        end;
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := f;
      end;
    except
      Result := nil;
    end;
  finally
    sl.Free;
    drives.Free;
  end;
end;

function SystemDriveKey: string;
begin
  {$IFDEF WINDOWS}
  Result := EnvUtf8('SystemDrive');
  if Result = '' then
    Result := 'C:';   {noi18n}
  Result := Result + '\';
  {$ELSE}
  Result := '/';
  {$ENDIF}
end;

function ForecastWarning(out Msg: string; WarnDays: Integer): Boolean;
var
  key: string;
  fc: TDriveForecasts;
  f: TDriveForecast;
  fr, tot: Int64;
  pct, i: Integer;
  found: Boolean;
begin
  Msg := '';
  Result := False;
  try
    key := SystemDriveKey;
    fc := ForecastAll;
    found := False;
    for i := 0 to High(fc) do
      if SameText(fc[i].Drive, key) then
      begin
        f := fc[i];
        found := True;
        Break;
      end;
    fr := FreeOf(key, tot);
    if ((fr < 0) or (tot <= 0)) and found then
    begin
      fr := f.Free;
      tot := f.Total;
    end;
    if (fr >= 0) and (tot > 0) then
    begin
      pct := Floor(fr * 100 / tot);
      if pct < 10 then
      begin
        Result := True;
        Msg := Format(_('Ổ hệ thống %s chỉ còn %s trống (%d %%).'), [key, HumanBytes(fr), pct]);
      end;
    end;
    if found and (f.DaysLeft >= 0) and (f.DaysLeft <= WarnDays) then
    begin
      Result := True;
      if Msg <> '' then
        Msg := Msg + ' ';
      Msg := Msg + Format(_('Theo xu hướng %d ngày qua (giảm khoảng %s mỗi ngày), ổ %s có thể đầy sau khoảng %d ngày.'),
        [FORECAST_WINDOW, HumanBytes(Round(-f.SlopePerDay)), key, f.DaysLeft]);
    end;
  except
    Msg := '';
    Result := False;
  end;
end;

end.
