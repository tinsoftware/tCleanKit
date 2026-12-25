{ tCleanKit – kho model AI trên máy: Ollama, Hugging Face, LM Studio, thư mục người dùng thêm (ComfyUI, Stable
  Diffusion…). Liệt kê tệp model lớn, tìm bản trùng (cùng kích thước → băm đầu/cuối → băm SHA-256 toàn tệp) và gộp bản
  trùng bằng hard link (Pro – pfAiDedup): ổ đĩa chỉ giữ một bản, mọi ứng dụng vẫn thấy tệp ở chỗ cũ.
  Không xoá model đang dùng – app chỉ đề xuất; xoá model do người dùng tự chọn. Không phụ thuộc LCL. }
unit tck_ai;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  AI_MIN_MODEL = 50 * 1024 * 1024;   // tệp model ≥ 50 MB

type
  TAiStore = record
    Kind: string;        // ollama · huggingface · lmstudio · custom
    Dir: string;
    Bytes: Int64;
    Models: Integer;
  end;
  TAiStores = array of TAiStore;

  TAiFile = record
    Path: string;
    Size: Int64;
    Store: string;       // Kind của kho
    Name: string;        // tên dễ đọc (Ollama: tên:thẻ từ manifest; HF: repo)
    FileId: string;      // mã ổ đĩa + inode / file index – cùng mã = đã là hard link của nhau
    Hash: string;        // SHA-256 (chỉ điền khi so trùng)
  end;
  TAiFiles = array of TAiFile;

  TDupGroup = record
    Size: Int64;
    Hash: string;
    Items: array of Integer;   // chỉ số trong TAiFiles
    Saving: Int64;             // dung lượng lấy lại được nếu gộp
  end;
  TDupGroups = array of TDupGroup;

  TAiProgress = procedure(const Cur: string; Done, Total: Int64) of object;

function AiStores: TAiStores;
function AiStoreName(const Kind: string): string;
function AiModelFiles(const Stores: TAiStores): TAiFiles;
{ nhóm tệp trùng nội dung (bỏ qua tệp đã là hard link của nhau) }
function AiFindDuplicates(var Files: TAiFiles; OnProgress: TAiProgress; var Cancel: Boolean): TDupGroups;
{ gộp một nhóm bằng hard link: giữ Items[0], các tệp còn lại thành liên kết cứng tới nó. Trả byte lấy lại. }
function AiDedupGroup(const Files: TAiFiles; const G: TDupGroup; out Err: string): Int64;
function FileIdOf(const P: string): string;
function MakeHardLink(const Existing, NewLink: string): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  StrUtils, Math, fpjson, jsonparser, tck_sys, tck_i18n, tck_rules, tck_model, tkit_sha256;

function AiStoreName(const Kind: string): string;
begin
  if Kind = 'ollama' then
    Result := 'Ollama'
  else if Kind = 'huggingface' then
    Result := 'Hugging Face'
  else if Kind = 'lmstudio' then
    Result := 'LM Studio'
  else
    Result := _('Thư mục tự thêm');
end;

procedure DirSize(const Dir: string; out Bytes: Int64; out Big: Integer);

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
  begin
    if Depth > 32 then
      Exit;
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faSymLink{%H-}) <> 0) then
          Continue;
        if (sr.Attr and faDirectory) <> 0 then
          Walk(IncludeTrailingPathDelimiter(D) + sr.Name, Depth + 1)
        else
        begin
          Inc(Bytes, sr.Size);
          if sr.Size >= AI_MIN_MODEL then
            Inc(Big);
        end;
      until FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
  end;

begin
  Bytes := 0;
  Big := 0;
  Walk(Dir, 0);
end;

