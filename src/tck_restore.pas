{ tCleanKit – Lịch sử › Tìm & khôi phục: tìm tệp đã dọn qua mọi lần dọn (nhật ký clean-log/<lần>.csv + manifest.tsv của kho cách ly),
  cho biết tệp còn lấy lại được không (đang cách ly · trong Thùng rác của hệ điều hành · đã xoá hẳn · đã trả lại / đã xả) và trả
  TỪNG tệp đang cách ly về chỗ cũ hoặc sang thư mục khác. Không bao giờ ghi đè tệp đang có: trùng tên thì Giữ cả hai (đặt tên mới)
  hoặc Bỏ qua. Không xoá gì – chỉ đổi chỗ tệp trong kho cách ly của chính tCleanKit. Không phụ thuộc LCL. }
unit tck_restore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tck_model;

type
  TCleanedState = (
    csQuarantine,  // đang cách ly – trả lại được
    csRecycle,     // đã chuyển vào Thùng rác của hệ điều hành
    csDeleted,     // đã xoá hẳn (mục An toàn: bộ nhớ đệm, tệp tạm – ứng dụng tự tạo lại)
    csGone);       // từng cách ly, nay đã trả lại hoặc đã xả
  TCleanedItem = record
    RunId: string;
    At: TDateTime;
    Path: string;
    Size: Int64;
    RuleId: string;
    State: TCleanedState;
    QName: string;   // tên trong kho cách ly (csQuarantine)
  end;
  TCleanedItems = array of TCleanedItem;
  TRestoreConflict = (rcKeepBoth, rcSkip);

{ tệp đã dọn có đường dẫn chứa Filter (không phân biệt hoa thường; '' = tất cả), mới nhất trước; tối đa MaxItems }
function ListCleaned(const Filter: string; MaxItems: Integer; out Truncated: Boolean): TCleanedItems;
{ trả các mục Idx (chỉ mục csQuarantine) về chỗ cũ (ToDir = '') hoặc vào ToDir; mục trả được đổi State := csGone }
procedure RestoreItems(var Items: TCleanedItems; const Idx: array of Integer; const ToDir: string; Conflict: TRestoreConflict;
  out Restored, Skipped, Failed: Integer);
function CleanedStateName(S: TCleanedState): string;
{ tên chưa có trên đĩa: "a.txt" → "a (khôi phục).txt" → "a (khôi phục 2).txt" }
function FreeName(const P: string): string;

implementation

uses
  StrUtils, Math, tck_sys, tck_clean, tck_report, tck_i18n;

function CleanedStateName(S: TCleanedState): string;
begin
  case S of
    csQuarantine: Result := _('Đang cách ly – lấy lại được');
    csRecycle: Result := _('Trong Thùng rác');
    csDeleted: Result := _('Đã xoá hẳn (tự tạo lại)');
  else
    Result := _('Đã trả lại / đã xả');
  end;
end;

function FreeName(const P: string): string;
var
  base, ext, tag: string;
  n: Integer;
begin
  Result := P;
  if not FileExists(Result) and not DirectoryExists(Result) then
    Exit;
  ext := ExtractFileExt(P);
  base := Copy(P, 1, Length(P) - Length(ext));
  tag := _('khôi phục');
  Result := base + ' (' + tag + ')' + ext;
  n := 2;
  while FileExists(Result) or DirectoryExists(Result) do
  begin
    Result := base + ' (' + tag + ' ' + IntToStr(n) + ')' + ext;
    Inc(n);
  end;
end;

{ bảng kê cách ly của một lần dọn: đường dẫn gốc → tên trong kho (Objects không dùng) }
procedure LoadManifest(const RunId: string; Map: TStringList);
var
  sl: TStringList;
  ln: string;
  parts: TStringArray;
