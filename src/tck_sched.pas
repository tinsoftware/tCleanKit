{ tCleanKit – lịch dọn tự động (Pro – pfSchedule): Windows Task Scheduler (schtasks + XML: chỉ chạy khi máy rảnh, đang
  cắm sạc), Linux systemd user timer, macOS launchd. Tác vụ gọi bản dòng lệnh: tCleanKit-cli --auto – chỉ dọn quy
  tắc An toàn đang chọn, ghi lịch sử như lần dọn tay. Không phụ thuộc LCL. }
unit tck_sched;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  SCHED_TASK = 'tinsoftware\tCleanKit-auto';   {noi18n}

function CliPath: string;
{ tạo / thay lịch theo Store.Settings (SchedKind, SchedDay, SchedHour, SchedIdle, SchedAc) }
function SchedInstall(out Err: string): Boolean;
function SchedRemove(out Err: string): Boolean;
function SchedInstalled: Boolean;
{ mô tả lịch hiện tại cho người đọc: "Thứ Hai hằng tuần, 12:00 · khi máy rảnh · khi cắm sạc" }
function SchedDescribe: string;
{ nội dung tệp lịch (tách riêng để kiểm thử) }
function TaskXml(const Exe: string): string;
function SystemdTimer: string;
function LaunchdPlist(const Exe: string): string;

implementation

uses
  StrUtils, tck_sys, tck_i18n, tck_model, tck_brand;

const
  DAY_EN: array[0..6] of string = ('Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday');
  DAY_SD: array[0..6] of string = ('Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat');

function CliPath: string;
const
  CANDS: array[0..2] of string = ('tCleanKit-cli', 'tcleankit-cli', 'tckcli');
var
  c: string;
begin
  for c in CANDS do
  begin
    Result := ExeDir + ExeName(c);
    if FileExists(Result) then
      Exit;
  end;
  Result := ExeDir + ExeName('tCleanKit-cli');
end;

function DayName(D: Integer): string;
begin
  case D mod 7 of
    0: Result := _('Chủ nhật');
    1: Result := _('Thứ Hai');
    2: Result := _('Thứ Ba');
    3: Result := _('Thứ Tư');
    4: Result := _('Thứ Năm');
    5: Result := _('Thứ Sáu');
  else
    Result := _('Thứ Bảy');
  end;
end;

function SchedDescribe: string;
var
  st: TSettings;
begin
  st := Store.Settings;
  case st.SchedKind of
    SK_DAILY: Result := Format(_('Hằng ngày, %.2d:00'), [st.SchedHour]);
    SK_MONTHLY: Result := Format(_('Ngày %d hằng tháng, %.2d:00'), [st.SchedDay, st.SchedHour]);
  else
    Result := Format(_('%s hằng tuần, %.2d:00'), [DayName(st.SchedDay), st.SchedHour]);
  end;
  if st.SchedIdle then
    Result := Result + ' · ' + _('khi máy rảnh');
  if st.SchedAc then
    Result := Result + ' · ' + _('khi cắm sạc');
  if st.SchedFreePct > 0 then
    Result := Result + ' · ' + Format(_('khi ổ hệ thống trống dưới %d%%'), [st.SchedFreePct]);
end;

function XmlEsc(const S: string): string;
begin
  Result := ReplaceStr(ReplaceStr(ReplaceStr(S, '&', '&amp;'), '<', '&lt;'), '>', '&gt;');
end;

function AutoArgs: string;
begin
  Result := '--auto';
  if Store.Settings.SchedFreePct > 0 then
    Result := Result + ' --if-free-below ' + IntToStr(Store.Settings.SchedFreePct);
end;

function TaskXml(const Exe: string): string;
var
  st: TSettings;
  trig, start: string;