function AiStores: TAiStores;

  procedure Add(const Kind, Dir: string);
  var
    s: TAiStore;
    i: Integer;
    d: string;
  begin
    d := ExcludeTrailingPathDelimiter(Dir);
    if (d = '') or not DirectoryExists(d) then
      Exit;
    for i := 0 to High(Result) do
      if SameText(Result[i].Dir, d) then
        Exit;
    s := Default(TAiStore);
    s.Kind := Kind;
    s.Dir := d;
    DirSize(d, s.Bytes, s.Models);
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := s;
  end;

  procedure AddRulePaths(const Kind: string; const Paths: array of string);
  var
    p, q: string;
  begin
    for p in Paths do
      for q in ExpandRulePath(p) do
        Add(Kind, q);
  end;

var
  d: string;
begin
  Result := nil;
  AddRulePaths('ollama', ['%OLLAMA_MODELS%', '~/.ollama/models', '/usr/share/ollama/.ollama/models']);
  AddRulePaths('huggingface', ['%HF_HOME%/hub']);
  AddRulePaths('lmstudio', ['~/.lmstudio/models', '~/.cache/lm-studio/models']);
  for d in Store.Settings.AiDirs do
    Add('custom', d);
end;

function FileIdOf(const P: string): string;
{$IFDEF WINDOWS}
var
  h: THandle;
  info: BY_HANDLE_FILE_INFORMATION;
begin
  Result := '';
  h := CreateFileW(PWideChar(UnicodeString(P)), 0, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE, nil,
    OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, 0);
  if h = INVALID_HANDLE_VALUE then
    Exit;
  try
    if GetFileInformationByHandle(h, info) then
      Result := IntToHex(info.dwVolumeSerialNumber, 8) + ':' + IntToHex(info.nFileIndexHigh, 8) +
        IntToHex(info.nFileIndexLow, 8);
  finally
    CloseHandle(h);
  end;
end;
{$ELSE}
var
  st: Stat;
begin
  if FpStat(P, st) = 0 then
    Result := IntToStr(st.st_dev) + ':' + IntToStr(st.st_ino)
  else
    Result := '';
end;
{$ENDIF}

function VolumeOf(const FileId: string): string;
begin
  Result := Copy(FileId, 1, Pos(':', FileId) - 1);
end;

{$IFDEF WINDOWS}
function CreateHardLinkW(lpFileName, lpExistingFileName: PWideChar; lpSecurityAttributes: Pointer): BOOL; stdcall;
  external 'kernel32.dll';
{$ENDIF}

function MakeHardLink(const Existing, NewLink: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := CreateHardLinkW(PWideChar(UnicodeString(NewLink)), PWideChar(UnicodeString(Existing)), nil);
  {$ELSE}
  Result := FpLink(Existing, NewLink) = 0;
  {$ENDIF}
end;

{ tên model Ollama: manifests/<registry>/<ns>/<model>/<tag> → digest các lớp }
procedure OllamaNames(const Dir: string; Names: TStrings);

  procedure Walk(const D, Rel: string; Depth: Integer);
  var
    sr: TSearchRec;
    j: TJSONData;
    a: TJSONArray;
    i: Integer;
    dg, nm: string;
    sl: TStringList;
  begin
    if Depth > 6 then
      Exit;
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faSymLink{%H-}) <> 0) then
          Continue;
        if (sr.Attr and faDirectory) <> 0 then
          Walk(IncludeTrailingPathDelimiter(D) + sr.Name, Rel + '/' + sr.Name, Depth + 1)
        else
        begin
          sl := TStringList.Create;
          try
            try
              sl.LoadFromFile(IncludeTrailingPathDelimiter(D) + sr.Name);
              j := GetJSON(sl.Text);
            except
              j := nil;
            end;
            if j is TJSONObject then
            begin
              // registry.ollama.ai/library/llama3/8b → llama3:8b
              nm := Rel + '/' + sr.Name;
              nm := ReplaceStr(nm, '/registry.ollama.ai/library/', '');
              if (Length(nm) > 0) and (nm[1] = '/') then
                Delete(nm, 1, 1);
              i := RPos('/', nm);
              if i > 0 then
                nm := Copy(nm, 1, i - 1) + ':' + Copy(nm, i + 1, MaxInt);
              a := TJSONObject(j).Find('layers') as TJSONArray;
              if a <> nil then
                for i := 0 to a.Count - 1 do
                  if a.Items[i] is TJSONObject then
                  begin
                    dg := ReplaceStr(TJSONObject(a.Items[i]).Get('digest', ''), ':', '-');
                    if dg <> '' then
                      Names.Values[dg] := nm;
                  end;
            end;
            j.Free;
          finally
            sl.Free;
          end;
        end;
      until FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
  end;