begin
  Map.Clear;
  if not FileExists(QuarantineRoot + RunId + PathDelim + 'manifest.tsv') then
    Exit;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(QuarantineRoot + RunId + PathDelim + 'manifest.tsv');
    except
      Exit;
    end;
    for ln in sl do
    begin
      parts := ln.Split([#9]);
      if Length(parts) >= 2 then
        Map.Values[parts[1]] := parts[0];
    end;
  finally
    sl.Free;
  end;
end;

function ListCleaned(const Filter: string; MaxItems: Integer; out Truncated: Boolean): TCleanedItems;
var
  runs: TRunArray;
  i, j, n: Integer;
  sl, man, seen: TStringList;
  f: TStringArray;
  flt, act: string;
  it: TCleanedItem;

  function Want(const P: string): Boolean;
  begin
    Result := (flt = '') or (Pos(flt, LowerCase(P)) > 0);
  end;

  procedure Add(const It: TCleanedItem);
  begin
    if n >= MaxItems then
    begin
      Truncated := True;
      Exit;
    end;
    if Length(Result) <= n then
      SetLength(Result, Max(64, n * 2));
    Result[n] := It;
    Inc(n);
  end;

begin
  Result := nil;
  Truncated := False;
  n := 0;
  flt := LowerCase(Trim(Filter));
  Store.Lock;
  try
    runs := Copy(Store.Runs);
  finally
    Store.Unlock;
  end;
  sl := TStringList.Create;
  man := TStringList.Create;
  seen := TStringList.Create;
  try
    man.NameValueSeparator := #1;   // đường dẫn có thể chứa '='
    for i := High(runs) downto 0 do
    begin
      if Truncated then
        Break;
      LoadManifest(runs[i].Id, man);
      seen.Clear;
      sl.Clear;
      if (runs[i].Log <> '') and FileExists(runs[i].Log) then
        try
          sl.LoadFromFile(runs[i].Log);
        except
          sl.Clear;
        end;
      for j := 1 to sl.Count - 1 do
      begin
        f := SplitCsv(sl[j]);
        if (Length(f) < 6) or (f[5] <> 'ok') then   {noi18n}
          Continue;
        act := f[1];
        if (act <> 'delete') and (act <> 'quarantine') and (act <> 'recycle') then   {noi18n}
          Continue;
        if not Want(f[3]) then
          Continue;
        it := Default(TCleanedItem);
        it.RunId := runs[i].Id;
        it.At := runs[i].At;
        it.Path := f[3];
        it.Size := StrToInt64Def(f[4], 0);
        it.RuleId := f[2];
        if act = 'delete' then   {noi18n}
          it.State := csDeleted
        else if act = 'recycle' then   {noi18n}
          it.State := csRecycle
        else if man.IndexOfName(f[3]) >= 0 then
        begin
          it.State := csQuarantine;
          it.QName := man.Values[f[3]];
          seen.Add(f[3]);
        end
        else
          it.State := csGone;
        Add(it);
      end;
      // còn trong bảng kê mà nhật ký thiếu (lần dọn bị ngắt trước khi ghi nhật ký)
      for j := 0 to man.Count - 1 do
        if (seen.IndexOf(man.Names[j]) < 0) and Want(man.Names[j]) then
        begin
          it := Default(TCleanedItem);
          it.RunId := runs[i].Id;
          it.At := runs[i].At;
          it.Path := man.Names[j];
          it.QName := man.ValueFromIndex[j];
          it.Size := FileSizeOf(QuarantineRoot + runs[i].Id + PathDelim + it.QName);
          it.State := csQuarantine;
          Add(it);
        end;
    end;
  finally
    sl.Free;
    man.Free;
    seen.Free;
  end;
  SetLength(Result, n);
end;

procedure RestoreItems(var Items: TCleanedItems; const Idx: array of Integer; const ToDir: string; Conflict: TRestoreConflict;
  out Restored, Skipped, Failed: Integer);
var
  runIds: TStringList;
  r, i, k, j, left: Integer;
  qd, dst: string;
  sl: TStringList;
  back: Int64;
begin
  Restored := 0;
  Skipped := 0;
  Failed := 0;
  runIds := TStringList.Create;
  try
    runIds.Sorted := True;
    runIds.Duplicates := dupIgnore;
    for i in Idx do
      if (i >= 0) and (i <= High(Items)) and (Items[i].State = csQuarantine) then
        runIds.Add(Items[i].RunId);
    for r := 0 to runIds.Count - 1 do
    begin
      if (Pos('..', runIds[r]) > 0) or (Pos(PathDelim, runIds[r]) > 0) then
        Continue;
      qd := QuarantineRoot + runIds[r] + PathDelim;
      sl := TStringList.Create;
      try
        try
          sl.LoadFromFile(qd + 'manifest.tsv');
        except
          Continue;
        end;
        back := 0;
        for i in Idx do
        begin
          if (i < 0) or (i > High(Items)) or (Items[i].State <> csQuarantine) or (Items[i].RunId <> runIds[r]) then
            Continue;
          if (Items[i].QName = '') or (Pos(PathDelim, Items[i].QName) > 0) or (Pos('..', Items[i].QName) > 0) then
            Continue;
          k := -1;
          for j := 0 to sl.Count - 1 do
            if Copy(sl[j], 1, Length(Items[i].QName) + 1) = Items[i].QName + #9 then
              k := j;
          if (k < 0) or not FileExists(qd + Items[i].QName) then
          begin
            Inc(Failed);
            Continue;
          end;
          if ToDir = '' then
            dst := Items[i].Path
          else
            dst := IncludeTrailingPathDelimiter(ToDir) + ExtractFileName(Items[i].Path);
          if FileExists(dst) or DirectoryExists(dst) then
            if Conflict = rcSkip then
            begin
              Inc(Skipped);   // giữ nguyên tệp đang có, tệp cũ vẫn trong cách ly
              Continue;
            end
            else
              dst := FreeName(dst);
          ForceDirectories(ExtractFileDir(dst));
          if SysUtils.RenameFile(qd + Items[i].QName, dst) or MoveByCopy(qd + Items[i].QName, dst) then
          begin
            Inc(Restored);
            Inc(back, Items[i].Size);
            Items[i].State := csGone;
            sl.Delete(k);
          end
          else
            Inc(Failed);
        end;
        left := sl.Count;
        try
          if left = 0 then
            KillDir(qd)
          else
            sl.SaveToFile(qd + 'manifest.tsv');
        except
        end;
      finally
        sl.Free;
      end;
      // lịch sử: bớt phần đang cách ly; trả hết thì coi như đã hoàn tác
      Store.Lock;
      try
        Store.LoadRuns;
        k := Store.RunIndex(runIds[r]);
        if k >= 0 then
        begin
          Store.Runs[k].Quarantined := Max(0, Store.Runs[k].Quarantined - back);
          if left = 0 then
            Store.Runs[k].Undone := True;
          Store.SaveRuns;
        end;
      finally
        Store.Unlock;
      end;
    end;
  finally
    runIds.Free;
  end;
  QuarantineChanged;
end;

end.
