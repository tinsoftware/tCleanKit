# Cẩm nang tự dọn máy – tCleanKit

*English: [Manual cleanup handbook](reference.md)*

Sổ tay cho kỹ thuật viên & người dùng muốn **tự dọn bằng tay**, không cần tCleanKit. Mỗi mục: **ở đâu → xoá được gì → cách làm
đúng → không nên làm gì**. Lệnh dưới đây là lệnh chính thức của hệ điều hành / nhà phát triển.

> Thông tin chỉ tóm tắt tài liệu công khai của Microsoft, Apple, các dự án mã nguồn mở. Luôn **đóng ứng dụng** trước khi xoá
> bộ nhớ đệm của nó, và **sao lưu** trước khi dọn máy chủ.

## 1. Windows

### 1.1 Cách chính thức

- **Settings › System › Storage › Temporary files** (Windows 10/11) hoặc **Storage Sense** – dọn tệp tạm, Thùng rác, cache Windows
  Update, Delivery Optimization.
- **Disk Cleanup** (`cleanmgr`) – bấm *Clean up system files* để thấy thêm Windows Update, bản Windows cũ.
- Kho thành phần **WinSxS**: chỉ dọn bằng `Dism.exe /Online /Cleanup-Image /StartComponentCleanup` (quyền quản trị). Thêm
  `/ResetBase` thì không gỡ được bản cập nhật đã cài nữa. **Không bao giờ xoá tay** thư mục `C:\Windows\WinSxS`.
- Xem trước WinSxS dọn được bao nhiêu: `Dism.exe /Online /Cleanup-Image /AnalyzeComponentStore`.
- **Nén hệ điều hành**: `compact /CompactOS:query` (xem) · `compact /CompactOS:always` (bật, thường lấy lại ~2 GB) ·
  `compact /CompactOS:never` (tắt). **Nén thư mục** ít ghi (game, chương trình): `compact /c /s /a /i /exe:xpress8k "<thư mục>\*"`,
  giải nén: `compact /u /s /a /i /exe "<thư mục>\*"`. Explorer › Properties › *Size on disk* cho biết chỗ thật đang dùng.
- **Chuyển dữ liệu ứng dụng sang ổ khác**: ưu tiên cách của chính ứng dụng (VD biến môi trường `OLLAMA_MODELS`, `HF_HOME`,
  `GRADLE_USER_HOME`); không có thì thoát ứng dụng, chép thư mục sang ổ khác, đổi tên bản cũ, `mklink /J "<chỗ cũ>" "<chỗ mới>"`,
  kiểm tra ứng dụng chạy được rồi mới xoá bản cũ.

### 1.2 Thư mục hay phình to

| Thư mục | Là gì | Xoá được? |
|---|---|---|
| `%TEMP%` (`%LOCALAPPDATA%\Temp`) | tệp tạm của người dùng | Được – tệp đang mở sẽ báo lỗi, bỏ qua |
| `C:\Windows\Temp` | tệp tạm hệ thống | Được (quyền quản trị) |
| `C:\Windows\SoftwareDistribution\Download` | bản cập nhật đã tải | Được – dừng dịch vụ `wuauserv` trước |
| `C:\ProgramData\Microsoft\Windows\DeliveryOptimization\Cache` | chia sẻ bản cập nhật ngang hàng | Được – nên dùng Storage Sense |
| `%LOCALAPPDATA%\CrashDumps`, `C:\Windows\Minidump`, `MEMORY.DMP` | tệp kết xuất khi lỗi | Được – trừ khi đang gửi cho kỹ thuật phân tích |
| `C:\Windows.old` | bản Windows trước | Được qua Settings / Disk Cleanup – mất khả năng quay lại |
| `C:\Windows\Prefetch` | dữ liệu khởi động nhanh | Không nên – Windows tự quản, xoá chỉ làm chậm lần mở sau |
| `C:\Windows\Installer` | bộ cài MSI để gỡ / sửa | **Không** – mất khả năng gỡ, vá phần mềm |
| `hiberfil.sys` | ngủ đông | `powercfg /h off` nếu không dùng Hibernate / Fast Startup |
| `pagefile.sys` | bộ nhớ ảo | **Không** xoá; để Windows tự quản kích thước |

### 1.3 Không nên làm

- "Dọn registry", "tối ưu dịch vụ", tắt Windows Update – không làm máy nhanh hơn, dễ hỏng hệ thống.
- Xoá `C:\Windows\Installer`, `WinSxS`, thư mục trong `Program Files` của phần mềm đã gỡ mà không rõ.

## 2. Trình duyệt