begin
  Walk(IncludeTrailingPathDelimiter(Dir) + 'manifests', '', 0);
end;

function AiModelFiles(const Stores: TAiStores): TAiFiles;
var
  names: TStringList;
  st: TAiStore;

  procedure AddFile(const P: string; Sz: Int64);
  var
    f: TAiFile;
    rel: string;
    k: Integer;
  begin
    f := Default(TAiFile);
    f.Path := P;
    f.Size := Sz;
    f.Store := st.Kind;
    f.Name := ExtractFileName(P);
    if st.Kind = 'ollama' then
    begin
      if names.Values[f.Name] <> '' then
        f.Name := names.Values[f.Name];
    end
    else if st.Kind = 'huggingface' then
    begin
      // hub/models--org--name/blobs|snapshots/…
      rel := Copy(P, Length(st.Dir) + 2, MaxInt);
      k := Pos(PathDelim, rel);
      if k > 0 then
        rel := Copy(rel, 1, k - 1);
      if StartsText('models--', rel) then
        f.Name := ReplaceStr(Copy(rel, 9, MaxInt), '--', '/');
    end;
    f.FileId := FileIdOf(P);
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := f;
  end;

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
  begin
    if Depth > 32 then
      Exit;
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faSymLink{%H-}) <> 0) then
          Continue;
        if (sr.Attr and faDirectory) <> 0 then
          Walk(IncludeTrailingPathDelimiter(D) + sr.Name, Depth + 1)
        else if (sr.Size >= AI_MIN_MODEL) and not EndsText('-partial', sr.Name) and
          not EndsText('.incomplete', sr.Name) then
          AddFile(IncludeTrailingPathDelimiter(D) + sr.Name, sr.Size);
      until FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
  end;

begin
  Result := nil;
  names := TStringList.Create;
  try
    for st in Stores do
    begin
      names.Clear;
      if st.Kind = 'ollama' then
        OllamaNames(st.Dir, names);
      Walk(st.Dir, 0);
    end;
  finally
    names.Free;
  end;
end;

{ băm nhanh: 4 MB đầu + 4 MB cuối }
function QuickHash(const P: string; Size: Int64): string;
const
  CH = 4 * 1024 * 1024;
var
  fs: TFileStream;
  buf: string;
  n: Integer;
begin
  Result := '';
  try
    fs := TFileStream.Create(P, fmOpenRead or fmShareDenyNone);
    try
      n := Min(CH, Size);
      SetLength(buf, n);
      fs.ReadBuffer(buf[1], n);
      if Size > CH then
      begin
        fs.Position := Max(Size - CH, CH);
        n := fs.Size - fs.Position;
        SetLength(buf, Length(buf) + n);
        fs.ReadBuffer(buf[CH + 1], n);
      end;
      Result := Sha256String(buf);
    finally
      fs.Free;
    end;
  except
    Result := '';
  end;
end;

function AiFindDuplicates(var Files: TAiFiles; OnProgress: TAiProgress; var Cancel: Boolean): TDupGroups;
var
  i, j, k: Integer;
  bySize: TStringList;
  idx: array of Integer;
  quick: TStringList;
  g: TDupGroup;
  total, done: Int64;
  ids: TStringList;
