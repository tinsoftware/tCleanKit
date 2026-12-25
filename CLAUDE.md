# tCleanKit – quy ước khi phát triển

> Gọi tắt khi trao đổi với AI: **tCK**. Giao diện, tài liệu, commit luôn ghi tên thật **tCleanKit**.
> Thương hiệu & quy tắc chung hệ sinh thái tinsoftware: skill **TS-SKILL** (`.claude/skills/ts-skill/SKILL.md`, bản gốc ở repo
> `tinsoftware/tVietCalendar` – sửa bên đó trước rồi chép sang), tóm tắt `docs/BRAND.md`.
> **Giao diện app PC theo tGKIT** – `docs/tGKIT.md` (bản gốc ở tFolderAudit, sửa ở đó rồi chép y nguyên sang): hộp thoại theo mẫu
> thanh đầu · nội dung cuộn · chân cố định, không ký hiệu ô vuông, thử ở 1400×1000 & 1280×620.
> Liên kết giữa các app tKit: skill **tkit-link** (`.claude/skills/tkit-link/SKILL.md`, bản gốc ở tFolderAudit).

## Ghi nhớ – vai trò của Claude

- Ý tưởng là của người dùng; Claude **tư vấn** để làm đúng chuẩn, đúng thuật ngữ, đề xuất cách tốt hơn khi thấy chưa ổn.
  Tham chiếu công cụ chính thức (Storage Sense, Disk Cleanup, `DISM /StartComponentCleanup`, `journalctl --vacuum`, `ollama rm`,
  `huggingface-cli delete-cache`) và tool cùng loại (BleachBit, CCleaner, CleanMyMac) về quy trình – **không chép** giao diện / tên /
  dữ liệu / bộ quy tắc của họ (bộ quy tắc của BleachBit là GPL – không lấy).