begin
  st := Store.Settings;
  start := FormatDateTime('yyyy-mm-dd', Date) + Format('T%.2d:00:00', [st.SchedHour]);
  case st.SchedKind of
    SK_DAILY:
      trig := '<ScheduleByDay><DaysInterval>1</DaysInterval></ScheduleByDay>';
    SK_MONTHLY:
      trig := Format('<ScheduleByMonth><DaysOfMonth><Day>%d</Day></DaysOfMonth><Months><January/><February/>' +
        '<March/><April/><May/><June/><July/><August/><September/><October/><November/><December/></Months>' +
        '</ScheduleByMonth>', [st.SchedDay]);
  else
    trig := Format('<ScheduleByWeek><DaysOfWeek><%s/></DaysOfWeek><WeeksInterval>1</WeeksInterval></ScheduleByWeek>',
      [DAY_EN[st.SchedDay mod 7]]);
  end;
  Result :=
    '<?xml version="1.0" encoding="UTF-16"?>' + LineEnding +
    '<Task version="1.2" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">' + LineEnding +
    '  <RegistrationInfo><Author>tinsoftware</Author><Description>' + XmlEsc(AppName + ' – ' +
      _('dọn rác tự động (chỉ mục An toàn)')) + '</Description></RegistrationInfo>' + LineEnding +
    '  <Triggers><CalendarTrigger><StartBoundary>' + start + '</StartBoundary><Enabled>true</Enabled>' + trig +
      '</CalendarTrigger></Triggers>' + LineEnding +
    '  <Principals><Principal id="Author"><LogonType>InteractiveToken</LogonType><RunLevel>LeastPrivilege</RunLevel>' +
      '</Principal></Principals>' + LineEnding +
    '  <Settings>' + LineEnding +
    '    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>' + LineEnding +
    '    <DisallowStartIfOnBatteries>' + LowerCase(BoolToStr(st.SchedAc, True)) + '</DisallowStartIfOnBatteries>' +
      LineEnding +
    '    <StopIfGoingOnBatteries>' + LowerCase(BoolToStr(st.SchedAc, True)) + '</StopIfGoingOnBatteries>' + LineEnding +
    '    <StartWhenAvailable>true</StartWhenAvailable>' + LineEnding +
    '    <RunOnlyIfIdle>' + LowerCase(BoolToStr(st.SchedIdle, True)) + '</RunOnlyIfIdle>' + LineEnding +
    '    <IdleSettings><Duration>PT10M</Duration><WaitTimeout>PT4H</WaitTimeout><StopOnIdleEnd>true</StopOnIdleEnd>' +
      '<RestartOnIdle>false</RestartOnIdle></IdleSettings>' + LineEnding +
    '    <ExecutionTimeLimit>PT2H</ExecutionTimeLimit>' + LineEnding +
    '    <Priority>7</Priority>' + LineEnding +
    '  </Settings>' + LineEnding +
    '  <Actions Context="Author"><Exec><Command>' + XmlEsc(Exe) + '</Command><Arguments>' + AutoArgs +
      '</Arguments></Exec></Actions>' + LineEnding +
    '</Task>' + LineEnding;
end;

function SystemdTimer: string;
var
  st: TSettings;
  cal: string;
begin
  st := Store.Settings;
  case st.SchedKind of
    SK_DAILY: cal := Format('*-*-* %.2d:00:00', [st.SchedHour]);
    SK_MONTHLY: cal := Format('*-*-%.2d %.2d:00:00', [st.SchedDay, st.SchedHour]);
  else
    cal := Format('%s *-*-* %.2d:00:00', [DAY_SD[st.SchedDay mod 7], st.SchedHour]);
  end;
  Result := '[Unit]' + LineEnding + 'Description=' + AppName + ' auto clean' + LineEnding + LineEnding +
    '[Timer]' + LineEnding + 'OnCalendar=' + cal + LineEnding + 'Persistent=true' + LineEnding +
    'RandomizedDelaySec=15min' + LineEnding + LineEnding + '[Install]' + LineEnding + 'WantedBy=timers.target' +
    LineEnding;
end;

function SystemdService(const Exe: string): string;
var
  cond: string;
begin
  cond := '';
  if Store.Settings.SchedAc then
    cond := 'ConditionACPower=true' + LineEnding;
  Result := '[Unit]' + LineEnding + 'Description=' + AppName + ' auto clean' + LineEnding + cond + LineEnding +
    '[Service]' + LineEnding + 'Type=oneshot' + LineEnding + 'Nice=19' + LineEnding + 'IOSchedulingClass=idle' +
    LineEnding + 'ExecStart="' + Exe + '" ' + AutoArgs + LineEnding;
end;

function LaunchdPlist(const Exe: string): string;
var
  st: TSettings;
  cal, args: string;
  a: string;
begin
  st := Store.Settings;
  cal := Format('<key>Hour</key><integer>%d</integer><key>Minute</key><integer>0</integer>', [st.SchedHour]);
  case st.SchedKind of
    SK_DAILY: ;
    SK_MONTHLY: cal := cal + Format('<key>Day</key><integer>%d</integer>', [st.SchedDay]);
  else
    cal := cal + Format('<key>Weekday</key><integer>%d</integer>', [st.SchedDay mod 7]);
  end;
  args := '<string>' + XmlEsc(Exe) + '</string>';
  for a in AutoArgs.Split([' ']) do
    args := args + '<string>' + a + '</string>';
  Result := '<?xml version="1.0" encoding="UTF-8"?>' + LineEnding +
    '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">' +
    LineEnding + '<plist version="1.0"><dict>' + LineEnding +
    '<key>Label</key><string>net.tinsoftware.tcleankit.auto</string>' + LineEnding +
    '<key>ProgramArguments</key><array>' + args + '</array>' + LineEnding +
    '<key>StartCalendarInterval</key><dict>' + cal + '</dict>' + LineEnding +
    '<key>LowPriorityIO</key><true/><key>Nice</key><integer>19</integer>' + LineEnding +
    '</dict></plist>' + LineEnding;