begin
  Result := nil;
  bySize := TStringList.Create;
  quick := TStringList.Create;
  ids := TStringList.Create;
  try
    bySize.Sorted := False;
    for i := 0 to High(Files) do
      bySize.AddObject(Format('%.20d', [Files[i].Size]), TObject(PtrInt(i)));
    bySize.Sort;
    total := 0;
    done := 0;
    for i := 0 to bySize.Count - 2 do
      if (bySize[i] = bySize[i + 1]) then
        Inc(total, Files[PtrInt(bySize.Objects[i])].Size);
    i := 0;
    while i < bySize.Count do
    begin
      if Cancel then
        Exit;
      j := i;
      while (j + 1 < bySize.Count) and (bySize[j + 1] = bySize[i]) do
        Inc(j);
      if j > i then
      begin
        // cùng kích thước: bỏ các tệp đã là hard link của nhau (cùng FileId)
        ids.Clear;
        idx := nil;
        for k := i to j do
        begin
          if (Files[PtrInt(bySize.Objects[k])].FileId <> '') and
            (ids.IndexOf(Files[PtrInt(bySize.Objects[k])].FileId) >= 0) then
            Continue;
          ids.Add(Files[PtrInt(bySize.Objects[k])].FileId);
          SetLength(idx, Length(idx) + 1);
          idx[High(idx)] := PtrInt(bySize.Objects[k]);
        end;
        if Length(idx) > 1 then
        begin
          quick.Clear;
          for k in idx do
            quick.AddObject(QuickHash(Files[k].Path, Files[k].Size), TObject(PtrInt(k)));
          quick.Sort;
          k := 0;
          while k < quick.Count do
          begin
            g := Default(TDupGroup);
            g.Size := Files[PtrInt(quick.Objects[k])].Size;
            SetLength(g.Items, 1);
            g.Items[0] := PtrInt(quick.Objects[k]);
            while (k + 1 < quick.Count) and (quick[k + 1] = quick[k]) and (quick[k] <> '') do
            begin
              Inc(k);
              SetLength(g.Items, Length(g.Items) + 1);
              g.Items[High(g.Items)] := PtrInt(quick.Objects[k]);
            end;
            if Length(g.Items) > 1 then
            begin
              g.Hash := quick[k];
              g.Saving := g.Size * (Length(g.Items) - 1);
              SetLength(Result, Length(Result) + 1);
              Result[High(Result)] := g;
            end;
            Inc(k);
          end;
        end;
        Inc(done, Files[PtrInt(bySize.Objects[i])].Size * (j - i));
        if Assigned(OnProgress) then
          OnProgress(Files[PtrInt(bySize.Objects[i])].Path, done, total);
      end;
      i := j + 1;
    end;
  finally
    bySize.Free;
    quick.Free;
    ids.Free;
  end;
end;

function AiDedupGroup(const Files: TAiFiles; const G: TDupGroup; out Err: string): Int64;
var
  keep, other, tmp, hKeep: string;
  i: Integer;
begin
  Result := 0;
  Err := '';
  if Length(G.Items) < 2 then
    Exit;
  keep := Files[G.Items[0]].Path;
  // xác nhận bằng băm toàn tệp trước khi gộp (băm nhanh chỉ để lọc)
  hKeep := Sha256File(keep);
  for i := 1 to High(G.Items) do
  begin
    other := Files[G.Items[i]].Path;
    if VolumeOf(FileIdOf(other)) <> VolumeOf(FileIdOf(keep)) then
    begin
      Err := Format(_('%s ở ổ đĩa khác – hard link chỉ dùng được trong cùng một ổ.'), [other]);
      Continue;
    end;
    if Sha256File(other) <> hKeep then
    begin
      Err := Format(_('%s khác nội dung – bỏ qua.'), [other]);
      Continue;
    end;
    tmp := other + '.tck-dedup';
    if not SysUtils.RenameFile(other, tmp) then
    begin
      Err := Format(_('%s đang được dùng – hãy tắt ứng dụng AI rồi thử lại.'), [other]);
      Continue;
    end;
    if MakeHardLink(keep, other) then
    begin
      SysUtils.DeleteFile(tmp);
      Inc(Result, G.Size);
    end
    else
    begin
      SysUtils.RenameFile(tmp, other);
      Err := Format(_('Không tạo được hard link cho %s (ổ FAT/exFAT không hỗ trợ).'), [other]);
    end;
  end;
end;

end.