- Chrome / Edge / Cốc Cốc / Brave: `chrome://settings/clearBrowserData` → chỉ tích **Cached images and files** để không mất đăng
  nhập. Thư mục cache: `…\User Data\<Profile>\Cache`, `Code Cache`, `GPUCache`.
- Firefox: `about:preferences#privacy` → *Cookies and Site Data › Clear Data* → chỉ tích *Cached Web Content*. Thư mục:
  `%LOCALAPPDATA%\Mozilla\Firefox\Profiles\<profile>\cache2`.
- **Không xoá** `Login Data`, `Cookies`, `History`, `Bookmarks`, `Local State` – mất mật khẩu, đăng nhập, lịch sử.

## 3. Zalo PC

- Dữ liệu: `%APPDATA%\ZaloPC` (tin nhắn, ảnh), bộ đệm `%LOCALAPPDATA%\ZaloPC`, tệp nhận: `Documents\Zalo Received Files`.
- Trong Zalo: **Cài đặt › Dữ liệu** có mục dọn bộ nhớ đệm và đổi thư mục lưu tệp nhận.
- Chuyển cả thư mục sang ổ khác: thoát hẳn Zalo → chép thư mục sang `D:\…` → đổi tên thư mục cũ → tạo liên kết
  `mklink /J "%APPDATA%\ZaloPC" "D:\ZaloData\ZaloPC"` → mở Zalo kiểm tra → xoá bản cũ.

## 4. AI & lập trình

| Công cụ | Dọn đúng cách |
|---|---|
| Ollama | `ollama list`, `ollama rm <model>` – không xoá tay trong `~/.ollama/models/blobs` |
| Hugging Face | `huggingface-cli scan-cache`, `huggingface-cli delete-cache` (hoặc `hf cache …`) |
| pip / uv | `pip cache purge` · `uv cache clean` |
| conda | `conda clean --all` |
| npm / Yarn / pnpm | `npm cache clean --force` · `yarn cache clean` · `pnpm store prune` |
| Gradle | xoá `~/.gradle/caches` khi không build |
| Go · Cargo | `go clean -cache` · `cargo cache --autoclean` (cargo-cache) hoặc xoá `~/.cargo/registry/cache` |
| NuGet | `dotnet nuget locals all --clear` |
| Docker | `docker system df` xem trước · `docker builder prune` · `docker image prune` (`-a` = mọi image không có container) |
| WSL | `wsl --shutdown` rồi thu gọn ổ ảo: `Optimize-VHD -Path …\ext4.vhdx -Mode Full` (Hyper-V) hoặc `diskpart` › `compact vdisk` |
| Xcode | xoá `~/Library/Developer/Xcode/DerivedData` |

## 5. Linux

- `sudo journalctl --vacuum-time=14d` (hoặc `--vacuum-size=200M`) – nhật ký systemd.
- `sudo apt-get clean` · `sudo apt-get autoremove --purge` – gói đã tải, gói không còn dùng.
- `~/.cache/thumbnails` – hình thu nhỏ. `~/.local/share/Trash` – Thùng rác.
- Snap giữ bản cũ: `sudo snap set system refresh.retain=2`.

## 6. macOS

- **Apple menu › System Settings › General › Storage** – gợi ý dọn chính thức.
- `~/Library/Caches/<app>` – xoá được khi ứng dụng đã đóng. `~/Library/Logs` – nhật ký ứng dụng.
- Không xoá `/System`, `/private/var/vm` (bộ nhớ ảo).

## 7. Windows Server / RDS

- Hồ sơ người dùng cũ: **System Properties › User Profiles** hoặc GPO *Delete user profiles older than N days* – không xoá tay
  thư mục `C:\Users\<tên>`.
- Nhật ký IIS: `C:\inetpub\logs\LogFiles` – giữ theo chính sách, xoá tệp cũ hơn N ngày (Task Scheduler + PowerShell
  `Get-ChildItem … | Where LastWriteTime -lt (Get-Date).AddDays(-30) | Remove-Item`).
- SQL Server: `EXEC sp_cycle_errorlog` để xoay ERRORLOG; số tệp giữ lại đặt trong SSMS.
- WSUS: `Invoke-WsusServerCleanup -CleanupObsoleteUpdates -CleanupUnneededContentFiles -DeclineSupersededUpdates`.
- Exchange: nhật ký giao dịch chỉ được cắt **sau sao lưu đầy đủ** bằng phần mềm sao lưu hỗ trợ Exchange – không xoá tay.

## 8. Liên quan trong tCleanKit

Mỗi quy tắc ở thẻ **Dọn tuỳ chọn** có khung **Cách tự dọn bằng tay** ứng với các mục trên. Lệnh `tCleanKit-cli --explain <mã>` in
cùng nội dung ở dòng lệnh.
