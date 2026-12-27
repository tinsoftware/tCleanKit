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
    QPath: string;   // đường dẫn thật của tệp đã cách ly (kho chung hoặc kho trên ổ chứa tệp)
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
  if ext = ExtractFileName(P) then
    ext := '';   // tệp ẩn ".bashrc" – không có phần đuôi → ".bashrc (khôi phục)"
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

{ bảng kê cách ly của một lần dọn: Map (đã sắp xếp, phân biệt hoa thường – Linux có A.tmp và a.tmp khác nhau) đường dẫn gốc →
  Objects = chỉ số trong QNames. Tra bằng Find – O(log n), lần dọn node_modules 20 000 tệp không treo }
procedure LoadManifest(const RunId: string; Map, QNames, QPaths: TStringList);
var
  sl: TStringList;
  ln: string;
  parts: TStringArray;
begin
  Map.Clear;
  QNames.Clear;
  QPaths.Clear;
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
      if (Length(parts) >= 2) and (QFileOf(RunId, parts) <> '') then
      begin
        QPaths.Add(QFileOf(RunId, parts));
        Map.AddObject(parts[1], TObject(PtrInt(QNames.Add(parts[0]))));
      end;
    end;
  finally
    sl.Free;
  end;
end;

function NewPathList: TStringList;
begin
  Result := TStringList.Create;
  Result.CaseSensitive := True;
  Result.Sorted := True;
  Result.Duplicates := dupAccept;
end;

function ListCleaned(const Filter: string; MaxItems: Integer; out Truncated: Boolean): TCleanedItems;
var
  runs: TRunArray;
  i, j, n: Integer;
  sl, man, qn, qp: TStringList;
  used: array of Boolean;
  f: TStringArray;
  flt, act: string;
  it: TCleanedItem;
  k, m: Integer;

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
  man := NewPathList;
  qn := TStringList.Create;
  qp := TStringList.Create;
  try
    for i := High(runs) downto 0 do
    begin
      if Truncated then
        Break;
      LoadManifest(runs[i].Id, man, qn, qp);
      used := nil;
      SetLength(used, qn.Count);
      sl.Clear;
      if (runs[i].Log <> '') and FileExists(runs[i].Log) then
        try
          sl.LoadFromFile(runs[i].Log);
        except
          sl.Clear;
        end;
      for j := 1 to sl.Count - 1 do
      begin
        if Truncated then
          Break;
        if (flt <> '') and (Pos(flt, LowerCase(sl[j])) = 0) then
          Continue;   // lọc nhanh trước khi tách cột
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
        else
        begin
          it.State := csGone;
          // cùng đường dẫn có thể vào cách ly nhiều lần trong một lần dọn (hiếm) – lấy dòng chưa dùng
          if man.Find(f[3], k) then
            for m := k to man.Count - 1 do
            begin
              if man[m] <> f[3] then
                Break;
              if not used[PtrInt(man.Objects[m])] then
              begin
                used[PtrInt(man.Objects[m])] := True;
                it.State := csQuarantine;
                it.QName := qn[PtrInt(man.Objects[m])];
                it.QPath := qp[PtrInt(man.Objects[m])];
                Break;
              end;
            end;
        end;
        Add(it);
      end;
      // còn trong bảng kê mà nhật ký thiếu (lần dọn bị ngắt trước khi ghi nhật ký)
      for j := 0 to man.Count - 1 do
        if not used[PtrInt(man.Objects[j])] and Want(man[j]) then
        begin
          it := Default(TCleanedItem);
          it.RunId := runs[i].Id;
          it.At := runs[i].At;
          it.Path := man[j];
          it.QName := qn[PtrInt(man.Objects[j])];
          it.QPath := qp[PtrInt(man.Objects[j])];
          it.Size := FileSizeOf(it.QPath);
          it.State := csQuarantine;
          Add(it);
        end;
    end;
  finally
    sl.Free;
    man.Free;
    qn.Free;
    qp.Free;
  end;
  SetLength(Result, n);
end;

procedure RestoreItems(var Items: TCleanedItems; const Idx: array of Integer; const ToDir: string; Conflict: TRestoreConflict;
  out Restored, Skipped, Failed: Integer);
var
  runIds, byQ, outL: TStringList;
  r, i, k, j, left: Integer;
  qd, dst: string;
  sl: TStringList;
  gone: array of Boolean;
  back: Int64;
  h: PtrInt;
  src: string;
  vols: TStringArray;
begin
  Restored := 0;
  Skipped := 0;
  Failed := 0;
  runIds := TStringList.Create;
  h := QuarLock;   // cùng lúc tCleanKit-cli --auto có thể đang xả / ghi bảng kê
  try
    runIds.Sorted := True;
    runIds.Duplicates := dupIgnore;
    for i in Idx do
      if (i >= 0) and (i <= High(Items)) and (Items[i].State = csQuarantine) then
        runIds.Add(Items[i].RunId);
    for r := 0 to runIds.Count - 1 do
    begin
      if (Pos('..', runIds[r]) > 0) or (Pos(PathDelim, runIds[r]) > 0) or (Pos('/', runIds[r]) > 0) then
        Continue;
      qd := QuarantineRoot + runIds[r] + PathDelim;
      sl := TStringList.Create;
      byQ := NewPathList;
      try
        try
          sl.LoadFromFile(qd + 'manifest.tsv');   // đọc lại ngay lúc trả – không dùng bản cũ trong danh sách tìm
        except
          Continue;
        end;
        vols := VolStoresOf(runIds[r]);
        // tên trong kho → số dòng (tra nhanh); dòng đã trả đánh dấu rồi ghi lại một lần
        for j := 0 to sl.Count - 1 do
          byQ.AddObject(Copy(sl[j], 1, Pos(#9, sl[j] + #9) - 1), TObject(PtrInt(j)));
        gone := nil;
        SetLength(gone, sl.Count);
        back := 0;
        for i in Idx do
        begin
          if (i < 0) or (i > High(Items)) or (Items[i].State <> csQuarantine) or (Items[i].RunId <> runIds[r]) then
            Continue;
          src := '';
          if SafeQName(Items[i].QName) and byQ.Find(Items[i].QName, k) then
          begin
            k := PtrInt(byQ.Objects[k]);
            src := QFileOf(runIds[r], sl[k].Split([#9]));   // đọc lại từ bảng kê hiện tại – không tin đường dẫn cũ trong danh sách
          end;
          if (src = '') or not FileExists(src) then
          begin
            Inc(Failed);   // bảng kê đã đổi (tiến trình khác đã trả / xả) hoặc tên không hợp lệ – báo, không bỏ qua im lặng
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
          if SysUtils.RenameFile(src, dst) or MoveByCopy(src, dst) then
          begin
            Inc(Restored);
            Inc(back, Items[i].Size);
            Items[i].State := csGone;
            gone[k] := True;
          end
          else
            Inc(Failed);
        end;
        outL := TStringList.Create;
        try
          for j := 0 to sl.Count - 1 do
            if not gone[j] then
              outL.Add(sl[j]);
          left := outL.Count;
          try
            if left = 0 then
            begin
              for src in vols do
                KillVolStore(src);
              KillDir(qd);
            end
            else if left < sl.Count then
              outL.SaveToFile(qd + 'manifest.tsv');
          except
          end;
        finally
          outL.Free;
        end;
      finally
        sl.Free;
        byQ.Free;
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
    QuarUnlock(h);
    runIds.Free;
  end;
  QuarantineChanged;
end;

end.