- Mục tiêu **ra thị trường quốc tế**: mọi chữ hiển thị dịch được (Tiếng Việt + English trước), thuật ngữ theo `docs/thuat-ngu.md`.
- Thương hiệu: chữ **t** đỏ `#F87171` (nền sáng) / vàng `#FDE047` (nền tối) + phần còn lại xanh `#3d9bff`; phông Chakra Petch
  (tiêu đề, nút, số) + Exo 2 (nội dung); biểu tượng Lucide; nút chính viết HOA (`VnUpper` – đúng dấu tiếng Việt); dữ liệu cá nhân
  (danh sách loại trừ, tên gợi nhớ tài khoản Zalo, thư mục model tự thêm) xanh lá `#3E8C66`; nhà phát triển "tinsoftware"
  (https://tinsoftware.net · tinsoftware89@gmail.com). Trang giới thiệu `https://tinsoftware.net/app/tcleankit` (`AppUrl`).
- **Cam kết an toàn (không đổi khi chưa bàn lại):** không thủ thuật hù doạ, **không dọn registry**, không tắt dịch vụ /
  xoá điểm khôi phục, **không tự gỡ phần mềm** (chỉ gỡ khi người dùng bấm, luôn qua trình gỡ chính thức – UninstallString / msiexec /X,
  `Remove-AppxPackage` cho người dùng hiện tại; tệp còn sót dọn qua `tck_clean` vào cách ly; registry còn sót chỉ báo), không đụng tài liệu / ảnh / tin nhắn / mật khẩu / cookie / lịch sử trình duyệt. Chỉ dọn mục người dùng chọn;
  quét chỉ đọc; không đi theo symlink / junction; tôn trọng `MinAge`, danh sách loại trừ; mục của ứng dụng đang mở thì bỏ qua.
  **Không bao giờ tự chạy quyền quản trị** – chỉ nút **Chạy quyền quản trị** trên thanh đầu (`BtnAdmin`, như tFA) khi người dùng bấm:
  `RelaunchAsAdmin` (`tck_sys`, `ShellExecuteW 'runas'` + `--relaunch --page <thẻ>`) rồi đóng bản cũ; mục cần quyền chỉ hỏi (`AskAdmin`).
  Lời cam kết: `ScopeNote` / `PrivacyNote` (`tck_brand`), Hướng dẫn mục 11. Chuyển sang ổ khác / nén / thu gọn ổ ảo **không xoá dữ liệu**
  (chép → so → liên kết; nén trong suốt) nên không đi qua `tck_clean`, nhưng luôn có đường lui (Đưa về chỗ cũ / Giải nén).
- Không đưa dữ liệu thật của người dùng (đường dẫn, tên tài khoản Zalo) vào repo / ảnh chụp – dùng bản mẫu `TCK_DEMO=1`.
- **Chuẩn tKit 12/2026** (bản mẫu tFolderAudit 1.0.25 – tGKIT mục 5, skill tkit-link mục 6c): bấm logo = Giới thiệu
  (`TTckHeader.OnLogoClick`); **nút phiên bản** `BtnVer` ở đầu dãy nút bên phải, trước *Chạy quyền quản trị* (`RefreshVerBtn` / `BtnVerClick`;
  trạng thái `UpdStateOf` trong `tck_update` từ `Settings.UpdLatest` / `UpdPub` – nhớ sau mỗi lần kiểm tra được, ngày lấy từ `published_at` /
  `published` của `tCleanKit-update.json`): xanh `bkOk` mới nhất · cam `bkWarn` có bản mới / đang tải (`FVerDl`) / chờ khởi động lại (`FUpdZip`) ·
  đỏ `bkErr` đã cũ (bản mới đã ra ≥ 30 ngày hoặc cách ≥ 2 bản – `UpdOldReason` thành dòng đầu bảng cập nhật) · tối chưa kiểm tra; thiếu chỗ
  thì `LayoutHeader` lần 2 thu nút Quản trị còn biểu tượng, lần 3 thu nút phiên bản còn số. Ứng dụng liên kết cài vào thư mục chọn
  (`KitPickDir` → `KitInstallTo`) + **Di chuyển…** (`KitMoveDialog`, chỉ khi đã có); Cài đặt › Bản quyền & cập nhật › **Thư mục cài**
  (Mở thư mục · Di chuyển… chính tCleanKit – `SMoveSelfClick`: bản portable nhả khoá 1 phiên trước khi chép, chạy exe mới
  `--relaunch --moved-from "<cũ>"`; bản mới `MovedCheck` (~1,5 giây) → `KitHandleMoved` → `TckAfterMove`: cài lại lịch dọn tự động,
  ghi lại MCP cho trợ lý AI đã thêm). Thử màu nút: `TCK_DATA` với `settings.json` có `updLatest` / `updPub` (yyyy-mm-dd).

## Sản phẩm (bản 0.1 – GĐ1)

Thẻ: **Dọn dẹp** (màn hình máy tính lớn: QUÉT RÁC → màn hình bừa bộn → robot hút bụi dọn → SẠCH BONG!) · **Dọn tuỳ chọn** (EN *Custom clean*; quy tắc,
mức an toàn, đường dẫn thật, cách tự dọn bằng tay) · **Dung lượng** (không xoá gì: **Chuyển sang ổ khác** – dữ liệu lớn của
ứng dụng + liên kết thư mục ở chỗ cũ, kèm *cách chính thức* của ứng dụng; **Nén** – Compact OS, nén thư mục WOF; **Thu gọn ổ ảo** – `.vhdx` WSL 2 / Docker Desktop) · **AI & Lập trình** (kho model Ollama / Hugging Face / LM Studio, model trùng →
hard link, cache pip / npm / Docker…, **Dự án ít dùng** – node_modules / .venv / target… của dự án lâu không sửa → cách ly) · **Dữ liệu ứng dụng** (EN *App data*; Dung lượng ứng dụng – tự tìm ứng dụng chiếm chỗ + cách giảm; Zalo: dung lượng, tài khoản, chuyển sang ổ khác bằng junction; Rác ứng dụng) ·
**Phần mềm** (Đã cài đặt: dung lượng cài đặt, Gỡ cài đặt bằng trình gỡ chính thức, tệp còn sót → cách ly; Ứng dụng cài sẵn – Appx của Windows kèm lời khuyên Gỡ được / Cân nhắc / Nên giữ, gỡ cho tài khoản hiện tại; Khởi động cùng máy – chỉ xem; **Đang chạy** – ứng dụng gộp như Trình quản lý tác vụ + lời khuyên, kết thúc tác vụ chỉ khi bấm; Cập nhật: winget / apt / Homebrew – thẻ Hệ thống cũ đã gộp vào đây, giống Cài đặt › Ứng dụng của Windows 11) · **Lịch sử & cách ly** (hoàn tác, xả) · **Cài đặt**. Bản dòng lệnh `tCleanKit-cli` + máy chủ MCP.
Free / Pro như tKit: Pro = lịch tự động, gói máy chủ, gộp model trùng, cho trợ lý AI dọn, báo cáo sạch (`tck_pro`).

## Kiến trúc (src/)

| Unit | Vai trò | LCL? |
|---|---|---|
| `tck_brand` | tên, phiên bản, màu, `PrivacyNote`, `ScopeNote`, `RulesUrl` | không |
| `tck_sys` | `DataDir` (`TCK_DATA`), `RunCapture`, `FindTool`, khoá 1 phiên, `HumanBytes`, `DiskFreeOf` | không |
| `tck_rules` | **bộ quy tắc là dữ liệu**: `data/rules.json` (nhúng `RULES_JSON` trong `assets/tck_data.res`; bản tải mới `DataDir/rules.json` ưu tiên – `LoadRules`), `TRule` (id, nhóm, HĐH, tên / mô tả / cách tự dọn vi+en, đường dẫn có biến môi trường + `*`, mẫu tên tệp, `MinAge`, mức 0/1/2, `Close`, `Admin`, `Pro`, loại `files / recyclebin / command / docker / report / ollama-orphans / zalo-cache / zalo-media`), `WildMatch`, `RulePaths`; `LoadRulesJson(…, Apply=False)` chỉ kiểm tra (bộ tải về); `UnsafeRulePath` từ chối cả bộ khi có đường dẫn gốc ổ / thư mục người dùng / Tài liệu / Windows / Program Files không kèm mẫu tên tệp | không |
| `tck_scan` | `TScanJob` / `TScanThread`: quét **chỉ đọc**, không vào symlink / junction, ghi từng tệp + cỡ; `DedupResults` – tệp hai quy tắc cùng nhận chỉ thuộc quy tắc đứng trước; Ollama mồ côi chỉ blob cũ hơn 1 ngày, manifest hỏng → chỉ dọn tệp tải dở; `IsExcluded` mở rộng `~` / `%BIEN%`; tiến trình đang chạy (`RunningOf`), `IsElevated`, `RuleCmdExe` | không |
| `tck_clean` | `TCleanJob` / `TCleanThread`: `ActionFor` (theo `CM_BY_RISK`: mức 0 xoá hẳn, 1–2 cách ly · `CM_QUARANTINE` · `CM_RECYCLE` · `CM_DELETE`), cách ly `DataDir/quarantine/<run>/manifest.tsv`, nhật ký `clean-log/<run>.csv`, Thùng rác (Windows `SHFileOperationW` / freedesktop / macOS), lệnh dọn (DISM, journalctl, docker prune – giới hạn 30 phút), `UndoRun` (khác ổ → chép rồi xoá `MoveByCopy`; tệp chưa trả được giữ lại trong `manifest.tsv`, `Undone` chỉ khi hết), `PurgeRun`, `PurgeExpired`; `manifest.tsv` ghi **dần từng dòng** (`FManFs` – app tắt giữa chừng vẫn hoàn tác được); lúc dọn **kiểm tra lại** ứng dụng đang mở (`RunningOf`), `MinAge`, liên kết; thư mục rỗng chỉ gỡ **thư mục cha của tệp vừa dọn** (đi ngược tới gốc quy tắc) – KillBase mới gỡ cả cây; `QuarantineBytes` nhớ 120 giây | không |
| `tck_model` | `TSettings`, `TRunInfo`, `TStore` (`settings.json`, `runs.json` giữ 200 lần), `NewRunId` (duy nhất kể cả cùng giây), `AuditLog` | không |
| `tck_jobs` | `PickRules`, `ScanSync`, `ApplySelection`, xuất văn bản / Markdown / JSON, ổ đĩa, kế hoạch MCP (`SavePlan` / `CheckPlan` – mã 6 số, 10 phút, dùng 1 lần) | không |
| `tck_zalo` | `ZaloScan` (thư mục mặc định + **`ZaloExtraDirs`**: vị trí lưu trữ Zalo đã đổi / thư mục lưu tệp tải về tìm trong tệp cấu hình Zalo – đường dẫn `X:\…` có chữ zalo, cả chuỗi UTF-16 – và `ZaloData` / `Zalo Received Files` ở gốc / cấp 1 ổ cứng, + thư mục người dùng thêm `Settings.ZaloDirs` (dữ liệu cá nhân); nhớ 5 phút; quy tắc `zalo-cache` / `zalo-media` cũng quét qua hook `RuleExtraPaths` của `tck_rules`; thư mục lồng nhau / đích junction không đếm hai lần; tài khoản = thư mục có mã số (toàn số ≥ 6 hoặc dãy số ≥ 9 trong tên), sâu tới 2 cấp, gộp theo mã ở mọi chỗ, `Changed` = tệp mới sửa nhất (`WalkAcc`), `ZaloLastUse` – lâu không dùng ≥ 90 ngày chỉ gợi ý xoá trong Zalo), `ZaloMove` / `ZaloUnmove` (Windows) = `RelocMove` / `RelocBack` với `Zalo.exe`, nhật ký `zalo-moves.tsv` | không |
| `tck_relocate` | Dung lượng › Chuyển sang ổ khác: danh mục `RelocCatalog` (Ollama, LM Studio, Hugging Face, sao lưu iPhone, Telegram, Android SDK / AVD, Gradle, NuGet, npm, pip – mỗi mục có `Official` = cách chính thức), `RelocScan`, `RelocMove` (đóng app → chưa là liên kết → khác ổ, không ổ rời / mạng → đủ chỗ +512 MB → chép giữ ngày / thuộc tính / quyền, symlink bên trong chép nguyên → so số tệp & byte → `.tck-old` → junction (Win) / symlink → xoá; lỗi thì trả lại; `moves.tsv`), `RelocBack`, `LinkTarget`, `DirStats`, `SameVolume`. **Windows: tệp reparse (tệp nén WOF, OneDrive) là tệp thường – chỉ thư mục reparse mới là liên kết** (`IsLinkEntry`) | không |
| `tck_compact` | Dung lượng › Nén (Windows 10+, NTFS): `wofutil.dll` nạp động – `CompactDir` / `UncompactDir` (XPRESS 4K/8K/16K, LZX; bỏ tệp < 8 KB, đuôi đã nén, tệp đang mở), `CompactMeasure` (`GetCompressedFileSizeW`), `CompactRefuse` (gốc ổ, thư mục Windows, không NTFS), `CompactOsState` (đoán qua tệp hệ thống đã nén WOF) / `CompactOsSet` (`compact /CompactOS:always\|never`, quyền quản trị) | không |
| `tck_vdisk` | Dung lượng › **Thu gọn ổ ảo** (Windows): `VDiskList` (WSL 2 – HKCU `Lxss\*` BasePath + VhdFileName; Docker Desktop `%LOCALAPPDATA%\Docker\wsl\…`), `VDiskBlockers` (Docker Desktop đang chạy), `VDiskCompact` (`wsl --shutdown` → script `diskpart` attach readonly / compact vdisk / detach, giới hạn 60 phút; lỗi thì detach) – không xoá dữ liệu nên không qua `tck_clean`; cần quyền quản trị (`AskAdmin`) | không |
| `tck_appsize` | Dữ liệu ứng dụng › Dung lượng ứng dụng: `AppCatalog` (ứng dụng phổ biến theo loại chat / media / games / browser / security / cloud / dev, mỗi mục có `Tip` = cách giảm đúng của ứng dụng, `Filter` lọc thẻ Dọn tuỳ chọn, `Reloc` mã Chuyển sang ổ khác) + tự phát hiện thư mục ≥ 300 MB trong AppData / ProgramData / `~/.config`… (gộp theo tên, trừ phần thuộc danh mục, `PrettyPackageName`); `AppSizeScan` chỉ đọc, dừng được; CLI `--apps` | không |
| `tck_ai` | `AiStores`, `AiModelFiles` (≥ 50 MB, tên Ollama / HF), `AiFindDuplicates` (băm 4 MB đầu + cuối), `AiDedupGroup` (SHA-256 toàn tệp, cùng ổ, hard link, tự hoàn lại khi lỗi) | không |
| `tck_installed` | Phần mềm › Đã cài đặt: `ListInstalled` (Windows: registry Uninstall HKLM 64/32 + HKCU, chỉ đọc, bỏ SystemComponent / bản cập nhật; Linux: dpkg / rpm + Flatpak + Snap, `IsApp` = gói có `.desktop`; macOS: /Applications), `EstimatedSize` hoặc đo thư mục cài đặt; `RunUninstaller` (`ShellExecuteExW` UninstallString, MSI `/X`, chờ khoá Uninstall biến mất ≤ 30 phút); `FindLeftovers` (thư mục cài đặt, trùng tên / nhà phát hành › tên, lối tắt; bỏ tên phần mềm khác còn cài; registry chỉ báo); `LeftoversToResult` → quy tắc nội bộ `tck.leftovers` (`LEFTOVER_RULE`, mức 1, `KillBase`) qua `tck_clean` cách ly; **dữ liệu có thể mồ côi** `MarkOrphans` (chỉ Windows: mục tự phát hiện của Dung lượng ứng dụng không khớp tên / nhà phát hành / thư mục cài đặt của phần mềm còn cài, không sửa trong `ORPHAN_DAYS` 60 ngày; bỏ gói Store, `ORPHAN_KEEP`) → `OrphanToResult` (cùng `tck.leftovers`, chỉ khi người dùng chọn); CLI `--installed`, `--leftovers` | không |
| `tck_sysapps` | Phần mềm › Ứng dụng cài sẵn / Khởi động cùng máy: `SysAppCatalog` (**dữ liệu `data/sysapps.json`** – nhúng `SYSAPPS_JSON`, bản `DataDir/sysapps.json` ưu tiên; mẫu tên gói Appx viết thường → tên / lời khuyên vi+en, mức `remove / consider / keep`; mục đầu khớp thắng – mục chung `generic` để cuối), `ListSysApps` (PowerShell `Get-AppxPackage`, bỏ framework / gói tài nguyên, ngoài danh mục: chữ ký System → Nên giữ, còn lại `slOther`; đo thư mục cài + `%LOCALAPPDATA%\Packages\<họ gói>`), `RemoveSysApp` (`Remove-AppxPackage` **chỉ tài khoản hiện tại** – không `-AllUsers`, không gỡ gói provisioned; tên gói kiểm ký tự), `StoreLink` (cài lại); `ListStartup` chỉ đọc (Run HKCU / HKLM 64 / 32, thư mục Startup, `StartupApproved` byte lẻ = đã tắt; Linux autostart; macOS LaunchAgents); CLI `--system-apps [--name]`, `--startup-apps` | không |
| `tck_report` | báo cáo dọn (Lịch sử › **Xuất báo cáo…**, CLI `--report <tệp.html\|.csv> [--run] [--org] [--clean-report]`): `WriteCleanReport` – HTML một trang (tổng, từng lần dọn, từng mục theo nhóm đọc từ nhật ký CSV) / CSV (BOM, một dòng mỗi mục); báo cáo sạch chặn lúc ghi bằng `ProClean` (tGKIT), `Settings.ReportClean` / `ReportOrg` (tên đơn vị – dữ liệu cá nhân); `RunSourceName` / `RunStatusName` dùng chung với thẻ Lịch sử | không |
| `tck_projscan` | AI & Lập trình › **Dự án ít dùng**: bộ quy tắc **dữ liệu `data/devjunk.json`** (nhúng `DEVJUNK_JSON`, bản `DataDir/devjunk.json` ưu tiên; **dùng chung bản web** – `sync-data.mjs` → `web/public/junk-data.js`): thư mục dựng lại được (`names`) chỉ nhận khi `mark` khớp (`parent` tên trong thư mục cha · `parentExt` đuôi · `self` tên bên trong – HOẶC; `{}` = luôn); `ProjScan` chỉ đọc, không vào liên kết, bỏ `.git` / AppData / `~/Library` / cache dùng chung, lần sửa gần nhất của dự án (ngoài các thư mục đó) → `Stale` (`staleDays` 90); `ProjToResult` → quy tắc nội bộ `tck.devjunk` (`DEVJUNK_RULE`, mức 1, `KillBase`) qua `tck_clean` cách ly; CLI `--projects <thư mục> [--days N]` (chỉ xem) | không |
| `tck_procs` | **thời gian hoạt động / RAM / Đang chạy**: `SysUptime` (Windows `GetTickCount64` = Trình quản lý tác vụ, Khởi động nhanh không đặt lại; Linux `/proc/uptime`; macOS `kern.boottime`), `RebootPending` (chỉ đọc: `WindowsUpdate\Auto Update\RebootRequired`, `Component Based Servicing\RebootPending`; `/var/run/reboot-required`), `MemInfo`; `ListRunning` gộp theo tệp chạy (Windows Toolhelp + `K32GetProcessMemoryInfo` min(WorkingSet, PrivateUsage) + FileDescription, chủ = SID token; Linux `/proc` RssAnon+RssShmem; macOS `ps`; CPU đo 2 lần), `CRITICAL` (không bao giờ kết thúc), `AdviseRunning` (lời khuyên theo tên); `EndApp` chỉ tiến trình của tài khoản đang dùng – lần 1 WM_CLOSE / SIGTERM, giao diện hỏi lại mới buộc (`TerminateProcess` / SIGKILL); `RestartComputer` (`shutdown /r /t 0` không /f · `systemctl reboot` · osascript restart) chỉ khi người dùng xác nhận; **không "dọn RAM"**; CLI `--running [--all]` | không |
| `tck_clip`, `tck_clipform` | **Bảng tạm** (biểu tượng khay màn hình lớn `SetClip` – `ClipPeek` KHÔNG mở bảng tạm, chỉ `CountClipboardFormats` / `IsClipboardFormatAvailable` / `GetOpenClipboardWindow`; vàng khi đang bị giữ 2 lần liên tiếp): `ClipInspect` (mở một lần: cỡ, ký tự, ảnh, số tệp; nhạy cảm = `ExcludeClipboardContentFromMonitorProcessing` / `CanIncludeInClipboardHistory`=0 / `x-kde-passwordManagerHint` → không bao giờ hiện), `ClipText` chỉ khi bấm Hiện (tự ẩn 10 giây), chẩn đoán ứng dụng đang giữ (`PidApp` của `tck_procs`) + `ClipHolderTip` (UltraViewer / TeamViewer / AnyDesk, rdpclip – `RestartRdpclip`, Unikey / EVKey, Ditto, Office), `ClipClear` / `ClipHistoryClear` (WinRT `Clipboard.ClearHistory` qua PowerShell) chỉ khi bấm + hỏi lại – không hoàn tác được nên không qua `tck_clean`; `ClipHistory` chỉ đọc registry; không chạy nền theo dõi, không lưu lịch sử; Linux wl-clipboard / xclip / xsel, macOS osascript / pbpaste; CLI `--clipboard` (mã 3 = đang bị giữ); `TCK_DLG=clip` | không / có |
| `tck_soft` | `ListOutdated` / `UpgradeOne` (winget / apt / brew; `ParseWinget` theo vị trí cột) | không |
| `tck_sched` | lịch dọn tự động: Task Scheduler (`tinsoftware\tCleanKit-auto`, XML) / systemd user timer / launchd → `tCleanKit-cli --auto` | không |
| `tck_mcp` | máy chủ MCP stdio: 8 công cụ chỉ đọc + `clean_confirm` / `undo_run` (cần `McpWrite` + Pro); dọn luôn qua `plan_clean` (mã xác nhận) | không |
| `tck_mcpclients` | tự thêm / gỡ máy chủ MCP `tcleankit` vào cấu hình trợ lý AI trên máy (skill tkit-link mục 7a – chép `tfa_mcpclients` của tFolderAudit): Claude Desktop (cả bản Store), Claude Code, Cursor, Windsurf, Antigravity, Gemini CLI, VS Code, Cline, Codex, LM Studio; sao lưu `.bak-tck-…`, `McpRepairJson` gộp nhiều khối `{ }`; Cài đặt › Trợ lý AI (`McpCliClick`, `McpCliRefresh`), CLI `--mcp-clients` / `--mcp-install` / `--mcp-uninstall`, e2e HOME giả | không |
| `tck_cli` | bản dòng lệnh (xem `docs/huong-dan-dong-lenh.md`); mã thoát 0 / 1 / 2 / 3 cần `--yes` / 4 Pro | không |
| `tck_drive` | `TDriveTile` – ô ổ đĩa trên cùng thẻ Dọn dẹp (hình ổ, % đã dùng, rê chuột phóng to số %) | có |
| `tck_stage` | `TStage` – **màn hình máy tính lớn** thẻ Dọn dẹp (thanh tác vụ có khay `SetTray`: *Đã chạy …* – vàng ≥ `UPTIME_WARN_DAYS` 7 ngày / chờ khởi động lại, bấm → hỏi rồi Khởi động lại · *RAM %* – vàng ≥ 85 %, bấm → Phần mềm › Đang chạy · biểu tượng *Bảng tạm* – bấm → hộp thoại Bảng tạm; `RefreshTray` 30 giây): trạng thái `ssIdle / ssScanning / ssMessy / ssCleaning / ssSpotless`, ảnh SVG gốc tự vẽ `assets/stage/*.svg` → PNG `ST_*` (`gen_assets.py`), co giãn bằng `TLazCanvas` + Mitchell; tô gradient qua `Grad` (đặt lại `Pen.Style := psSolid` – `GradientFill` của LCL vẽ bằng bút, bút `psClear` sót lại làm Windows không tô → bóng ma) (ảnh 32 bit có alpha: `Init_BPP32_B8G8R8A8_BIO_TTB` gán qua biến – gán thẳng vào thuộc tính `DataDescription` bị mất), chữ trên màn hình theo **pixel** (`PxFont` – Windows phóng to 125 % / 150 % không làm chữ đè nút), bố cục theo vùng: chữ trên – nút ở giữa khoảng còn lại – dòng trạng thái sát thanh tác vụ, chữ nhỏ có nền tối (`TextBgC`), ô nhóm tự thu (`DrawChips`), nút phụ co theo màn hình (`FPillH`) và xuống hàng dưới nút chính khi hẹp; rác = biểu tượng tệp thật tự vẽ (`j_tmp` · `j_log` · `j_dump` · `j_zip` · `j_model` · `j_video` · `j_package` · `j_cache` · `j_photos` · `j_crumple` – xoay vòng, tối đa 12 món theo thang log, chỉ ở hai cột trái / phải; vùng có chữ / bảng / ô nhóm / nút ghi vào `FBlocks` (`Blk`) – rác chạm vào thì dạt ra mép ngoài, vẫn vướng thì không vẽ, vùng đổi thì vẽ lại), nút chính lục giác bo góc theo logo tinsoftware (`btn_scan/stop/clean[_hot|_down].svg` – viền dải vàng → xanh, lõi theo trạng thái; vòng tiến độ chạy theo viền lục giác), biểu tượng màn hình nền / thanh tác vụ là **lối tắt** (`SC_*`, `OnShortcut` → `StageShortcut` ở tck_main: Dung lượng · Thùng rác · Dữ liệu ứng dụng · Phần mềm / Dọn tuỳ chọn · bộ nhớ đệm trình duyệt · Zalo · AI & Lập trình · Lịch sử), robot đi zigzag hút rác, pháo giấy; `Anim` tắt hiệu ứng; hai bên màn hình: lục giác app tKit (`SetKits` – trái tFolderAudit, tNetKit · phải tBox, tVideoAuto; logo `assets/brand/apps/*.svg` → `ST_KIT_*`; bấm: app có trên máy thì mở, chưa có thì trang giới thiệu) | có |
| `tck_main` | cửa sổ chính, 8 thẻ (thanh thẻ hẹp: thẻ không chọn chỉ còn biểu tượng – `TTabBar.Measure`), việc nền `TBgTask` (tiến độ chép / nén: `OnBgProg` ghi dưới `FProgLock`, đồng hồ đọc), cập nhật, bản mẫu `TCK_DEMO` | có |
| `tck_dialogs` | Giới thiệu (tGKIT mục 7: khối tác giả nền nhạt + **một dòng Ủng hộ** → tinsoftware.net/gioi-thieu#lien-he, không số tài khoản trong app; mục Hướng dẫn: sử dụng (F1) · dòng lệnh), `AskConfirm`, `AskText` (dữ liệu cá nhân xanh lá), Có bản mới, đếm ngược | có |
| `tck_update` (`*.old` chỉ xoá đúng tệp do lần tự cập nhật trước tạo – `tCleanKit-update-old.txt`), `tck_license`, `tkit_license`, `tkit_ed25519`, `tkit_sha256`, `tck_pro`, `tck_proform` | tự cập nhật; mã kích hoạt tKit: mã lẻ `TCK-…` / `TCK1-…` **và mã trọn bộ tKit** `TKS-…` / `TKS1-…` (v:2, mở mọi app tKit, kho chung `tkit.lic`, mã máy chung `KitSuiteMachineId`; `TLicense.Suite`, `ProSettingsText` = tình trạng + "Áp dụng cho"), dùng thử 30 ngày. `tkit_*` = **lõi chung tKit chép y nguyên từ tFolderAudit** (bản gốc ở đó, không sửa ở đây; khoá công khai `PUB_KEYS` trong `tkit_license`) | — |
| `tkit_link`, `tck_kitlink` | tKit Link – `tkit_link` chép **y nguyên** từ tFolderAudit; `TCK_PAGES`, `TCK_CAPS` (`page,scan,mcp,mcp-clients,capabilities,find-app` – thêm thì sửa bảng mục 5 của skill ở bản gốc tFolderAudit), nhận `--page <clean\|details\|storage\|ai\|apps\|software\|history\|settings\|scan>` (`system` cũ → Phần mềm › Ứng dụng cài sẵn); **liên kết sang tFolderAudit** (`OpenInTfa` → `KitOpenApp('tfa')`, tCK chỉ chỉ chỗ – không làm lại tính năng của tFA): Dọn tuỳ chọn › Thùng rác `BtnInfoTfa` → `--page recycle` · bấm ô ổ đĩa (`DriveClick`) → `"<ổ>" --page tree` / `--page disk` · AI › tệp trùng khác → `"<kho / thư mục người dùng>" --page dup` · Dung lượng ứng dụng → `"<thư mục>" --page tree` | — |
| `tck_ui`, `tck_field`, `tck_combo`, `tck_menu`, `tck_subnav`, `tck_assets`, `tck_promo`, `tck_guide`, `tck_guideform`, `tck_i18n` | bộ giao diện tGKIT, Hướng dẫn, i18n | — |

- Luồng nền (`TScanThread`, `TCleanThread`, `TBgTask`, `TUpdTask`) **không gọi ngược** vào giao diện: đồng hồ 300 ms hỏi tiến độ.
- Lõi không phụ thuộc LCL để `tckcli` build bằng `fpc` thường (không dùng unit `Masks` – dùng `WildMatch`).
- Unit có `Windows` trong `uses`: gọi rõ `SysUtils.DeleteFile / RenameFile / RemoveDir / FindClose`, `SyncObjs.TCriticalSection` (trùng tên).
  Hàm WinAPI FPC chưa khai báo (`GetFinalPathNameByHandleW`, `CreateHardLinkW`) tự khai `external 'kernel32.dll'`.

## Thêm / sửa quy tắc dọn

- Nhóm: `system`, `browser`, `chat` (ứng dụng liên lạc), `media`, `games`, `apps` (ứng dụng khác), `ai`, `dev`, `server` –
  thẻ Ứng dụng › Rác ứng dụng hiện `chat`, `media`, `games`, `apps`; AI & Lập trình hiện `ai`, `dev`.
- Sửa `data/rules.json` (id duy nhất `<hđh|nhóm>.<tên>`; có đủ `vi` / `en` / `dvi` / `den` / `how_vi` / `how_en`; đường dẫn dùng biến
  `%LOCALAPPDATA%`, `~`, `*` cho hồ sơ). Mức: 0 An toàn (cache tự tạo lại) · 1 Cân nhắc (mất tiện lợi / tải lại) · 2 Chuyên gia.
  **Không** thêm quy tắc xoá dữ liệu người dùng, registry, `WinSxS` / `Installer` xoá tay. Rồi `bash scripts/build-assets.sh` (kiểm tra
  JSON, dựng `tck_data.res`) + `node web/scripts/sync-data.mjs` – commit cả `.res` và `web/src/data.js`. Bản phát hành bộ quy tắc: CI đăng `data/rules.json` thành `tCleanKit-rules.json` trong mỗi Release; `RulesUrl` = `releases/latest/download/tCleanKit-rules.json` của tCleanKit-releases (Cài đặt › Tải bộ quy tắc mới, `--update-rules`).
- Đường dẫn ứng dụng chưa thử trên máy thật (VD Zalo các bản mới) ghi rõ trong mô tả / hướng dẫn, chờ phản hồi người dùng.

## Bản web (`web/`)

- **https://tcleankit.tinsoftware.net** – Cloudflare Worker cùng khung bản web tNetKit / tFolderAudit (xem `web/README.md`): Cẩm nang tự dọn
  (`/don-dep/<slug>` · `/en/clean/<slug>`, slug = id quy tắc `.` → `-`) + Có nên gỡ ứng dụng cài sẵn (`/co-nen-go/<id>` · `/en/should-i-remove/<id>`).
  + **Quét thư mục** (`/quet` · `/en/scan`, `public/scan.js` + lõi `public/junk.js` – `DIR_RULES` cần tệp đánh dấu bên cạnh, `FILE_RULES`, `analyze`):
  rác dự án lập trình, dự án ít dùng, bộ cài, tải dở, tệp nén đã giải nén… – **chỉ đọc** tên / cỡ / ngày sửa, không xoá (trình duyệt không cách ly được),
  không lặp tFolderAudit web (dung lượng, tệp lớn, tệp trùng). Thư mục dự án (`DIR_RULES`) lấy từ `data/devjunk.json` (dùng chung bản máy tính – `junk-data.js` tự sinh); nhóm tệp (`FILE_RULES`) chỉ ở web – bản máy tính dùng quy tắc `dl.partial` / `dl.installers` (thư mục Tải về) trong `rules.json`.
  Trình duyệt không dọn được gì ngoài đó; nút tải bản máy tính.
  + **Blog** (`/blog`, `/blog/<slug>`, `/blog/cat/<chủ đề>` · `/en/blog…` – TS-SKILL mục 5; `/chuyen-muc/`, `/category/` cũ → 301): bài ở `web/src/articles.js`, trang `web/src/artpage.js`.
  Nội dung công khai: chỉ cách làm chính thức của HĐH / ứng dụng + tính năng **thật** của tCleanKit (đối chiếu hướng dẫn sử dụng), không hù doạ, ví dụ không dùng dữ liệu thật; đổi tính năng thì sửa bài liên quan.
- Dữ liệu **dùng chung** với bản máy tính: sửa `data/rules.json` / `data/sysapps.json` / `data/devjunk.json` → `bash scripts/build-assets.sh` **và**
  `node web/scripts/sync-data.mjs` (CI `--check`). Chữ giao diện web trong `T` (`web/src/page.js`), vi / en đủ khoá như nhau.
- **Đã công khai** – `PUBLIC = true` (page.js): index, sitemap đủ trang; noindex vẫn bật được từ Quản trị (`basic.noindex`). Cấu hình quản trị: tVietCalendar `api/site?id=tck`.
- Kiểm thử: `cd web && npm test`. Ảnh chia sẻ: `python3 web/scripts/og.py`.

## Quy ước mã

- Giao diện dựng bằng code (không .lfm); DPI: `S()`; cỡ chữ `FS(pt)`; màu / phông / biểu tượng: `src/tck_ui.pas`.
- Biểu tượng Lucide trong `assets/tck_assets.res` – **biểu tượng mới phải thêm tên vào `ICONS` trong `scripts/gen_assets.py`**
  (đúng bộ màu: W trắng · D tối · B xanh · M xám · O xanh lá) rồi `scripts/build-assets.sh`. Ảnh sân khấu: `assets/stage/*.svg` (tự vẽ).
- Biến cục bộ không đặt tên `s` / `Top` / `Left` / `Name` / `Text` / `Hint` trong form (trùng `S()` / thuộc tính).
- **i18n:** chuỗi hiển thị viết tiếng Việt trong `_('…')`, **không quá 255 byte**; sửa xong chạy `python3 scripts/i18n.py` rồi **dịch mục mới
  trong `lang/en.po`** theo `docs/thuat-ngu.md` (commit `.pot`, `.po`, `src/tck_lang_data.inc`). Chuỗi kỹ thuật: `{noi18n}` cuối dòng.
- Ô chọn `TTckCombo`, ô số `TTckSpin`, menu `TTckPopup`, bảng: `WrapBox` sau khi đặt Parent + Align. Nút lề phải trong chân hộp thoại `Tag := 1`.
- **Bảng nào cũng sắp xếp được** (bấm tiêu đề cột tự vẽ `TTableHead` – `CompareCells` so dung lượng / số / ngày / phiên bản):
  dòng ↔ dữ liệu tra bằng `ListRow(Item)` / `ListItemOfRow(Lv, k)` (tck_field), **không dùng `Item.Index` / `Items[k]`**.
  Bảng có nhóm tự xếp: `ListHead(Lv).OnSort` (Dọn tuỳ chọn – `RulesSort`, xếp trong từng nhóm).
- Mọi thao tác xoá đi qua `tck_clean` (ghi nhật ký, cách ly theo mức) – không xoá trực tiếp ở giao diện / MCP / CLI.

## Kiểm tra

- Linux: `lazbuild --ws=gtk2 tck.lpi`; dòng lệnh `fpc -O2 -dTCK_CONSOLE -Fusrc -FUlib/cli -FEbin tckcli.lpr`.
- Chạy thử dòng lệnh trên thư mục giả (quét → dọn → cách ly → hoàn tác → xả, MCP 2 bước): `bash tests/e2e.sh`.
- Mã chỉ-Windows: `bash scripts/cross-win64.sh` (biên dịch chéo `bin/tCleanKit.exe`, lần đầu ~5 phút);
  CLI: `ppcx64 -Twin64 -Fu$HOME/.cache/tck-cross/win64u -dTCK_CONSOLE -Fusrc -FUlib/cliw -FEbin tckcli.lpr`.
- Ảnh giao diện: `TCK_DATA=<thư mục tạm> TCK_DEMO=1 TCK_STATIC=1 xvfb-run ./bin/tCleanKit` với `TCK_STAGE=idle|scan|messy|clean|done`,
  `TCK_TAB=0..7` (Dọn dẹp · Dọn tuỳ chọn · Dung lượng · AI & Lập trình · Dữ liệu ứng dụng · Phần mềm · Lịch sử & cách ly · Cài đặt),
  `TCK_STOPAGE=0..2` (Chuyển sang ổ khác · Nén · Thu gọn ổ ảo – bảng mẫu), `TCK_AIPAGE=0..2` (Kho model AI · Bộ nhớ đệm AI & lập trình · Dự án ít dùng – bảng mẫu `DemoProj`),
  `TCK_APPPAGE=0..2` (Dung lượng ứng dụng · Zalo · Rác ứng dụng), `TCK_SETPAGE=0..5` (Chung · Dọn dẹp & an toàn · Lịch tự động · Trợ lý AI (MCP) · Ứng dụng liên kết · Bản quyền & cập nhật – giống tFA),
  `TCK_SOFTPAGE=0..4` (Đã cài đặt · Ứng dụng cài sẵn · Khởi động cùng máy · Đang chạy – bảng mẫu `DemoRun` · Cập nhật – `SoftNavChange` tự đọc trang lần đầu mở), `TCK_LEFT=1` (bảng tệp còn sót mẫu), `TCK_SOFT=1` (danh sách cập nhật mẫu), `TCK_DLG=about|pro|confirm|text|update|restart|clip`, `TCK_ADMIN=1|warn` (hiện nút Chạy quyền quản trị ngoài Windows; `warn` = giả chưa có quyền). `TCK_DATA` cũng tắt tự kiểm tra cập nhật.
- Tự cập nhật: `UpdateRepo` (`tinsoftware/tCleanKit-releases`) → `UpdateRepo2` (`tinsoftware/tCleanKit`) → `UpdateJsonUrl`; cách làm như tNetKit.
- Phát hành: Actions › Run workflow › tích *Phát hành bản mới* – số tự tăng `VERSION` + `.n`; ghi chú tự sinh từ lịch sử git
  (`scripts/release-notes.sh`). Cần secret `RELEASES_TOKEN` để đăng lên `tCleanKit-releases`. CI đóng gói Windows (zip, tạo Release) · Linux `tCleanKit-linux-x86_64.tar.gz` (GTK2, build trên Ubuntu 24.04) · macOS `tCleanKit-macos.zip` (.app chưa ký, `continue-on-error`) – Linux / macOS chờ Release của Windows rồi thêm file + `.sha256` bằng `scripts/release-add.sh`. **Không** tự đổi `VERSION`.
- **Hướng dẫn sử dụng** `docs/huong-dan-su-dung.md` (vi) + `docs/user-guide.md` (en) + `docs/huong-dan-dong-lenh.md` + Cẩm nang tự dọn
  `docs/tra-cuu.md` / `docs/reference.md`: đổi tính năng → **sửa cả 2 bản** rồi `scripts/build-guide.sh` (CI `gen_guide.py --check`).
  Giữ số mục giống nhau – F1 mở mục theo thẻ (`TabSec`: Dọn dẹp 3 · Dọn tuỳ chọn 4 · Dung lượng 5 · AI & Lập trình 6 · Dữ liệu ứng dụng 7 · Phần mềm 8 ·
  Lịch sử 9 · Cài đặt 10). Cam kết an toàn: mục 11.
