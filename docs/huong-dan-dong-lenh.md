# tCleanKit – Bản dòng lệnh

`tCleanKit-cli` (Windows: `tCleanKit-cli.exe`) nằm cạnh app, làm được mọi việc của giao diện: quét, dọn, hoàn tác, Zalo, model
AI, phần mềm cũ, lịch dọn, máy chủ MCP. Dùng cho máy chủ không có giao diện (Windows Server Core, Linux), kịch bản quản trị, lịch
tự động và trợ lý AI. Chữ in ra theo ngôn ngữ hệ thống – `--lang vi|en` để chọn.

Cài đặt (cách dọn, số ngày cách ly, danh sách loại trừ, mục đã chọn) dùng chung với app.

## 1. Lệnh

| Lệnh | Việc làm |
|---|---|
| `--disk` | Dung lượng các ổ đĩa, dung lượng đang cách ly |
| `--scan [--rules <mã,nhóm>] [--json] [--safe-only]` | Quét rác (chỉ đọc). Không có `--rules` = các mục đang chọn |
| `--clean [--rules …] [--mode …] [--dry-run] --yes` | Dọn. **Thiếu `--yes` chỉ in kế hoạch** (mã thoát 3) |
| `--auto [--if-free-below <N>]` | Dọn tự động (lịch): chỉ mục An toàn đang chọn; chỉ dọn khi ổ hệ thống còn dưới N% trống |
| `--rules` | Danh sách quy tắc (`*` = đang chọn) |
| `--explain <mã>` | Giải thích quy tắc: xoá gì, mức an toàn, cách tự dọn bằng tay |
| `--paths <mã>` | Đường dẫn thật của quy tắc trên máy này |
| `--history` | Lịch sử dọn |
| `--undo <mã lần dọn>` | Trả các tệp đang cách ly về chỗ cũ |
| `--report <tệp.html\|tệp.csv> [--run <mã>] [--org "<tên đơn vị>"] [--clean-report]` | Báo cáo các lần dọn (hoặc một lần dọn): HTML / CSV theo đuôi tệp; `--clean-report` = báo cáo sạch, không ghi tên tCleanKit (Pro) |
| `--quarantine` | Các lần dọn còn tệp trong cách ly |
| `--purge <mã lần dọn>` · `--purge expired` | Xả cách ly (xoá hẳn) một lần dọn · mọi lần đã quá hạn |
| `--installed [--all]` | Phần mềm đã cài, dung lượng cài đặt, tổng (Linux: chỉ ứng dụng; `--all` cả thư viện / gói hệ thống) |
| `--leftovers "<tên>" [--publisher <nhà phát hành>] [--yes]` | Tìm tệp còn sót của phần mềm **đã gỡ**; `--yes` dọn vào cách ly (hoàn tác bằng `--undo`), mã thoát 3 khi thiếu `--yes`. Registry còn sót chỉ báo |
| `--system-apps [--all] [--name <tên gói>]` | Ứng dụng Windows cài sẵn kèm lời khuyên (Gỡ được · Cân nhắc · Nên giữ) và dung lượng; `--all` cả mục Nên giữ / ngoài danh mục; `--name` tra lời khuyên một gói (mọi hệ điều hành). Gỡ trong giao diện |
| `--startup-apps` | Ứng dụng khởi động cùng máy, đang bật / đã tắt, nơi ghi (chỉ xem) |
| `--explorer-menu on\|off\|status [--off <mã,…>]` | Menu chuột phải **t C l e a n K i t ▸** của ổ đĩa / thư mục (Windows: Explorer, HKCU – không cần quyền quản trị; Linux: Nautilus, Dolphin, Nemo). Mã lệnh: `scan`, `projects`, `recycle`, `appsize`, `relocate`, `compact`, `compactos`, `open` |
| `--browser-status` · `--browser-install [chrome,edge,chromium,brave,cốc cốc,firefox]` · `--browser-uninstall [ds]` | Extension trình duyệt **tKit tinsoftware**: trạng thái từng trình duyệt · kết nối (không ghi danh sách = mọi trình duyệt có trên máy; chỉ của tài khoản hiện tại – HKCU / thư mục home) · gỡ kết nối. Extension chỉ quét chỉ đọc / mở tCleanKit, không xoá gì |
| `--restore <tên> [--to <thư mục>] [--yes]` | Tìm tệp đã dọn có tên / đường dẫn chứa `<tên>` qua mọi lần dọn, in tình trạng (đang cách ly · Thùng rác · đã xoá hẳn · đã trả lại / đã xả); `--yes` trả các tệp đang cách ly về chỗ cũ hoặc vào `--to` – không ghi đè, trùng tên thì đặt tên mới. Thiếu `--yes` → mã thoát 3 |
| `--clipboard` | Bảng tạm: loại / cỡ (không in nội dung), ứng dụng đang giữ + cách sửa, lịch sử bảng tạm; mã thoát 3 = đang bị giữ |
| `--running [--all]` | Thời gian hoạt động, RAM, 40 ứng dụng dùng nhiều bộ nhớ nhất kèm lời khuyên (chỉ xem; `--all` cả tiến trình hệ thống) |
| `--apps [--min <MB>]` | Ứng dụng chiếm nhiều chỗ: ứng dụng phổ biến (liên lạc, trò chơi, trình duyệt, diệt virus…) + thư mục dữ liệu lớn tự phát hiện (mặc định từ 300 MB), cách giảm dung lượng |
| `--upgrade-ready [--need <GB>]` | Sẵn sàng cho bản cập nhật lớn của hệ điều hành: chỗ trống ổ hệ thống (mặc định cần 20 GB), chờ khởi động lại, Windows.old, bộ đệm cập nhật / Delivery Optimization, thư mục tạm, `/boot` (Linux); gợi ý lệnh dọn. Mã thoát 3 khi có mục nên xử lý |
| `--forecast` | Dự báo dung lượng: ghi chỗ trống hôm nay rồi in từng ổ – thay đổi mỗi ngày, ước tính đầy sau bao nhiêu ngày (cần ≥ 5 ngày số liệu). Mã thoát 3 khi ổ hệ thống sắp đầy (≤ 30 ngày) hoặc dưới 10 % |
| `--usb-junk [<ổ / thư mục>] [--clean --yes]` | Tệp ẩn do hệ điều hành tạo trên USB / thẻ nhớ (`.DS_Store`, `._*`, `Thumbs.db`, `.Trashes`, `.Spotlight-V100`…); không chỉ rõ thì quét mọi ổ rời đang cắm. `--clean --yes` dọn (qua lõi dọn, có nhật ký) |
| `--extensions [--junk] [--clean-junk --yes]` | Tiện ích trình duyệt (Chrome, Edge, Brave, Cốc Cốc, Opera, Vivaldi, Firefox): nguồn cài, quyền, mục nên xem lại (ngoài cửa hàng, do chính sách cài, quyền mọi trang). `--junk` liệt kê dữ liệu thừa (bản cũ, tiện ích đã gỡ); `--clean-junk --yes` dọn vào cách ly (bỏ qua trình duyệt đang mở). Không gỡ tiện ích đang cài |
| `--browser-check` | Trình duyệt bị đổi cài đặt – chỉ xem: công cụ tìm kiếm, trang chủ, trang khởi động, chính sách trình duyệt, lối tắt trình duyệt, proxy, tệp hosts, kèm cách sửa chính thức. Mã thoát 3 khi có mục nên xem lại |
| `--malware` | Công cụ bảo vệ có sẵn (Microsoft Defender / ClamAV / XProtect): trạng thái, phát hiện 90 ngày, mục khởi động nên xem lại. Mã thoát 3 khi có mục khởi động nên xem lại |
| `--malware-scan quick\|full\|<thư mục>` | Quét bằng Defender (`MpCmdRun`) / ClamAV (`clamscan`, không `--remove`). Mã thoát 3 khi phát hiện; tCleanKit không tự xoá tệp |
| `--malware-update` | Cập nhật định nghĩa (Defender `-SignatureUpdate` / `freshclam`) |
| `--sdks [--suggested]` | Runtime & SDK đã cài (.NET SDK, Node nvm, Python pyenv, JDK, Android NDK, Rust), bản nên gỡ và lệnh gỡ chính thức – chỉ xem |
| `--policy [template]` | Chính sách của tổ chức đang áp dụng (`policy.json` – xem Hướng dẫn mục 10); `template` in tệp mẫu. Mã thoát 1 khi tệp chính sách lỗi |
| `--projects <thư mục> [--days <N>]` | Dự án lập trình trong thư mục: thư mục dựng lại được (`node_modules`, `.venv`, `target`…, chỉ khi có tệp dự án bên cạnh), dung lượng, lần sửa gần nhất; `*` = dự án ít dùng (mặc định không sửa hơn 90 ngày). Chỉ xem – dọn ở thẻ AI & Lập trình › Dự án ít dùng |
| `--relocate` | Dữ liệu ứng dụng chuyển sang ổ khác được (kho model AI, sao lưu iPhone, SDK, bộ đệm gói…): mã, dung lượng, nơi đang ở, cách chính thức |
| `--move <mã> --to <thư mục ổ khác> --yes` | Chuyển sang ổ khác, để liên kết thư mục ở chỗ cũ (Windows: junction · Linux / macOS: symlink). Thiếu `--yes` chỉ in kế hoạch |
| `--move-back <mã> --yes` | Đưa về chỗ cũ, bỏ liên kết |
| `--compact-info <thư mục>` | Kích thước, kích thước trên ổ đĩa, số tệp đã nén (Windows) |
| `--compact <thư mục> [--algo xpress4k\|xpress8k\|xpress16k\|lzx] --yes` | Nén thư mục bằng nén trong suốt của Windows (NTFS, như `compact /exe`) |
| `--uncompact <thư mục> --yes` | Giải nén thư mục |
| `--compact-os [status\|on\|off] [--yes]` | Nén hệ điều hành – Compact OS (Windows, quyền quản trị) |
| `--zalo` | Dữ liệu Zalo PC: thư mục, tài khoản, dung lượng |
| `--move-zalo <thư mục> --to <thư mục ổ khác>` | Chuyển dữ liệu Zalo sang ổ khác (junction, Windows) |
| `--unmove-zalo <thư mục>` | Đưa dữ liệu Zalo về chỗ cũ |
| `--ai` · `--ai-dups` | Kho model AI · tìm model trùng |
| `--ai-dedup --yes` | Gộp model trùng bằng hard link (PRO) |
| `--outdated` · `--upgrade <Id>` | Phần mềm có bản mới (winget / apt / Homebrew) · cập nhật một gói |
| `--schedule install\|remove\|status` | Lịch dọn tự động (PRO) theo Cài đặt |
| `--rules-json` · `--update-rules` | In bộ quy tắc đang dùng · tải bộ quy tắc mới |
| `--mcp` · `--mcp-config` | Máy chủ MCP (stdio) cho trợ lý AI · in cấu hình mẫu |
| `--mcp-clients` | Liệt kê trợ lý AI trên máy (Claude Desktop, Claude Code, Cursor, Windsurf, Antigravity, Gemini CLI, VS Code, Cline, Codex, LM Studio) và trạng thái |
| `--mcp-install <tên\|all>` · `--mcp-uninstall <tên\|all>` | Tự thêm / gỡ `tcleankit` trong cấu hình trợ lý AI (sao lưu `<tệp>.bak-tck-…`, tự sửa tệp có hai khối `{ }`) |
| `--capabilities` · `--find-app tfa\|tnk\|tva\|tck` | tKit Link: khả năng nhận lệnh · tìm app tinsoftware khác |
| `--license` · `--machine-id` · `--activate <mã>` · `--deactivate` | Bản quyền Pro |
| `--version` · `--check-update` | Phiên bản · kiểm tra bản mới |