end;

{$IF not defined(WINDOWS) and not defined(DARWIN)}
function UnitDir: string;
begin
  Result := EnvUtf8('XDG_CONFIG_HOME');
  if Result = '' then
    Result := EnvUtf8('HOME') + '/.config';
  Result := Result + '/systemd/user/';
end;
{$ENDIF}

{$IFDEF DARWIN}
function PlistPath: string;
begin
  Result := EnvUtf8('HOME') + '/Library/LaunchAgents/net.tinsoftware.tcleankit.auto.plist';
end;
{$ENDIF}

procedure SaveText(const FN, S: string; Utf16: Boolean);
var
  fs: TFileStream;
  w: UnicodeString;
  bom: Word;
begin
  ForceDirectories(ExtractFileDir(FN));
  fs := TFileStream.Create(FN, fmCreate);
  try
    if Utf16 then
    begin
      bom := $FEFF;
      fs.WriteBuffer(bom, 2);
      w := UTF8Decode(S);
      if w <> '' then
        fs.WriteBuffer(w[1], Length(w) * 2);
    end
    else if S <> '' then
      fs.WriteBuffer(S[1], Length(S));
  finally
    fs.Free;
  end;
end;

function SchedInstall(out Err: string): Boolean;
var
  exe, o, fn: string;
begin
  Err := '';
  exe := CliPath;
  if not FileExists(exe) then
  begin
    Err := Format(_('Không thấy bản dòng lệnh %s cạnh ứng dụng.'), [exe]);
    Exit(False);
  end;
  {$IF defined(WINDOWS)}
  fn := DataDir + 'schedule.xml';
  SaveText(fn, TaskXml(exe), True);
  Result := RunCapture('schtasks', ['/Create', '/TN', SCHED_TASK, '/XML', fn, '/F'], o, 30000) = 0;
  {$ELSEIF defined(DARWIN)}
  fn := PlistPath;
  RunCapture('launchctl', ['unload', fn], o, 10000);
  SaveText(fn, LaunchdPlist(exe), False);
  Result := RunCapture('launchctl', ['load', fn], o, 10000) = 0;
  {$ELSE}
  fn := UnitDir;
  SaveText(fn + 'tcleankit-auto.service', SystemdService(exe), False);
  SaveText(fn + 'tcleankit-auto.timer', SystemdTimer, False);
  RunCapture('systemctl', ['--user', 'daemon-reload'], o, 15000);
  Result := RunCapture('systemctl', ['--user', 'enable', '--now', 'tcleankit-auto.timer'], o, 15000) = 0;
  {$ENDIF}
  if not Result then
    Err := Trim(o);
end;

function SchedRemove(out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  {$IF defined(WINDOWS)}
  Result := RunCapture('schtasks', ['/Delete', '/TN', SCHED_TASK, '/F'], o, 30000) = 0;
  {$ELSEIF defined(DARWIN)}
  RunCapture('launchctl', ['unload', PlistPath], o, 10000);
  Result := DeleteFile(PlistPath) or not FileExists(PlistPath);
  {$ELSE}
  RunCapture('systemctl', ['--user', 'disable', '--now', 'tcleankit-auto.timer'], o, 15000);
  DeleteFile(UnitDir + 'tcleankit-auto.timer');
  DeleteFile(UnitDir + 'tcleankit-auto.service');
  RunCapture('systemctl', ['--user', 'daemon-reload'], o, 15000);
  Result := True;
  {$ENDIF}
  if not Result then
    Err := Trim(o);
end;

function SchedInstalled: Boolean;
var
  o: string;
begin
  {$IF defined(WINDOWS)}
  Result := RunCapture('schtasks', ['/Query', '/TN', SCHED_TASK], o, 15000) = 0;
  {$ELSEIF defined(DARWIN)}
  Result := FileExists(PlistPath);
  {$ELSE}
  Result := FileExists(UnitDir + 'tcleankit-auto.timer');
  {$ENDIF}
end;

end.
