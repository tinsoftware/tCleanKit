{ tCleanKit – chụp / khôi phục trạng thái giao diện khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ áp dụng ngay).

  Cách làm chung (dùng lại được cho app tKit khác): duyệt cây component theo chủ sở hữu (Owner), đặt cho mỗi
  component một "đường dẫn" = chuỗi <lớp>#<thứ tự trong các anh em cùng lớp> từ form xuống, VD
  'TPanel#3/TTckSubNav#0'. Giao diện dựng bằng mã theo cùng trình tự nên bản mới có cùng đường dẫn; component tạo
  muộn (trang dựng khi mở lần đầu) chỉ nối vào cuối danh sách anh em nên không làm lệch đường dẫn của cái khác.
  Chỉ giữ thứ người dùng chọn / gõ – không đụng chữ đã dịch:
    - TPageControl: trang đang mở · TTckSubNav: trang con đang mở
    - TTckCombo: mục đang chọn (cùng số mục), chữ gõ tay nếu là ô nhập được (csDropDown)
    - TTckSpin: giá trị · TEdit (không nằm trong TTckCombo / TTckSpin): chữ
    - TCheckBox (ô tích tự vẽ của tck_field): đã tích hay chưa
    - TListView: cột / chiều sắp xếp (tiêu đề cột tự vẽ TTableHead) + dòng đang chọn và ô tích từng dòng (bảng có
      Checkboxes) theo chỉ số dữ liệu (ListRow) khi bảng có cùng số dòng – bảng xếp riêng (OnSort, VD Dọn tuỳ chọn)
      chỉ giữ cách xếp, dòng chọn / ô tích do form tự giữ.
      Gọi Restore SAU khi đã nạp lại dữ liệu vào bảng.
  Ô chữ nhiều dòng (TMemo) do form tự giữ (có thể chứa chữ đã dịch). }
unit tck_uistate;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, contnrs, Controls, StdCtrls, ComCtrls, tck_subnav, tck_combo, tck_field;