## 2. Tùy chọn khi dọn

- `--rules` nhận **mã quy tắc** (`win.temp`, `br.chrome`) hoặc **mã nhóm** (`system`, `browser`, `chat`, `media`, `games`, `apps`,
  `ai`, `dev`, `server`),
  cách nhau dấu phẩy.
- `--mode risk` (mặc định – An toàn xoá hẳn, Cân nhắc / Chuyên gia vào cách ly) · `quarantine` (luôn cách ly) · `recycle` (Thùng
  rác) · `delete` (xoá hẳn).
- `--safe-only` – chỉ mục An toàn. `--dry-run` – in từng tệp sẽ dọn, không xoá.
- Mục của ứng dụng đang mở, mục cần quyền quản trị khi không chạy bằng quyền quản trị: tự bỏ qua, in lý do.

## 3. Ví dụ

```
tCleanKit-cli --scan
tCleanKit-cli --scan --rules browser,ai --json > rac.json
tCleanKit-cli --clean --rules win.temp,br.chrome --yes
tCleanKit-cli --clean --mode quarantine --yes
tCleanKit-cli --history
tCleanKit-cli --undo 20261215-093000
tCleanKit-cli --purge expired
tCleanKit-cli --explain win.component
tCleanKit-cli --installed
tCleanKit-cli --leftovers "FooBar Studio" --publisher "Acme"
tCleanKit-cli --system-apps --name Microsoft.BingWeather
tCleanKit-cli --apps
tCleanKit-cli --relocate
tCleanKit-cli --move ollama --to D:\AppData --yes
tCleanKit-cli --compact "C:\Program Files (x86)\Steam\steamapps\common" --algo xpress8k --yes
tCleanKit-cli --compact-os status
```

Máy chủ RDS (chạy bằng quyền quản trị, cần PRO):

```
tCleanKit-cli --clean --rules server --mode quarantine --yes
```

## 4. Mã thoát

| Mã | Ý nghĩa |
|---|---|
| 0 | Xong |
| 1 | Lỗi |
| 2 | Sai cách dùng |
| 3 | Cần `--yes` (đã in kế hoạch, chưa dọn) |
| 4 | Tính năng PRO đang khoá |

## 5. English summary

`tCleanKit-cli --scan` scans (read-only). `--clean --yes` cleans the selected rules (`--rules` takes rule or group ids; without
`--yes` it only prints the plan and exits 3). `--mode risk|quarantine|recycle|delete`, `--safe-only`, `--dry-run`. `--history`,
`--undo <run>`, `--restore <name> [--to <folder>] --yes` (restore single quarantined files, never overwrites), `--purge <run>|expired`. `--zalo`, `--move-zalo <dir> --to <dir>`, `--ai`, `--ai-dups`, `--ai-dedup --yes` (Pro),
`--outdated`, `--upgrade <id>`, `--schedule install|remove|status` (Pro), `--mcp`, `--mcp-clients`, `--mcp-install <name|all>`, `--mcp-uninstall <name|all>`
(adds / removes tcleankit in AI assistant configs, with a backup), `--explorer-menu on|off|status [--off <code,…>]` (right-click menu for drives / folders), `--browser-status`, `--browser-install [list]`, `--browser-uninstall [list]` (tKit tinsoftware browser extension – read-only scan / open tCleanKit, deletes nothing). Exit codes: 0 ok, 1 error, 2 usage, 3 needs
`--yes`, 4 Pro locked.