type
  TUiSnap = class
  private
    FKeys: TFPStringHashTable;   // đường dẫn → giá trị
    FCount: Integer;
    procedure Walk(Root: TComponent; const Prefix: string; Restore: Boolean);
    procedure Put(const Path, V: string);
    function Get(const Path: string; out V: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Capture(Root: TComponent);
    { trả về số component đã khôi phục }
    function Restore(Root: TComponent): Integer;
    function Count: Integer;
  end;

implementation

var
  GRestored: Integer;

constructor TUiSnap.Create;
begin
  FKeys := TFPStringHashTable.Create;
end;

destructor TUiSnap.Destroy;
begin
  FKeys.Free;
  inherited Destroy;
end;

function TUiSnap.Count: Integer;
begin
  Result := FCount;
end;

procedure TUiSnap.Put(const Path, V: string);
begin
  FKeys.Add(Path, #1 + V);   // #1: phân biệt chữ rỗng với "không có"
  Inc(FCount);
end;

function TUiSnap.Get(const Path: string; out V: string): Boolean;
begin
  V := FKeys.Items[Path];
  Result := V <> '';
  if Result then
    Delete(V, 1, 1);
end;

procedure TUiSnap.Walk(Root: TComponent; const Prefix: string; Restore: Boolean);
var
  i, k, n: Integer;
  c: TComponent;
  cnt: TStringList;
  path, v, cls: string;
  nav: TTckSubNav;
  cb: TTckCombo;
  sp: TTckSpin;
  ed: TEdit;
  lv: TListView;
  hd: TTableHead;
  it: TListItem;
  p: SizeInt;
begin
  cnt := TStringList.Create;
  try
    cnt.Sorted := True;
    for i := 0 to Root.ComponentCount - 1 do
    begin
      c := Root.Components[i];
      cls := c.ClassName;
      k := cnt.IndexOf(cls);
      if k < 0 then
        k := cnt.AddObject(cls, TObject(PtrInt(0)));
      n := PtrInt(cnt.Objects[k]);
      cnt.Objects[k] := TObject(PtrInt(n + 1));
      path := Prefix + '/' + cls + '#' + IntToStr(n);
      if c is TTckSubNav then
      begin
        nav := TTckSubNav(c);
        if Restore then
        begin
          if Get(path, v) then
          begin
            p := StrToIntDef(v, -1);
            if (p >= 0) and (p < nav.Count) and (nav.ActivePage <> nav.PageAt(p)) then
            begin
              nav.ActivePage := nav.PageAt(p);
              Inc(GRestored);
            end;
          end;
        end
        else
          for k := 0 to nav.Count - 1 do
            if nav.PageAt(k) = nav.ActivePage then
              Put(path, IntToStr(k));
      end
      else if c is TPageControl then
      begin
        if Restore then
        begin
          if Get(path, v) and (StrToIntDef(v, -1) >= 0) and (StrToIntDef(v, -1) < TPageControl(c).PageCount) then
          begin
            TPageControl(c).ActivePageIndex := StrToIntDef(v, 0);
            Inc(GRestored);
          end;
        end
        else
          Put(path, IntToStr(TPageControl(c).ActivePageIndex));
      end
      else if c is TTckCombo then
      begin
        cb := TTckCombo(c);
        if Restore then
        begin
          if Get(path, v) then
          begin
            p := Pos('|', v);   // số mục|chỉ số|chữ
            if (p > 0) and (StrToIntDef(Copy(v, 1, p - 1), -1) = cb.Items.Count) then
            begin
              Delete(v, 1, p);
              p := Pos('|', v);
              if p > 0 then
              begin
                k := StrToIntDef(Copy(v, 1, p - 1), -2);
                Delete(v, 1, p);
                if (k >= -1) and (k < cb.Items.Count) and (cb.ItemIndex <> k) then
                  cb.ItemIndex := k;
                if (cb.Style = csDropDown) and (cb.Text <> v) then
                  cb.Text := v;
                Inc(GRestored);
              end;
            end;
          end;
        end
        else
          Put(path, IntToStr(cb.Items.Count) + '|' + IntToStr(cb.ItemIndex) + '|' + cb.Text);
      end
      else if c is TTckSpin then
      begin
        sp := TTckSpin(c);
        if Restore then
        begin
          if Get(path, v) and (StrToIntDef(v, sp.Value) <> sp.Value) then
          begin
            sp.Value := StrToIntDef(v, sp.Value);
            Inc(GRestored);
          end;
        end
        else
          Put(path, IntToStr(sp.Value));
      end
      else if c is TCheckBox then
      begin
        if Restore then
        begin
          if Get(path, v) and ((v = '1') <> TCheckBox(c).Checked) then
          begin
            TCheckBox(c).Checked := v = '1';
            Inc(GRestored);
          end;
        end
        else
          Put(path, IntToStr(Ord(TCheckBox(c).Checked)));
      end
      else if c is TListView then
      begin
        lv := TListView(c);
        hd := ListHead(lv);
        if Restore then
        begin
          if Get(path, v) then
            with TStringList.Create do   // số dòng|cột xếp|giảm dần|dòng dữ liệu đang chọn|ô tích theo dòng dữ liệu
              try
                Delimiter := '|';
                StrictDelimiter := True;
                DelimitedText := v;
                if Count = 5 then
                begin
                  if (hd <> nil) and (StrToIntDef(Strings[1], -1) >= 0) then
                    hd.SetSort(StrToIntDef(Strings[1], -1), Strings[2] = '1');
                  k := StrToIntDef(Strings[3], -1);
                  if lv.Checkboxes and (Strings[4] <> '') and ((hd = nil) or not Assigned(hd.OnSort)) and
                    (lv.Items.Count = StrToIntDef(Strings[0], -1)) and (Length(Strings[4]) = lv.Items.Count) then
                    for n := 0 to lv.Items.Count - 1 do
                    begin
                      it := lv.Items[n];
                      p := ListRow(it);
                      if (p >= 0) and (p < Length(Strings[4])) and (it.Checked <> (Strings[4][p + 1] = '1')) then
                        it.Checked := Strings[4][p + 1] = '1';
                    end;
                  if (k >= 0) and ((hd = nil) or not Assigned(hd.OnSort)) and
                    (lv.Items.Count = StrToIntDef(Strings[0], -1)) then
                  begin
                    it := ListItemOfRow(lv, k);
                    if (it <> nil) and not it.Selected then
                    begin
                      it.Selected := True;
                      it.MakeVisible(False);
                    end;
                  end;
                  Inc(GRestored);
                end;
              finally
                Free;
              end;
        end
        else
        begin
          k := -1;
          if hd <> nil then
            k := hd.SortCol;
          v := '';
          if lv.Checkboxes then
          begin
            v := StringOfChar('0', lv.Items.Count);
            for n := 0 to lv.Items.Count - 1 do
            begin
              p := ListRow(lv.Items[n]);
              if (p >= 0) and (p < lv.Items.Count) and lv.Items[n].Checked then
                v[p + 1] := '1';
            end;
          end;
          Put(path, IntToStr(lv.Items.Count) + '|' + IntToStr(k) + '|' +
            IntToStr(Ord((hd <> nil) and hd.SortDesc)) + '|' + IntToStr(ListRow(lv.Selected)) + '|' + v);
        end;
      end
      else if (c is TEdit) and not (Root is TTckCombo) and not (Root is TTckSpin) then
      begin
        ed := TEdit(c);
        if Restore then
        begin
          if Get(path, v) and (ed.Text <> v) then
          begin
            ed.Text := v;
            Inc(GRestored);
          end;
        end
        else
          Put(path, ed.Text);
      end;
      if c.ComponentCount > 0 then
        Walk(c, path, Restore);
    end;
  finally
    cnt.Free;
  end;
end;

procedure TUiSnap.Capture(Root: TComponent);
begin
  FKeys.Clear;
  FCount := 0;
  Walk(Root, '', False);
end;

function TUiSnap.Restore(Root: TComponent): Integer;
begin
  GRestored := 0;
  Walk(Root, '', True);
  Result := GRestored;
end;

end.
