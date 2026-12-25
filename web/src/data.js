// TỰ SINH – node scripts/sync-data.mjs từ ../data/rules.json + ../data/sysapps.json (dùng chung với bản máy tính). Đừng sửa tay.
export const DATA = {
 "rulesVersion": 4,
 "rulesDate": "2026-12-26",
 "groups": [
  {
   "id": "system",
   "vi": "Hệ thống",
   "en": "System",
   "icon": "monitor"
  },
  {
   "id": "browser",
   "vi": "Trình duyệt",
   "en": "Browsers",
   "icon": "globe"
  },
  {
   "id": "chat",
   "vi": "Ứng dụng liên lạc",
   "en": "Communication apps",
   "icon": "message-circle"
  },
  {
   "id": "media",
   "vi": "Đa phương tiện",
   "en": "Media",
   "icon": "clapperboard"
  },
  {
   "id": "games",
   "vi": "Trò chơi",
   "en": "Games",
   "icon": "gamepad-2"
  },
  {
   "id": "apps",
   "vi": "Ứng dụng khác",
   "en": "Other apps",
   "icon": "app-window"
  },
  {
   "id": "ai",
   "vi": "Rác AI",
   "en": "AI junk",
   "icon": "bot"
  },
  {
   "id": "dev",
   "vi": "Lập trình",
   "en": "Developer",
   "icon": "terminal"
  },
  {
   "id": "server",
   "vi": "Máy chủ",
   "en": "Server",
   "icon": "server"
  }
 ],
 "rules": [
  {
   "slug": "win-temp",
   "id": "win.temp",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Tệp tạm của người dùng",
   "en": "User temporary files",
   "dvi": "Tệp tạm (%TEMP%) do ứng dụng và trình cài đặt để lại. Chỉ xoá tệp cũ hơn 1 ngày, bỏ qua tệp đang dùng.",
   "den": "Temporary files (%TEMP%) left by apps and installers. Only files older than 1 day; files in use are skipped.",
   "how_vi": "Windows + R → gõ %temp% → Enter → Ctrl + A → Delete. Tệp đang dùng: bấm Bỏ qua.",
   "how_en": "Windows + R → type %temp% → Enter → Ctrl + A → Delete. Files in use: click Skip.",
   "paths": [
    "%TEMP%"
   ],
   "minAge": 1,
   "risk": 0
  },
  {
   "slug": "win-wintemp",
   "id": "win.wintemp",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Tệp tạm của Windows",
   "en": "Windows temporary files",
   "dvi": "Thư mục C:\\Windows\\Temp – tệp tạm của dịch vụ hệ thống và trình cài đặt. Cần quyền quản trị.",
   "den": "C:\\Windows\\Temp – temporary files of system services and installers. Needs administrator rights.",
   "how_vi": "Mở C:\\Windows\\Temp (bấm Tiếp tục khi Windows hỏi quyền) → chọn các tệp cũ → Delete.",
   "how_en": "Open C:\\Windows\\Temp (click Continue when asked for permission) → select old files → Delete.",
   "paths": [
    "%WINDIR%\\Temp"
   ],
   "minAge": 2,
   "risk": 0,
   "admin": true
  },
  {
   "slug": "win-dumps",
   "id": "win.dumps",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Tệp kết xuất khi ứng dụng lỗi",
   "en": "Crash dumps",
   "dvi": "Bản ghi bộ nhớ khi ứng dụng / Windows bị lỗi (crash dump, minidump). Chỉ cần khi gửi cho nhà phát triển phân tích lỗi.",
   "den": "Memory dumps written when an app or Windows crashes. Only needed when sending them to a developer.",
   "how_vi": "Cài đặt › Hệ thống › Lưu trữ › Tệp tạm thời › tích \"Tệp kết xuất lỗi hệ thống\" → Xoá tệp.",
   "how_en": "Settings › System › Storage › Temporary files › tick \"System error memory dump files\" → Remove files.",
   "paths": [
    "%LOCALAPPDATA%\\CrashDumps",
    "%WINDIR%\\Minidump",
    "%WINDIR%\\MEMORY.DMP",
    "%WINDIR%\\LiveKernelReports"
   ],
   "mask": "*.dmp",
   "risk": 0,
   "admin": true
  },
  {
   "slug": "win-wer",
   "id": "win.wer",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Báo cáo lỗi Windows (WER)",
   "en": "Windows Error Reporting",
   "dvi": "Báo cáo lỗi đã gửi / đang chờ gửi cho Microsoft. Xoá không ảnh hưởng hệ thống.",
   "den": "Error reports sent to or queued for Microsoft. Safe to remove.",
   "how_vi": "Cài đặt › Hệ thống › Lưu trữ › Tệp tạm thời › tích \"Tệp báo cáo lỗi Windows\" → Xoá tệp.",
   "how_en": "Settings › System › Storage › Temporary files › tick \"Windows error reporting files\" → Remove files.",
   "paths": [
    "%PROGRAMDATA%\\Microsoft\\Windows\\WER\\ReportArchive",
    "%PROGRAMDATA%\\Microsoft\\Windows\\WER\\ReportQueue",
    "%LOCALAPPDATA%\\Microsoft\\Windows\\WER",
    "%PROGRAMDATA%\\Microsoft\\Windows\\WER\\Temp"
   ],
   "risk": 0
  },
  {
   "slug": "win-update",
   "id": "win.update",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm Windows Update",
   "en": "Windows Update cache",
   "dvi": "Gói cập nhật đã tải về và đã cài xong (SoftwareDistribution\\Download). Windows tự tải lại nếu cần. Cần quyền quản trị.",
   "den": "Downloaded update packages that are already installed (SoftwareDistribution\\Download). Windows re-downloads if needed. Needs administrator rights.",
   "how_vi": "Cài đặt › Hệ thống › Lưu trữ › Tệp tạm thời › tích \"Dọn dẹp Windows Update\" → Xoá tệp (hoặc chạy Disk Cleanup › Clean up system files).",
   "how_en": "Settings › System › Storage › Temporary files › tick \"Windows Update Cleanup\" → Remove files (or Disk Cleanup › Clean up system files).",
   "paths": [
    "%WINDIR%\\SoftwareDistribution\\Download"
   ],
   "minAge": 3,
   "risk": 1,
   "admin": true
  },
  {
   "slug": "win-do",
   "id": "win.do",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm Tối ưu hoá phân phối",
   "en": "Delivery Optimization cache",
   "dvi": "Bản cập nhật Windows / Store chia sẻ cho máy khác trong mạng (Delivery Optimization). Cần quyền quản trị.",
   "den": "Windows / Store updates shared with other PCs (Delivery Optimization). Needs administrator rights.",
   "how_vi": "Cài đặt › Hệ thống › Lưu trữ › Tệp tạm thời › tích \"Tệp Tối ưu hoá phân phối\" → Xoá tệp.",
   "how_en": "Settings › System › Storage › Temporary files › tick \"Delivery Optimization Files\" → Remove files.",
   "paths": [
    "%WINDIR%\\ServiceProfiles\\NetworkService\\AppData\\Local\\Microsoft\\Windows\\DeliveryOptimization\\Cache"
   ],
   "risk": 0,
   "admin": true
  },
  {
   "slug": "win-thumbs",
   "id": "win.thumbs",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm hình thu nhỏ",
   "en": "Thumbnail cache",
   "dvi": "Hình thu nhỏ của ảnh / video trong File Explorer. Explorer tự tạo lại (lần đầu mở thư mục ảnh hơi chậm). Tệp đang khoá sẽ được bỏ qua.",
   "den": "Explorer thumbnails of photos / videos. Rebuilt automatically (first opening of photo folders is a bit slower). Locked files are skipped.",
   "how_vi": "Disk Cleanup (cleanmgr) → tích \"Thumbnails\" → OK.",
   "how_en": "Disk Cleanup (cleanmgr) → tick \"Thumbnails\" → OK.",
   "paths": [
    "%LOCALAPPDATA%\\Microsoft\\Windows\\Explorer"
   ],
   "mask": "thumbcache_*.db;iconcache_*.db",
   "risk": 1
  },
  {
   "slug": "win-shader",
   "id": "win.shader",
   "group": "games",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm đồ hoạ (shader)",
   "en": "Graphics shader cache",
   "dvi": "Shader DirectX / NVIDIA / AMD đã biên dịch. Game và ứng dụng tự tạo lại (lần chạy đầu có thể giật nhẹ).",
   "den": "Compiled DirectX / NVIDIA / AMD shaders. Games and apps rebuild them (first run may stutter a little).",
   "how_vi": "Cài đặt › Hệ thống › Lưu trữ › Tệp tạm thời › tích \"Bộ nhớ đệm DirectX Shader\" → Xoá tệp.",
   "how_en": "Settings › System › Storage › Temporary files › tick \"DirectX Shader Cache\" → Remove files.",
   "paths": [
    "%LOCALAPPDATA%\\D3DSCache",
    "%LOCALAPPDATA%\\NVIDIA\\DXCache",
    "%LOCALAPPDATA%\\NVIDIA\\GLCache",
    "%LOCALAPPDATA%\\AMD\\DxCache",
    "%LOCALAPPDATA%\\AMD\\DxcCache"
   ],
   "risk": 1
  },
  {
   "slug": "win-logs",
   "id": "win.logs",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Nhật ký cài đặt Windows (CBS, DISM)",
   "en": "Windows setup logs (CBS, DISM)",
   "dvi": "Nhật ký cũ hơn 30 ngày của bộ cài thành phần Windows. Cần quyền quản trị.",
   "den": "Windows component servicing logs older than 30 days. Needs administrator rights.",
   "how_vi": "Mở C:\\Windows\\Logs\\CBS → xoá các tệp .log / .cab cũ (không xoá tệp đang ghi CBS.log).",
   "how_en": "Open C:\\Windows\\Logs\\CBS → delete old .log / .cab files (not the CBS.log being written).",
   "paths": [
    "%WINDIR%\\Logs\\CBS",
    "%WINDIR%\\Logs\\DISM",
    "%WINDIR%\\Logs\\WindowsUpdate"
   ],
   "mask": "*.log;*.cab;*.etl",
   "minAge": 30,
   "risk": 0,
   "admin": true
  },
  {
   "slug": "win-prefetch",
   "id": "win.prefetch",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Prefetch",
   "en": "Prefetch",
   "dvi": "Dữ liệu Windows dùng để mở ứng dụng nhanh hơn. Xoá KHÔNG làm máy nhanh hơn – ngược lại, lần mở sau chậm hơn. Chỉ dọn khi sửa lỗi.",
   "den": "Data Windows uses to start apps faster. Removing it does NOT speed up the PC – the next launches are slower. Only clean when troubleshooting.",
   "how_vi": "Không nên tự dọn. Nếu cần: mở C:\\Windows\\Prefetch → xoá tệp .pf.",
   "how_en": "Not recommended. If needed: open C:\\Windows\\Prefetch → delete .pf files.",
   "paths": [
    "%WINDIR%\\Prefetch"
   ],
   "mask": "*.pf",
   "risk": 2,
   "admin": true
  },
  {
   "slug": "win-recycle",
   "id": "win.recycle",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Thùng rác",
   "en": "Recycle Bin",
   "dvi": "Tệp bạn đã xoá vào Thùng rác trên mọi ổ đĩa. Dọn = xoá hẳn, không khôi phục được.",
   "den": "Files you deleted to the Recycle Bin on all drives. Emptying is permanent.",
   "how_vi": "Chuột phải biểu tượng Thùng rác trên màn hình › Empty Recycle Bin.",
   "how_en": "Right-click the Recycle Bin icon on the desktop › Empty Recycle Bin.",
   "paths": [],
   "risk": 1,
   "kind": "recyclebin"
  },
  {
   "slug": "win-component",
   "id": "win.component",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Kho thành phần Windows (WinSxS)",
   "en": "Windows component store (WinSxS)",
   "dvi": "Gỡ bản cũ của thành phần Windows đã được thay thế – cách chính thức của Microsoft (DISM /StartComponentCleanup). Chạy vài phút, cần quyền quản trị.",
   "den": "Removes superseded versions of Windows components – Microsoft's official method (DISM /StartComponentCleanup). Takes a few minutes, needs administrator rights.",
   "how_vi": "Mở Command Prompt (Run as administrator) → gõ: DISM /Online /Cleanup-Image /StartComponentCleanup",
   "how_en": "Open Command Prompt (Run as administrator) → run: DISM /Online /Cleanup-Image /StartComponentCleanup",
   "paths": [],
   "risk": 1,
   "kind": "command",
   "cmd": "DISM.exe|/Online|/Cleanup-Image|/StartComponentCleanup",
   "admin": true
  },
  {
   "slug": "win-old",
   "id": "win.old",
   "group": "system",
   "os": [
    "win"
   ],
   "vi": "Bản Windows cũ (Windows.old)",
   "en": "Previous Windows installation (Windows.old)",
   "dvi": "Bản Windows trước khi nâng cấp – cần để quay lại bản cũ trong 10 ngày. tCleanKit chỉ báo dung lượng; xoá bằng công cụ của Windows.",
   "den": "The previous Windows after an upgrade – needed to roll back within 10 days. tCleanKit only reports its size; remove it with Windows' own tool.",
   "how_vi": "Cài đặt › Hệ thống › Lưu trữ › Tệp tạm thời › tích \"Bản cài đặt Windows trước\" → Xoá tệp.",
   "how_en": "Settings › System › Storage › Temporary files › tick \"Previous Windows installation(s)\" → Remove files.",
   "paths": [
    "%SYSTEMDRIVE%\\Windows.old"
   ],
   "risk": 2,
   "kind": "report"
  },
  {
   "slug": "lin-thumbs",
   "id": "lin.thumbs",
   "group": "system",
   "os": [
    "linux"
   ],
   "vi": "Bộ nhớ đệm hình thu nhỏ",
   "en": "Thumbnail cache",
   "dvi": "Hình thu nhỏ do trình quản lý tệp tạo. Tự tạo lại khi cần.",
   "den": "Thumbnails created by the file manager. Rebuilt when needed.",
   "how_vi": "rm -rf ~/.cache/thumbnails/*",
   "how_en": "rm -rf ~/.cache/thumbnails/*",
   "paths": [
    "~/.cache/thumbnails"
   ],
   "risk": 0
  },
  {
   "slug": "lin-shader",
   "id": "lin.shader",
   "group": "system",
   "os": [
    "linux"
   ],
   "vi": "Bộ nhớ đệm shader đồ hoạ (Mesa, NVIDIA)",
   "en": "Graphics shader cache (Mesa, NVIDIA)",
   "dvi": "Shader do driver Mesa / NVIDIA biên dịch cho game, trình duyệt. Tự tạo lại; lần mở đầu có thể giật nhẹ.",
   "den": "Shaders compiled by Mesa / NVIDIA drivers for games and browsers. Rebuilt automatically; first launch may stutter.",
   "how_vi": "rm -rf ~/.cache/mesa_shader_cache ~/.cache/nvidia/GLCache",
   "how_en": "rm -rf ~/.cache/mesa_shader_cache ~/.cache/nvidia/GLCache",
   "paths": [
    "~/.cache/mesa_shader_cache",
    "~/.cache/mesa_shader_cache_db",
    "~/.cache/nvidia/GLCache"
   ],
   "risk": 0
  },
  {
   "slug": "lin-flatpak",
   "id": "lin.flatpak",
   "group": "system",
   "os": [
    "linux"
   ],
   "vi": "Bộ nhớ đệm ứng dụng Flatpak",
   "en": "Flatpak app caches",
   "dvi": "Thư mục cache riêng của từng ứng dụng Flatpak (~/.var/app/*/cache). Ứng dụng tự tạo lại; nên đóng ứng dụng trước.",
   "den": "Each Flatpak app's own cache folder (~/.var/app/*/cache). Apps rebuild it; close apps first.",
   "how_vi": "Đóng ứng dụng → xoá ~/.var/app/<ứng dụng>/cache. Gỡ runtime không dùng: flatpak uninstall --unused.",
   "how_en": "Close the app → delete ~/.var/app/<app>/cache. Remove unused runtimes: flatpak uninstall --unused.",
   "paths": [
    "~/.var/app/*/cache"
   ],
   "minAge": 2,
   "risk": 1
  },
  {
   "slug": "lin-trash",
   "id": "lin.trash",
   "group": "system",
   "os": [
    "linux",
    "mac"
   ],
   "vi": "Thùng rác",
   "en": "Trash",
   "dvi": "Tệp đã chuyển vào Thùng rác. Dọn = xoá hẳn.",
   "den": "Files moved to the Trash. Emptying is permanent.",
   "how_vi": "Trình quản lý tệp › Thùng rác › Làm trống.",
   "how_en": "File manager › Trash › Empty.",
   "paths": [],
   "risk": 1,
   "kind": "recyclebin"
  },
  {
   "slug": "lin-journal",
   "id": "lin.journal",
   "group": "system",
   "os": [
    "linux"
   ],
   "vi": "Nhật ký systemd (journal) cũ",
   "en": "Old systemd journal",
   "dvi": "Giữ nhật ký 14 ngày gần nhất (journalctl --vacuum-time=14d). Cần quyền root.",
   "den": "Keeps the last 14 days of logs (journalctl --vacuum-time=14d). Needs root.",
   "how_vi": "sudo journalctl --vacuum-time=14d",
   "how_en": "sudo journalctl --vacuum-time=14d",
   "paths": [],
   "risk": 0,
   "kind": "command",
   "cmd": "journalctl|--vacuum-time=14d",
   "admin": true
  },
  {
   "slug": "lin-apt",
   "id": "lin.apt",
   "group": "system",
   "os": [
    "linux"
   ],
   "vi": "Gói .deb đã tải (apt)",
   "en": "Downloaded .deb packages (apt)",
   "dvi": "Gói cài đặt apt đã tải về và đã cài xong.",
   "den": "apt packages already downloaded and installed.",
   "how_vi": "sudo apt-get clean",
   "how_en": "sudo apt-get clean",
   "paths": [
    "/var/cache/apt/archives"
   ],
   "mask": "*.deb",
   "risk": 0,
   "admin": true
  },
  {
   "slug": "lin-oldlogs",
   "id": "lin.oldlogs",
   "group": "system",
   "os": [
    "linux"
   ],
   "vi": "Nhật ký hệ thống đã nén",
   "en": "Rotated system logs",
   "dvi": "Nhật ký cũ đã xoay vòng (*.gz, *.1) trong /var/log.",
   "den": "Rotated old logs (*.gz, *.1) in /var/log.",
   "how_vi": "sudo find /var/log -name '*.gz' -delete",
   "how_en": "sudo find /var/log -name '*.gz' -delete",
   "paths": [
    "/var/log"
   ],
   "mask": "*.gz;*.1;*.old",
   "risk": 0,
   "admin": true
  },
  {
   "slug": "mac-logs",
   "id": "mac.logs",
   "group": "system",
   "os": [
    "mac"
   ],
   "vi": "Nhật ký ứng dụng",
   "en": "App logs",
   "dvi": "Nhật ký của ứng dụng trong ~/Library/Logs.",
   "den": "App logs in ~/Library/Logs.",
   "how_vi": "Finder › Đi › Đi tới thư mục › ~/Library/Logs → xoá tệp cũ.",
   "how_en": "Finder › Go › Go to Folder › ~/Library/Logs → delete old files.",
   "paths": [
    "~/Library/Logs"
   ],
   "minAge": 7,
   "risk": 0
  },
  {
   "slug": "mac-caches",
   "id": "mac.caches",
   "group": "system",
   "os": [
    "mac"
   ],
   "vi": "Bộ nhớ đệm ứng dụng (macOS)",
   "en": "App caches (macOS)",
   "dvi": "Bộ nhớ đệm trong ~/Library/Caches. Ứng dụng tự tạo lại; nên đóng ứng dụng trước.",
   "den": "Caches in ~/Library/Caches. Apps rebuild them; close apps first.",
   "how_vi": "Finder › Đi tới thư mục › ~/Library/Caches → xoá nội dung các thư mục con.",
   "how_en": "Finder › Go to Folder › ~/Library/Caches → delete the contents of subfolders.",
   "paths": [
    "~/Library/Caches"
   ],
   "minAge": 2,
   "risk": 1
  },
  {
   "slug": "dl-partial",
   "id": "dl.partial",
   "group": "system",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Tải về dở dang (thư mục Tải về)",
   "en": "Unfinished downloads (Downloads folder)",
   "dvi": "Tệp trình duyệt / trình tải về chưa tải xong (.crdownload, .part, .partial…) trong thư mục Tải về, cũ hơn 2 ngày – không còn tải tiếp được.",
   "den": "Files a browser / download manager never finished (.crdownload, .part, .partial…) in the Downloads folder, older than 2 days – they can no longer resume.",
   "how_vi": "Mở thư mục Tải về, sắp xếp theo Loại, xoá các tệp .crdownload / .part (đóng trình duyệt trước, hoặc kiểm tra không còn tải).",
   "how_en": "Open Downloads, sort by Type, delete the .crdownload / .part files (close the browser first, or check nothing is still downloading).",
   "paths": [
    "%USERPROFILE%\\Downloads",
    "~/Downloads"
   ],
   "mask": "*.crdownload;*.part;*.partial;*.download;*.opdownload;*.!ut;*.!qb;*.aria2",
   "minAge": 2,
   "risk": 0
  },
  {
   "slug": "dl-installers",
   "id": "dl.installers",
   "group": "system",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Bộ cài cũ trong thư mục Tải về",
   "en": "Old installers in Downloads",
   "dvi": "Bộ cài & ảnh đĩa (.msi, .msix, setup*.exe, .dmg, .pkg, .deb, .rpm, .apk, .AppImage, .iso…) trong thư mục Tải về, cũ hơn 30 ngày. Phần mềm đã cài xong thì bộ cài thường không cần nữa – vào cách ly, hoàn tác được. Không chọn sẵn: giữ lại bộ cài khó tìm, bản cũ cần dùng.",
   "den": "Installers & disk images (.msi, .msix, setup*.exe, .dmg, .pkg, .deb, .rpm, .apk, .AppImage, .iso…) in the Downloads folder, older than 30 days. Once installed, the installer is rarely needed – goes to quarantine, can be undone. Not selected by default: keep hard-to-find or old versions you rely on.",
   "how_vi": "Mở thư mục Tải về, sắp xếp theo Loại / Ngày sửa, xoá bộ cài đã dùng xong – cần lại thì tải bản mới từ trang chính thức.",
   "how_en": "Open Downloads, sort by Type / Date modified and delete installers you no longer need – download the latest from the official site when you need it again.",
   "paths": [
    "%USERPROFILE%\\Downloads",
    "~/Downloads"
   ],
   "mask": "*.msi;*.msix;*.msixbundle;*.appx;*.appxbundle;*.dmg;*.pkg;*.deb;*.rpm;*.apk;*.xapk;*.appimage;*.AppImage;*.iso;*setup*.exe;*Setup*.exe;*install*.exe;*Install*.exe;*redist*.exe;*_x64*.exe;*-x64*.exe;*win64*.exe;*amd64*.exe",
   "minAge": 30,
   "risk": 1
  },
  {
   "slug": "br-chrome",
   "id": "br.chrome",
   "group": "browser",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm Google Chrome",
   "en": "Google Chrome cache",
   "dvi": "Ảnh, mã trang web đã lưu tạm của Google Chrome (mọi hồ sơ). Không xoá mật khẩu, lịch sử, cookie đăng nhập.",
   "den": "Google Chrome cached images and page code (all profiles). Passwords, history and login cookies are kept.",
   "how_vi": "Trong Google Chrome: Ctrl + Shift + Delete → chỉ tích \"Hình ảnh và tệp được lưu trong bộ nhớ đệm\" → Xoá dữ liệu.",
   "how_en": "In Google Chrome: Ctrl + Shift + Delete → tick only \"Cached images and files\" → Clear data.",
   "paths": [
    "%LOCALAPPDATA%\\Google\\Chrome\\User Data\\*\\Cache\\Cache_Data",
    "%LOCALAPPDATA%\\Google\\Chrome\\User Data\\*\\Code Cache",
    "%LOCALAPPDATA%\\Google\\Chrome\\User Data\\*\\GPUCache"
   ],
   "risk": 0,
   "close": [
    "chrome.exe"
   ]
  },
  {
   "slug": "br-shader",
   "id": "br.shader",
   "group": "browser",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm đồ hoạ của trình duyệt (shader)",
   "en": "Browser graphics (shader) cache",
   "dvi": "Shader GPU do Chrome, Edge, Brave, Cốc Cốc biên dịch sẵn (GrShaderCache, ShaderCache, GraphiteDawnCache). Tự tạo lại; không đụng dữ liệu duyệt web.",
   "den": "GPU shaders precompiled by Chrome, Edge, Brave, Cốc Cốc (GrShaderCache, ShaderCache, GraphiteDawnCache). Rebuilt automatically; browsing data untouched.",
   "how_vi": "Đóng trình duyệt → xoá nội dung các thư mục GrShaderCache, ShaderCache trong User Data.",
   "how_en": "Close the browser → delete the contents of GrShaderCache, ShaderCache in User Data.",
   "paths": [
    "%LOCALAPPDATA%\\Google\\Chrome\\User Data\\GrShaderCache",
    "%LOCALAPPDATA%\\Google\\Chrome\\User Data\\ShaderCache",
    "%LOCALAPPDATA%\\Google\\Chrome\\User Data\\GraphiteDawnCache",
    "%LOCALAPPDATA%\\Microsoft\\Edge\\User Data\\GrShaderCache",
    "%LOCALAPPDATA%\\Microsoft\\Edge\\User Data\\ShaderCache",
    "%LOCALAPPDATA%\\Microsoft\\Edge\\User Data\\GraphiteDawnCache",
    "%LOCALAPPDATA%\\BraveSoftware\\Brave-Browser\\User Data\\GrShaderCache",
    "%LOCALAPPDATA%\\BraveSoftware\\Brave-Browser\\User Data\\ShaderCache",
    "%LOCALAPPDATA%\\CocCoc\\Browser\\User Data\\GrShaderCache",
    "%LOCALAPPDATA%\\CocCoc\\Browser\\User Data\\ShaderCache"
   ],
   "risk": 0,
   "close": [
    "chrome.exe",
    "msedge.exe",
    "brave.exe",
    "browser.exe"
   ]
  },
  {
   "slug": "br-chrome-unix",
   "id": "br.chrome.unix",
   "group": "browser",
   "os": [
    "linux",
    "mac"
   ],
   "vi": "Bộ nhớ đệm Google Chrome",
   "en": "Google Chrome cache",
   "dvi": "Ảnh, mã trang web đã lưu tạm của Google Chrome. Không xoá mật khẩu, lịch sử, cookie.",
   "den": "Google Chrome cached images and page code. Passwords, history and cookies are kept.",
   "how_vi": "Ctrl + Shift + Delete → chỉ tích \"Hình ảnh và tệp được lưu trong bộ nhớ đệm\" → Xoá dữ liệu.",
   "how_en": "Ctrl + Shift + Delete → tick only \"Cached images and files\" → Clear data.",
   "paths": [
    "~/.cache/google-chrome/*/Cache",
    "~/.cache/google-chrome/*/Code Cache",
    "~/Library/Caches/Google/Chrome/*/Cache",
    "~/Library/Caches/Google/Chrome/*/Code Cache"
   ],
   "risk": 0,
   "close": [
    "chrome"
   ]
  },
  {
   "slug": "br-edge",
   "id": "br.edge",
   "group": "browser",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm Microsoft Edge",
   "en": "Microsoft Edge cache",
   "dvi": "Ảnh, mã trang web đã lưu tạm của Microsoft Edge (mọi hồ sơ). Không xoá mật khẩu, lịch sử, cookie đăng nhập.",
   "den": "Microsoft Edge cached images and page code (all profiles). Passwords, history and login cookies are kept.",
   "how_vi": "Trong Microsoft Edge: Ctrl + Shift + Delete → chỉ tích \"Hình ảnh và tệp được lưu trong bộ nhớ đệm\" → Xoá dữ liệu.",
   "how_en": "In Microsoft Edge: Ctrl + Shift + Delete → tick only \"Cached images and files\" → Clear data.",
   "paths": [
    "%LOCALAPPDATA%\\Microsoft\\Edge\\User Data\\*\\Cache\\Cache_Data",
    "%LOCALAPPDATA%\\Microsoft\\Edge\\User Data\\*\\Code Cache",
    "%LOCALAPPDATA%\\Microsoft\\Edge\\User Data\\*\\GPUCache"
   ],
   "risk": 0,
   "close": [
    "msedge.exe"
   ]
  },
  {
   "slug": "br-edge-extra",
   "id": "br.edge.extra",
   "group": "browser",
   "os": [
    "win"
   ],
   "vi": "Microsoft Edge – báo cáo lỗi & bộ nhớ đệm Service Worker",
   "en": "Microsoft Edge – crash reports & Service Worker cache",
   "dvi": "Báo cáo lỗi (Crashpad) và bộ nhớ đệm Service Worker của trang web (mọi hồ sơ). Trang web tự tải lại, Edge dựng lại bộ nhớ đệm; trang dùng ngoại tuyến (VD Outlook web) phải có mạng lần mở sau. Không đụng mật khẩu, cookie, lịch sử.",
   "den": "Crash reports (Crashpad) and websites' Service Worker cache (all profiles). Sites reload it and Edge rebuilds the cache; offline web apps (e.g. Outlook web) need a connection next time. Passwords, cookies and history are untouched.",
   "how_vi": "edge://settings/clearBrowserData → chỉ tích \"Hình ảnh và tệp được lưu trong bộ nhớ đệm\"; dữ liệu trang riêng: edge://settings/content/all.",
   "how_en": "edge://settings/clearBrowserData → tick only \"Cached images and files\"; per-site data: edge://settings/content/all.",
   "paths": [
    "%LOCALAPPDATA%\\Microsoft\\Edge\\User Data\\Crashpad\\reports",
    "%LOCALAPPDATA%\\Microsoft\\Edge\\User Data\\*\\Service Worker\\CacheStorage",
    "%LOCALAPPDATA%\\Microsoft\\Edge\\User Data\\*\\Service Worker\\ScriptCache"
   ],
   "minAge": 1,
   "risk": 1,
   "close": [
    "msedge.exe"
   ]
  },
  {
   "slug": "br-edge-update",
   "id": "br.edge.update",
   "group": "browser",
   "os": [
    "win"
   ],
   "vi": "Microsoft Edge – bộ cài cập nhật đã tải",
   "en": "Microsoft Edge – downloaded update installers",
   "dvi": "Gói cài đặt Edge / WebView2 do Edge Update tải về và đã cài xong. Cần quyền quản trị.",
   "den": "Edge / WebView2 installer packages downloaded by Edge Update and already installed. Needs administrator rights.",
   "how_vi": "Mở edge://settings/help để Edge cập nhật xong, rồi xoá nội dung thư mục Download của EdgeUpdate (quyền quản trị).",
   "how_en": "Open edge://settings/help so Edge finishes updating, then delete the contents of EdgeUpdate's Download folder (as administrator).",
   "paths": [
    "%PROGRAMFILES(X86)%\\Microsoft\\EdgeUpdate\\Download"
   ],
   "minAge": 7,
   "risk": 1,
   "admin": true
  },
  {
   "slug": "br-edge-unix",
   "id": "br.edge.unix",
   "group": "browser",
   "os": [
    "linux",
    "mac"
   ],
   "vi": "Bộ nhớ đệm Microsoft Edge",
   "en": "Microsoft Edge cache",
   "dvi": "Ảnh, mã trang web đã lưu tạm của Microsoft Edge. Không xoá mật khẩu, lịch sử, cookie.",
   "den": "Microsoft Edge cached images and page code. Passwords, history and cookies are kept.",
   "how_vi": "Ctrl + Shift + Delete → chỉ tích \"Hình ảnh và tệp được lưu trong bộ nhớ đệm\" → Xoá dữ liệu.",
   "how_en": "Ctrl + Shift + Delete → tick only \"Cached images and files\" → Clear data.",
   "paths": [
    "~/.cache/microsoft-edge/*/Cache",
    "~/.cache/microsoft-edge/*/Code Cache",
    "~/Library/Caches/Microsoft Edge/*/Cache",
    "~/Library/Caches/Microsoft Edge/*/Code Cache"
   ],
   "risk": 0,
   "close": [
    "msedge"
   ]
  },
  {
   "slug": "br-coccoc",
   "id": "br.coccoc",
   "group": "browser",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm Cốc Cốc",
   "en": "Cốc Cốc cache",
   "dvi": "Ảnh, mã trang web đã lưu tạm của Cốc Cốc (mọi hồ sơ). Không xoá mật khẩu, lịch sử, cookie đăng nhập.",
   "den": "Cốc Cốc cached images and page code (all profiles). Passwords, history and login cookies are kept.",
   "how_vi": "Trong Cốc Cốc: Ctrl + Shift + Delete → chỉ tích \"Hình ảnh và tệp được lưu trong bộ nhớ đệm\" → Xoá dữ liệu.",
   "how_en": "In Cốc Cốc: Ctrl + Shift + Delete → tick only \"Cached images and files\" → Clear data.",
   "paths": [
    "%LOCALAPPDATA%\\CocCoc\\Browser\\User Data\\*\\Cache\\Cache_Data",
    "%LOCALAPPDATA%\\CocCoc\\Browser\\User Data\\*\\Code Cache",
    "%LOCALAPPDATA%\\CocCoc\\Browser\\User Data\\*\\GPUCache"
   ],
   "risk": 0,
   "close": [
    "browser.exe"
   ]
  },
  {
   "slug": "br-brave",
   "id": "br.brave",
   "group": "browser",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm Brave",
   "en": "Brave cache",
   "dvi": "Ảnh, mã trang web đã lưu tạm của Brave (mọi hồ sơ). Không xoá mật khẩu, lịch sử, cookie đăng nhập.",
   "den": "Brave cached images and page code (all profiles). Passwords, history and login cookies are kept.",
   "how_vi": "Trong Brave: Ctrl + Shift + Delete → chỉ tích \"Hình ảnh và tệp được lưu trong bộ nhớ đệm\" → Xoá dữ liệu.",
   "how_en": "In Brave: Ctrl + Shift + Delete → tick only \"Cached images and files\" → Clear data.",
   "paths": [
    "%LOCALAPPDATA%\\BraveSoftware\\Brave-Browser\\User Data\\*\\Cache\\Cache_Data",
    "%LOCALAPPDATA%\\BraveSoftware\\Brave-Browser\\User Data\\*\\Code Cache",
    "%LOCALAPPDATA%\\BraveSoftware\\Brave-Browser\\User Data\\*\\GPUCache"
   ],
   "risk": 0,
   "close": [
    "brave.exe"
   ]
  },
  {
   "slug": "br-brave-unix",
   "id": "br.brave.unix",
   "group": "browser",
   "os": [
    "linux",
    "mac"
   ],
   "vi": "Bộ nhớ đệm Brave",
   "en": "Brave cache",
   "dvi": "Ảnh, mã trang web đã lưu tạm của Brave. Không xoá mật khẩu, lịch sử, cookie.",
   "den": "Brave cached images and page code. Passwords, history and cookies are kept.",
   "how_vi": "Ctrl + Shift + Delete → chỉ tích \"Hình ảnh và tệp được lưu trong bộ nhớ đệm\" → Xoá dữ liệu.",
   "how_en": "Ctrl + Shift + Delete → tick only \"Cached images and files\" → Clear data.",
   "paths": [
    "~/.cache/BraveSoftware/Brave-Browser/*/Cache",
    "~/.cache/BraveSoftware/Brave-Browser/*/Code Cache",
    "~/Library/Caches/BraveSoftware/Brave-Browser/*/Cache",
    "~/Library/Caches/BraveSoftware/Brave-Browser/*/Code Cache"
   ],
   "risk": 0,
   "close": [
    "brave"
   ]
  },
  {
   "slug": "br-chromium",
   "id": "br.chromium",
   "group": "browser",
   "os": [
    "linux"
   ],
   "vi": "Bộ nhớ đệm Chromium",
   "en": "Chromium cache",
   "dvi": "Ảnh, mã trang web đã lưu tạm của Chromium. Không xoá mật khẩu, lịch sử, cookie.",
   "den": "Chromium cached images and page code. Passwords, history and cookies are kept.",
   "how_vi": "Ctrl + Shift + Delete → chỉ tích \"Hình ảnh và tệp được lưu trong bộ nhớ đệm\" → Xoá dữ liệu.",
   "how_en": "Ctrl + Shift + Delete → tick only \"Cached images and files\" → Clear data.",
   "paths": [
    "~/.cache/chromium/*/Cache",
    "~/.cache/chromium/*/Code Cache"
   ],
   "risk": 0,
   "close": [
    "chromium"
   ]
  },
  {
   "slug": "br-opera",
   "id": "br.opera",
   "group": "browser",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm Opera",
   "en": "Opera cache",
   "dvi": "Ảnh, mã trang web đã lưu tạm của Opera.",
   "den": "Opera cached images and page code.",
   "how_vi": "Trong Opera: Ctrl + Shift + Delete → chỉ tích \"Ảnh và tệp được lưu trong bộ nhớ đệm\".",
   "how_en": "In Opera: Ctrl + Shift + Delete → tick only \"Cached images and files\".",
   "paths": [
    "%LOCALAPPDATA%\\Opera Software\\Opera Stable\\Cache",
    "%LOCALAPPDATA%\\Opera Software\\Opera Stable\\Default\\Cache",
    "%LOCALAPPDATA%\\Opera Software\\Opera GX Stable\\Cache"
   ],
   "risk": 0,
   "close": [
    "opera.exe"
   ]
  },
  {
   "slug": "br-firefox",
   "id": "br.firefox",
   "group": "browser",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm Firefox",
   "en": "Firefox cache",
   "dvi": "Bộ nhớ đệm cache2 của mọi hồ sơ Firefox. Không xoá mật khẩu, lịch sử.",
   "den": "cache2 of all Firefox profiles. Passwords and history are kept.",
   "how_vi": "Firefox: Ctrl + Shift + Delete → chỉ tích \"Bộ nhớ đệm\" → OK.",
   "how_en": "Firefox: Ctrl + Shift + Delete → tick only \"Cache\" → OK.",
   "paths": [
    "%LOCALAPPDATA%\\Mozilla\\Firefox\\Profiles\\*\\cache2"
   ],
   "risk": 0,
   "close": [
    "firefox.exe"
   ]
  },
  {
   "slug": "br-firefox-unix",
   "id": "br.firefox.unix",
   "group": "browser",
   "os": [
    "linux",
    "mac"
   ],
   "vi": "Bộ nhớ đệm Firefox",
   "en": "Firefox cache",
   "dvi": "Bộ nhớ đệm cache2 của mọi hồ sơ Firefox.",
   "den": "cache2 of all Firefox profiles.",
   "how_vi": "Firefox: Ctrl + Shift + Delete → chỉ tích \"Bộ nhớ đệm\".",
   "how_en": "Firefox: Ctrl + Shift + Delete → tick only \"Cache\".",
   "paths": [
    "~/.cache/mozilla/firefox/*/cache2",
    "~/Library/Caches/Firefox/Profiles/*/cache2"
   ],
   "risk": 0,
   "close": [
    "firefox"
   ]
  },
  {
   "slug": "br-safari",
   "id": "br.safari",
   "group": "browser",
   "os": [
    "mac"
   ],
   "vi": "Bộ nhớ đệm Safari",
   "en": "Safari cache",
   "dvi": "Bộ nhớ đệm của Safari.",
   "den": "Safari cache.",
   "how_vi": "Safari › Cài đặt › Nâng cao › bật menu Phát triển → Phát triển › Dọn sạch bộ nhớ đệm.",
   "how_en": "Safari › Settings › Advanced › show Develop menu → Develop › Empty Caches.",
   "paths": [
    "~/Library/Caches/com.apple.Safari"
   ],
   "risk": 0,
   "close": [
    "Safari"
   ]
  },
  {
   "slug": "app-zalo-cache",
   "id": "app.zalo.cache",
   "group": "chat",
   "os": [
    "win"
   ],
   "vi": "Zalo – bộ nhớ đệm",
   "en": "Zalo – cache",
   "dvi": "Bộ nhớ đệm, ảnh thu nhỏ, nhật ký của Zalo PC (mọi tài khoản trên máy). Không xoá tin nhắn. Cần đóng Zalo.",
   "den": "Zalo PC cache, thumbnails and logs (all accounts on this PC). Messages are kept. Close Zalo first.",
   "how_vi": "Zalo › Cài đặt › Dữ liệu › Quản lý dữ liệu › Bộ nhớ đệm → Xoá. Hoặc đóng Zalo rồi xoá các thư mục Cache / logs trong %localappdata%\\ZaloPC.",
   "how_en": "Zalo › Settings › Data › Manage data › Cache → Clear. Or close Zalo and delete the Cache / logs folders in %localappdata%\\ZaloPC.",
   "paths": [
    "%LOCALAPPDATA%\\ZaloPC",
    "%APPDATA%\\ZaloPC",
    "%APPDATA%\\ZaloData"
   ],
   "risk": 0,
   "kind": "zalo-cache",
   "close": [
    "Zalo.exe"
   ]
  },
  {
   "slug": "app-zalo-media",
   "id": "app.zalo.media",
   "group": "chat",
   "os": [
    "win"
   ],
   "vi": "Zalo – ảnh, video, tệp cũ hơn 90 ngày",
   "en": "Zalo – photos, videos, files older than 90 days",
   "dvi": "Ảnh / video / tệp đã nhận trong Zalo cũ hơn 90 ngày. Tin nhắn còn nguyên, nhưng tệp đã quá hạn lưu trên máy chủ Zalo sẽ không mở lại được. Đi vào cách ly để hoàn tác.",
   "den": "Photos / videos / files received in Zalo older than 90 days. Messages stay, but files past Zalo's server retention cannot be reopened. Goes to quarantine so it can be undone.",
   "how_vi": "Zalo › Cài đặt › Dữ liệu › Quản lý dữ liệu → chọn Ảnh / Video / Tệp → Xoá. Tệp đã nhận: mở thư mục Zalo Received Files, xoá tệp không cần.",
   "how_en": "Zalo › Settings › Data › Manage data → choose Photos / Videos / Files → Delete. Received files: open Zalo Received Files and delete what you no longer need.",
   "paths": [
    "%APPDATA%\\ZaloPC\\Zalo Received Files",
    "%USERPROFILE%\\Documents\\Zalo Received Files",
    "%LOCALAPPDATA%\\ZaloPC"
   ],
   "minAge": 90,
   "risk": 1,
   "kind": "zalo-media",
   "close": [
    "Zalo.exe"
   ]
  },
  {
   "slug": "app-telegram",
   "id": "app.telegram",
   "group": "chat",
   "os": [
    "win"
   ],
   "vi": "Telegram Desktop – bộ nhớ đệm",
   "en": "Telegram Desktop – cache",
   "dvi": "Ảnh, video, sticker đã xem (tdata\\user_data). Telegram tải lại từ đám mây khi mở lại tin nhắn.",
   "den": "Photos, videos and stickers already viewed (tdata\\user_data). Telegram re-downloads them from the cloud.",
   "how_vi": "Telegram › Cài đặt › Nâng cao › Quản lý bộ nhớ thiết bị → Xoá tất cả.",
   "how_en": "Telegram › Settings › Advanced › Manage local storage → Clear all.",
   "paths": [
    "%APPDATA%\\Telegram Desktop\\tdata\\user_data",
    "%APPDATA%\\Telegram Desktop\\tdata\\emoji"
   ],
   "risk": 0,
   "close": [
    "Telegram.exe"
   ]
  },
  {
   "slug": "app-discord",
   "id": "app.discord",
   "group": "chat",
   "os": [
    "win"
   ],
   "vi": "Discord – bộ nhớ đệm",
   "en": "Discord – cache",
   "dvi": "Bộ nhớ đệm của Discord.",
   "den": "Discord cache.",
   "how_vi": "Đóng Discord → Windows + R → %appdata%\\discord → xoá Cache, Code Cache, GPUCache.",
   "how_en": "Quit Discord → Windows + R → %appdata%\\discord → delete Cache, Code Cache, GPUCache.",
   "paths": [
    "%APPDATA%\\discord\\Cache\\Cache_Data",
    "%APPDATA%\\discord\\Code Cache",
    "%APPDATA%\\discord\\GPUCache"
   ],
   "risk": 0,
   "close": [
    "Discord.exe"
   ]
  },
  {
   "slug": "app-teams",
   "id": "app.teams",
   "group": "chat",
   "os": [
    "win"
   ],
   "vi": "Microsoft Teams (bản cổ điển) – bộ nhớ đệm",
   "en": "Microsoft Teams (classic) – cache",
   "dvi": "Bộ nhớ đệm của Teams bản cổ điển.",
   "den": "Classic Teams cache.",
   "how_vi": "Thoát Teams → %appdata%\\Microsoft\\Teams → xoá Cache, Code Cache, GPUCache.",
   "how_en": "Quit Teams → %appdata%\\Microsoft\\Teams → delete Cache, Code Cache, GPUCache.",
   "paths": [
    "%APPDATA%\\Microsoft\\Teams\\Cache",
    "%APPDATA%\\Microsoft\\Teams\\Code Cache",
    "%APPDATA%\\Microsoft\\Teams\\GPUCache",
    "%APPDATA%\\Microsoft\\Teams\\Service Worker\\CacheStorage"
   ],
   "risk": 0,
   "close": [
    "Teams.exe"
   ]
  },
  {
   "slug": "app-teams-new",
   "id": "app.teams.new",
   "group": "chat",
   "os": [
    "win"
   ],
   "vi": "Microsoft Teams (mới) – bộ nhớ đệm",
   "en": "Microsoft Teams (new) – cache",
   "dvi": "Bộ nhớ đệm trình duyệt nhúng của Teams mới (gói Store MSTeams). Không đụng tin nhắn, tệp, đăng nhập. Đường dẫn chưa thử trên mọi máy – báo lại nếu không thấy.",
   "den": "Embedded browser cache of new Teams (MSTeams Store package). Messages, files and sign-in are untouched. Path not verified on every PC – let us know if it is missing.",
   "how_vi": "Cài đặt Windows › Ứng dụng › Microsoft Teams › Tuỳ chọn nâng cao › Sửa (Repair) – hoặc thoát Teams rồi xoá các thư mục Cache trong gói MSTeams.",
   "how_en": "Windows Settings › Apps › Microsoft Teams › Advanced options › Repair – or quit Teams and delete the Cache folders in the MSTeams package.",
   "paths": [
    "%LOCALAPPDATA%\\Packages\\MSTeams_8wekyb3d8bbwe\\LocalCache\\Microsoft\\MSTeams\\EBWebView\\*\\Cache",
    "%LOCALAPPDATA%\\Packages\\MSTeams_8wekyb3d8bbwe\\LocalCache\\Microsoft\\MSTeams\\EBWebView\\*\\Code Cache",
    "%LOCALAPPDATA%\\Packages\\MSTeams_8wekyb3d8bbwe\\LocalCache\\Microsoft\\MSTeams\\EBWebView\\*\\GPUCache"
   ],
   "risk": 0,
   "close": [
    "ms-teams.exe"
   ]
  },
  {
   "slug": "app-spotify",
   "id": "app.spotify",
   "group": "media",
   "os": [
    "win"
   ],
   "vi": "Spotify – bộ nhớ đệm",
   "en": "Spotify – cache",
   "dvi": "Nhạc đã phát lưu tạm (không phải bài tải về nghe ngoại tuyến).",
   "den": "Streamed music cache (not offline downloads).",
   "how_vi": "Spotify › Cài đặt › Bộ nhớ › Xoá bộ nhớ đệm.",
   "how_en": "Spotify › Settings › Storage › Clear cache.",
   "paths": [
    "%LOCALAPPDATA%\\Spotify\\Data",
    "%LOCALAPPDATA%\\Spotify\\Browser\\Cache"
   ],
   "risk": 0,
   "close": [
    "Spotify.exe"
   ]
  },
  {
   "slug": "app-steam",
   "id": "app.steam",
   "group": "games",
   "os": [
    "win"
   ],
   "vi": "Steam – bộ nhớ đệm trang web",
   "en": "Steam – web cache",
   "dvi": "Bộ nhớ đệm trình duyệt bên trong Steam.",
   "den": "Steam's built-in browser cache.",
   "how_vi": "Steam › Cài đặt › Trong game › Xoá bộ nhớ đệm trình duyệt web.",
   "how_en": "Steam › Settings › In Game › Delete web browser data.",
   "paths": [
    "%LOCALAPPDATA%\\Steam\\htmlcache"
   ],
   "risk": 0,
   "close": [
    "steam.exe"
   ]
  },
  {
   "slug": "game-steam-shader",
   "id": "game.steam.shader",
   "group": "games",
   "os": [
    "win"
   ],
   "vi": "Steam – bộ nhớ đệm shader của game",
   "en": "Steam – game shader cache",
   "dvi": "Shader đã biên dịch sẵn cho từng game trong thư viện Steam mặc định (steamapps\\shadercache). Steam tự tạo lại khi chạy game; lần chạy đầu có thể giật nhẹ. Thư viện ở ổ khác không được quét.",
   "den": "Pre-compiled shaders for each game in the default Steam library (steamapps\\shadercache). Steam rebuilds them when a game runs; the first run may stutter a little. Libraries on other drives are not scanned.",
   "how_vi": "Thoát Steam, mở thư mục Steam\\steamapps\\shadercache và xoá các thư mục con. Có thể tắt ở Steam › Cài đặt › Tải nội dung shader trước.",
   "how_en": "Exit Steam, open Steam\\steamapps\\shadercache and delete its subfolders. You can turn it off in Steam › Settings › Shader Pre-Caching.",
   "paths": [
    "%PROGRAMFILES(X86)%\\Steam\\steamapps\\shadercache"
   ],
   "risk": 1,
   "close": [
    "steam.exe"
   ]
  },
  {
   "slug": "game-epic-webcache",
   "id": "game.epic.webcache",
   "group": "games",
   "os": [
    "win"
   ],
   "vi": "Epic Games Launcher – bộ nhớ đệm trang web",
   "en": "Epic Games Launcher – web cache",
   "dvi": "Bộ nhớ đệm trang cửa hàng bên trong Epic Games Launcher (Saved\\webcache*). Trình khởi chạy tự tạo lại; game đã cài không bị đụng tới.",
   "den": "Store page cache inside the Epic Games Launcher (Saved\\webcache*). The launcher rebuilds it; installed games are not touched.",
   "how_vi": "Thoát Epic Games Launcher (cả ở khay hệ thống), mở %LOCALAPPDATA%\\EpicGamesLauncher\\Saved và xoá các thư mục webcache.",
   "how_en": "Exit the Epic Games Launcher (also from the system tray), open %LOCALAPPDATA%\\EpicGamesLauncher\\Saved and delete the webcache folders.",
   "paths": [
    "%LOCALAPPDATA%\\EpicGamesLauncher\\Saved\\webcache*"
   ],
   "risk": 0,
   "close": [
    "EpicGamesLauncher.exe"
   ]
  },
  {
   "slug": "app-vscode",
   "id": "app.vscode",
   "group": "dev",
   "os": [
    "win"
   ],
   "vi": "VS Code – bộ nhớ đệm, nhật ký",
   "en": "VS Code – cache, logs",
   "dvi": "Bộ nhớ đệm, gói tiện ích đã tải, nhật ký của Visual Studio Code.",
   "den": "Visual Studio Code caches, downloaded extension packages and logs.",
   "how_vi": "Đóng VS Code → %appdata%\\Code → xoá Cache, CachedData, CachedExtensionVSIXs, logs.",
   "how_en": "Quit VS Code → %appdata%\\Code → delete Cache, CachedData, CachedExtensionVSIXs, logs.",
   "paths": [
    "%APPDATA%\\Code\\Cache",
    "%APPDATA%\\Code\\CachedData",
    "%APPDATA%\\Code\\CachedExtensionVSIXs",
    "%APPDATA%\\Code\\logs",
    "%APPDATA%\\Code\\Code Cache"
   ],
   "risk": 0,
   "close": [
    "Code.exe"
   ]
  },
  {
   "slug": "app-adobe",
   "id": "app.adobe",
   "group": "media",
   "os": [
    "win"
   ],
   "vi": "Adobe – Media Cache",
   "en": "Adobe – Media Cache",
   "dvi": "Tệp đệm âm thanh / video của Premiere, After Effects, Media Encoder. Dự án mở lại sẽ tạo lại (lâu hơn lần đầu).",
   "den": "Audio / video cache of Premiere, After Effects, Media Encoder. Rebuilt when projects are reopened (slower the first time).",
   "how_vi": "Premiere Pro › Edit › Preferences › Media Cache › Delete Unused.",
   "how_en": "Premiere Pro › Edit › Preferences › Media Cache › Delete Unused.",
   "paths": [
    "%APPDATA%\\Adobe\\Common\\Media Cache Files",
    "%APPDATA%\\Adobe\\Common\\Media Cache",
    "%APPDATA%\\Adobe\\Common\\Peak Files"
   ],
   "risk": 1,
   "close": [
    "Adobe Premiere Pro.exe",
    "AfterFX.exe"
   ]
  },
  {
   "slug": "app-capcut",
   "id": "app.capcut",
   "group": "media",
   "os": [
    "win"
   ],
   "vi": "CapCut – bộ nhớ đệm",
   "en": "CapCut – cache",
   "dvi": "Tệp đệm, ảnh xem trước, hiệu ứng đã tải của CapCut. Dự án không bị xoá.",
   "den": "CapCut cache, previews and downloaded effects. Projects are not touched.",
   "how_vi": "CapCut › Cài đặt › Bộ nhớ đệm › Xoá bộ nhớ đệm.",
   "how_en": "CapCut › Settings › Cache › Clear cache.",
   "paths": [
    "%LOCALAPPDATA%\\CapCut\\User Data\\Cache"
   ],
   "risk": 1,
   "close": [
    "CapCut.exe"
   ]
  },
  {
   "slug": "app-office",
   "id": "app.office",
   "group": "apps",
   "os": [
    "win"
   ],
   "vi": "Microsoft Office – bộ nhớ đệm tài liệu",
   "en": "Microsoft Office – document cache",
   "dvi": "Bộ nhớ đệm Office Document Cache (bản sao tệp OneDrive / SharePoint đã mở). Nên đồng bộ xong trước khi dọn.",
   "den": "Office Document Cache (copies of opened OneDrive / SharePoint files). Make sure sync has finished first.",
   "how_vi": "Word › Tệp › Tuỳ chọn › Lưu › Thiết đặt bộ nhớ đệm › Xoá tệp đã lưu trong bộ nhớ đệm.",
   "how_en": "Word › File › Options › Save › Cache Settings › Delete cached files.",
   "paths": [
    "%LOCALAPPDATA%\\Microsoft\\Office\\16.0\\OfficeFileCache"
   ],
   "risk": 1,
   "close": [
    "WINWORD.EXE",
    "EXCEL.EXE",
    "POWERPNT.EXE",
    "OUTLOOK.EXE"
   ]
  },
  {
   "slug": "app-outlook-temp",
   "id": "app.outlook.temp",
   "group": "apps",
   "os": [
    "win"
   ],
   "vi": "Outlook – thư mục tạm của tệp đính kèm",
   "en": "Outlook – attachment temp folder",
   "dvi": "Bản tạm của tệp đính kèm đã mở xem từ Outlook (Content.Outlook), chỉ tệp cũ hơn 14 ngày. CẨN THẬN: tệp đính kèm bạn mở ra, sửa rồi bấm Lưu thì bản đã sửa CHỈ nằm ở đây – hãy lưu lại vào thư mục của bạn trước khi dọn. Thư và tệp gốc trong hộp thư không bị đụng tới.",
   "den": "Temp copies of attachments opened from Outlook (Content.Outlook), only files older than 14 days. CAREFUL: if you opened an attachment, edited it and pressed Save, the edited copy ONLY lives here – save it to your own folder before cleaning. Mail and original attachments in the mailbox are untouched.",
   "how_vi": "Đóng Outlook → mở %localappdata%\\Microsoft\\Windows\\INetCache\\Content.Outlook → xoá tệp trong thư mục con.",
   "how_en": "Close Outlook → open %localappdata%\\Microsoft\\Windows\\INetCache\\Content.Outlook → delete files in the subfolder.",
   "paths": [
    "%LOCALAPPDATA%\\Microsoft\\Windows\\INetCache\\Content.Outlook"
   ],
   "minAge": 14,
   "risk": 2,
   "close": [
    "OUTLOOK.EXE"
   ]
  },
  {
   "slug": "ai-ollama-orphan",
   "id": "ai.ollama.orphan",
   "group": "ai",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Ollama – blob mồ côi & tải dở",
   "en": "Ollama – orphan blobs & partial downloads",
   "dvi": "Lớp model không còn model nào dùng (sau khi xoá / cập nhật model) và tệp tải dở. Model đang có KHÔNG bị đụng tới.",
   "den": "Model layers no model uses any more (after removing / updating models) and partial downloads. Installed models are NOT touched.",
   "how_vi": "ollama list → ollama rm <model không dùng>. Blob mồ côi: tCleanKit đối chiếu manifests với blobs.",
   "how_en": "ollama list → ollama rm <unused model>. Orphan blobs: tCleanKit cross-checks manifests against blobs.",
   "paths": [
    "%OLLAMA_MODELS%",
    "~/.ollama/models",
    "/usr/share/ollama/.ollama/models"
   ],
   "risk": 0,
   "kind": "ollama-orphans"
  },
  {
   "slug": "ai-hf-incomplete",
   "id": "ai.hf.incomplete",
   "group": "ai",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Hugging Face – tệp tải dở",
   "en": "Hugging Face – incomplete downloads",
   "dvi": "Tệp *.incomplete do tải model bị ngắt giữa chừng trong bộ nhớ đệm Hugging Face.",
   "den": "*.incomplete files from interrupted model downloads in the Hugging Face cache.",
   "how_vi": "hf cache scan / huggingface-cli delete-cache, hoặc xoá tệp *.incomplete trong ~/.cache/huggingface/hub.",
   "how_en": "hf cache scan / huggingface-cli delete-cache, or delete *.incomplete files in ~/.cache/huggingface/hub.",
   "paths": [
    "%HF_HOME%\\hub",
    "~/.cache/huggingface/hub"
   ],
   "mask": "*.incomplete;*.lock",
   "minAge": 1,
   "risk": 0
  },
  {
   "slug": "ai-hf-xet",
   "id": "ai.hf.xet",
   "group": "ai",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Hugging Face – bộ nhớ đệm Xet",
   "en": "Hugging Face – Xet cache",
   "dvi": "Bộ nhớ đệm khối dữ liệu Xet (tăng tốc tải lại). Model đã tải không bị ảnh hưởng.",
   "den": "Xet chunk cache (speeds up re-downloads). Downloaded models are not affected.",
   "how_vi": "Xoá thư mục ~/.cache/huggingface/xet.",
   "how_en": "Delete ~/.cache/huggingface/xet.",
   "paths": [
    "%HF_HOME%\\xet",
    "~/.cache/huggingface/xet"
   ],
   "risk": 1
  },
  {
   "slug": "ai-pip",
   "id": "ai.pip",
   "group": "ai",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "pip / uv – bộ nhớ đệm gói Python",
   "en": "pip / uv – Python package cache",
   "dvi": "Gói Python đã tải (PyTorch, CUDA… thường hàng GB). Cài lại sẽ tải lại.",
   "den": "Downloaded Python packages (PyTorch, CUDA… often GBs). Reinstalling downloads them again.",
   "how_vi": "pip cache purge · uv cache clean",
   "how_en": "pip cache purge · uv cache clean",
   "paths": [
    "%LOCALAPPDATA%\\pip\\Cache",
    "%LOCALAPPDATA%\\uv\\cache",
    "~/.cache/pip",
    "~/.cache/uv",
    "~/Library/Caches/pip"
   ],
   "risk": 0
  },
  {
   "slug": "ai-conda",
   "id": "ai.conda",
   "group": "ai",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Conda – gói đã tải",
   "en": "Conda – downloaded packages",
   "dvi": "Tệp gói .conda / .tar.bz2 đã giải nén xong trong thư mục pkgs.",
   "den": "Package archives (.conda / .tar.bz2) already extracted in pkgs.",
   "how_vi": "conda clean --tarballs",
   "how_en": "conda clean --tarballs",
   "paths": [
    "%USERPROFILE%\\miniconda3\\pkgs",
    "%USERPROFILE%\\anaconda3\\pkgs",
    "~/miniconda3/pkgs",
    "~/anaconda3/pkgs",
    "~/miniforge3/pkgs"
   ],
   "mask": "*.conda;*.tar.bz2",
   "risk": 0
  },
  {
   "slug": "ai-torch",
   "id": "ai.torch",
   "group": "ai",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "PyTorch Hub – checkpoint đã tải",
   "en": "PyTorch Hub – downloaded checkpoints",
   "dvi": "Trọng số model PyTorch Hub tải về tự động. Lần chạy sau sẽ tải lại.",
   "den": "Model weights downloaded automatically by PyTorch Hub. Downloaded again on next use.",
   "how_vi": "Xoá ~/.cache/torch/hub/checkpoints.",
   "how_en": "Delete ~/.cache/torch/hub/checkpoints.",
   "paths": [
    "%USERPROFILE%\\.cache\\torch\\hub",
    "~/.cache/torch/hub"
   ],
   "risk": 1
  },
  {
   "slug": "ai-whisper",
   "id": "ai.whisper",
   "group": "ai",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Whisper – model đã tải",
   "en": "Whisper – downloaded models",
   "dvi": "Model nhận dạng giọng nói Whisper tải tự động.",
   "den": "Whisper speech models downloaded automatically.",
   "how_vi": "Xoá ~/.cache/whisper.",
   "how_en": "Delete ~/.cache/whisper.",
   "paths": [
    "%USERPROFILE%\\.cache\\whisper",
    "~/.cache/whisper"
   ],
   "risk": 1
  },
  {
   "slug": "ai-lmstudio",
   "id": "ai.lmstudio",
   "group": "ai",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "LM Studio – model",
   "en": "LM Studio – models",
   "dvi": "Model GGUF của LM Studio. tCleanKit chỉ báo dung lượng – xoá model trong LM Studio (My Models), hoặc gộp model trùng ở thẻ AI & Lập trình.",
   "den": "LM Studio GGUF models. tCleanKit only reports the size – remove models in LM Studio (My Models), or merge duplicates in the AI & Developer tab.",
   "how_vi": "LM Studio › My Models → chuột phải model › Delete.",
   "how_en": "LM Studio › My Models → right-click model › Delete.",
   "paths": [
    "~/.lmstudio/models",
    "~/.cache/lm-studio/models"
   ],
   "risk": 2,
   "kind": "report"
  },
  {
   "slug": "dev-npm",
   "id": "dev.npm",
   "group": "dev",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "npm – bộ nhớ đệm",
   "en": "npm – cache",
   "dvi": "Gói npm đã tải (_cacache). npm tự tải lại khi cần.",
   "den": "Downloaded npm packages (_cacache). npm re-downloads when needed.",
   "how_vi": "npm cache clean --force",
   "how_en": "npm cache clean --force",
   "paths": [
    "%LOCALAPPDATA%\\npm-cache\\_cacache",
    "~/.npm/_cacache"
   ],
   "risk": 0
  },
  {
   "slug": "dev-yarn",
   "id": "dev.yarn",
   "group": "dev",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Yarn – bộ nhớ đệm",
   "en": "Yarn – cache",
   "dvi": "Gói Yarn đã tải.",
   "den": "Downloaded Yarn packages.",
   "how_vi": "yarn cache clean",
   "how_en": "yarn cache clean",
   "paths": [
    "%LOCALAPPDATA%\\Yarn\\Cache",
    "~/.cache/yarn",
    "~/Library/Caches/Yarn"
   ],
   "risk": 0
  },
  {
   "slug": "dev-bun",
   "id": "dev.bun",
   "group": "dev",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Bun – bộ nhớ đệm",
   "en": "Bun – cache",
   "dvi": "Gói Bun đã tải.",
   "den": "Downloaded Bun packages.",
   "how_vi": "bun pm cache rm",
   "how_en": "bun pm cache rm",
   "paths": [
    "%USERPROFILE%\\.bun\\install\\cache",
    "~/.bun/install/cache"
   ],
   "risk": 0
  },
  {
   "slug": "dev-playwright",
   "id": "dev.playwright",
   "group": "dev",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Trình duyệt kiểm thử Playwright",
   "en": "Playwright test browsers",
   "dvi": "Chromium / Firefox / WebKit do Playwright tải để chạy kiểm thử – vài trăm MB mỗi phiên bản. Cài lại bằng npx playwright install.",
   "den": "Chromium / Firefox / WebKit downloaded by Playwright for tests – hundreds of MB per version. Reinstall with npx playwright install.",
   "how_vi": "npx playwright uninstall --all",
   "how_en": "npx playwright uninstall --all",
   "paths": [
    "%LOCALAPPDATA%\\ms-playwright",
    "~/.cache/ms-playwright",
    "~/Library/Caches/ms-playwright"
   ],
   "risk": 1
  },
  {
   "slug": "dev-pnpm",
   "id": "dev.pnpm",
   "group": "dev",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "pnpm – gói không còn dùng",
   "en": "pnpm – unreferenced packages",
   "dvi": "Gói trong kho pnpm không còn dự án nào dùng (pnpm store prune).",
   "den": "Packages in the pnpm store no project uses (pnpm store prune).",
   "how_vi": "pnpm store prune",
   "how_en": "pnpm store prune",
   "paths": [],
   "risk": 1,
   "kind": "command",
   "cmd": "pnpm|store|prune"
  },
  {
   "slug": "dev-gradle",
   "id": "dev.gradle",
   "group": "dev",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Gradle – bộ nhớ đệm",
   "en": "Gradle – caches",
   "dvi": "Thư viện và bản build Gradle lưu tạm. Lần build sau tải lại (lâu hơn).",
   "den": "Gradle libraries and build caches. Next build downloads again (slower).",
   "how_vi": "Xoá ~/.gradle/caches (khi không có Gradle đang chạy).",
   "how_en": "Delete ~/.gradle/caches (with no Gradle running).",
   "paths": [
    "~/.gradle/caches"
   ],
   "risk": 1,
   "close": [
    "java.exe",
    "java"
   ]
  },
  {
   "slug": "dev-nuget",
   "id": "dev.nuget",
   "group": "dev",
   "os": [
    "win"
   ],
   "vi": "NuGet – bộ nhớ đệm HTTP",
   "en": "NuGet – HTTP cache",
   "dvi": "Bộ nhớ đệm HTTP của NuGet.",
   "den": "NuGet HTTP cache.",
   "how_vi": "dotnet nuget locals http-cache --clear",
   "how_en": "dotnet nuget locals http-cache --clear",
   "paths": [
    "%LOCALAPPDATA%\\NuGet\\v3-cache",
    "%LOCALAPPDATA%\\NuGet\\plugins-cache"
   ],
   "risk": 0
  },
  {
   "slug": "dev-go",
   "id": "dev.go",
   "group": "dev",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Go – bộ nhớ đệm build",
   "en": "Go – build cache",
   "dvi": "Bộ nhớ đệm biên dịch của Go.",
   "den": "Go build cache.",
   "how_vi": "go clean -cache",
   "how_en": "go clean -cache",
   "paths": [
    "%LOCALAPPDATA%\\go-build",
    "~/.cache/go-build",
    "~/Library/Caches/go-build"
   ],
   "risk": 0
  },
  {
   "slug": "dev-cargo",
   "id": "dev.cargo",
   "group": "dev",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Cargo – gói đã tải",
   "en": "Cargo – downloaded crates",
   "dvi": "Crate .crate đã tải trong registry/cache.",
   "den": "Downloaded .crate archives in registry/cache.",
   "how_vi": "cargo cache --autoclean (cargo-cache) hoặc xoá ~/.cargo/registry/cache.",
   "how_en": "cargo cache --autoclean (cargo-cache) or delete ~/.cargo/registry/cache.",
   "paths": [
    "~/.cargo/registry/cache"
   ],
   "risk": 0
  },
  {
   "slug": "dev-jetbrains",
   "id": "dev.jetbrains",
   "group": "dev",
   "os": [
    "win"
   ],
   "vi": "JetBrains – bộ nhớ đệm IDE",
   "en": "JetBrains – IDE caches",
   "dvi": "Chỉ mục và bộ nhớ đệm của IntelliJ, PyCharm, Rider… IDE tự lập lại chỉ mục.",
   "den": "IntelliJ, PyCharm, Rider… indexes and caches. The IDE re-indexes.",
   "how_vi": "IDE › File › Invalidate Caches…",
   "how_en": "IDE › File › Invalidate Caches…",
   "paths": [
    "%LOCALAPPDATA%\\JetBrains\\*\\caches",
    "%LOCALAPPDATA%\\JetBrains\\*\\index"
   ],
   "risk": 1
  },
  {
   "slug": "dev-docker",
   "id": "dev.docker",
   "group": "dev",
   "os": [
    "win",
    "linux",
    "mac"
   ],
   "vi": "Docker – bộ nhớ đệm build & image không dùng",
   "en": "Docker – build cache & dangling images",
   "dvi": "docker builder prune + docker image prune (chỉ image không có tag). Container và volume KHÔNG bị xoá.",
   "den": "docker builder prune + docker image prune (untagged images only). Containers and volumes are NOT removed.",
   "how_vi": "docker builder prune -f && docker image prune -f",
   "how_en": "docker builder prune -f && docker image prune -f",
   "paths": [],
   "risk": 1,
   "kind": "docker"
  },
  {
   "slug": "dev-wsl",
   "id": "dev.wsl",
   "group": "dev",
   "os": [
    "win"
   ],
   "vi": "WSL / Docker Desktop – ổ ảo phình to",
   "en": "WSL / Docker Desktop – grown virtual disks",
   "dvi": "Ổ ảo ext4.vhdx / docker_data.vhdx không tự co lại khi xoá dữ liệu bên trong. tCleanKit báo dung lượng và hướng dẫn thu gọn (compact).",
   "den": "ext4.vhdx / docker_data.vhdx don't shrink when data inside is deleted. tCleanKit reports the size and shows how to compact them.",
   "how_vi": "wsl --shutdown → PowerShell (Admin): Optimize-VHD -Path <đường dẫn .vhdx> -Mode Full (Hyper-V) hoặc diskpart › select vdisk file=<.vhdx> › compact vdisk.",
   "how_en": "wsl --shutdown → PowerShell (Admin): Optimize-VHD -Path <path .vhdx> -Mode Full (Hyper-V) or diskpart › select vdisk file=<.vhdx> › compact vdisk.",
   "paths": [
    "%LOCALAPPDATA%\\Packages\\*\\LocalState",
    "%LOCALAPPDATA%\\Docker\\wsl\\disk",
    "%LOCALAPPDATA%\\Docker\\wsl\\data"
   ],
   "mask": "*.vhdx",
   "risk": 2,
   "kind": "report"
  },
  {
   "slug": "dev-xcode",
   "id": "dev.xcode",
   "group": "dev",
   "os": [
    "mac"
   ],
   "vi": "Xcode – DerivedData",
   "en": "Xcode – DerivedData",
   "dvi": "Sản phẩm build trung gian của Xcode. Build lại sẽ tạo lại.",
   "den": "Xcode intermediate build products. Rebuilt on next build.",
   "how_vi": "Xcode › Settings › Locations › DerivedData → mở thư mục → xoá.",
   "how_en": "Xcode › Settings › Locations › DerivedData → open → delete.",
   "paths": [
    "~/Library/Developer/Xcode/DerivedData"
   ],
   "risk": 0,
   "close": [
    "Xcode"
   ]
  },
  {
   "slug": "dev-coresim",
   "id": "dev.coresim",
   "group": "dev",
   "os": [
    "mac"
   ],
   "vi": "Bộ nhớ đệm Simulator (Xcode)",
   "en": "Simulator caches (Xcode)",
   "dvi": "Bộ nhớ đệm của CoreSimulator. Tự tạo lại; không xoá máy ảo / dữ liệu ứng dụng trong simulator.",
   "den": "CoreSimulator caches. Rebuilt automatically; simulators and their app data are kept.",
   "how_vi": "Thoát Simulator → xoá ~/Library/Developer/CoreSimulator/Caches; simulator không dùng: xcrun simctl delete unavailable.",
   "how_en": "Quit Simulator → delete ~/Library/Developer/CoreSimulator/Caches; unused simulators: xcrun simctl delete unavailable.",
   "paths": [
    "~/Library/Developer/CoreSimulator/Caches"
   ],
   "risk": 0,
   "close": [
    "Simulator"
   ]
  },
  {
   "slug": "srv-profiles-temp",
   "id": "srv.profiles.temp",
   "group": "server",
   "os": [
    "win"
   ],
   "vi": "Tệp tạm của MỌI người dùng (RDS)",
   "en": "Temporary files of ALL users (RDS)",
   "dvi": "Thư mục Temp của từng hồ sơ trong C:\\Users – hợp cho máy chủ Remote Desktop nhiều người dùng. Cần quyền quản trị.",
   "den": "Temp folder of every profile in C:\\Users – for multi-user Remote Desktop servers. Needs administrator rights.",
   "how_vi": "Với từng người dùng: C:\\Users\\<tên>\\AppData\\Local\\Temp → xoá tệp cũ (khi người đó đã đăng xuất).",
   "how_en": "For each user: C:\\Users\\<name>\\AppData\\Local\\Temp → delete old files (while they are signed out).",
   "paths": [
    "%ALLUSERS%\\AppData\\Local\\Temp"
   ],
   "minAge": 2,
   "risk": 0,
   "admin": true,
   "pro": true
  },
  {
   "slug": "srv-profiles-browser",
   "id": "srv.profiles.browser",
   "group": "server",
   "os": [
    "win"
   ],
   "vi": "Bộ nhớ đệm trình duyệt của MỌI người dùng (RDS)",
   "en": "Browser caches of ALL users (RDS)",
   "dvi": "Chrome / Edge / Cốc Cốc cache của từng hồ sơ trên máy chủ nhiều người dùng.",
   "den": "Chrome / Edge / Cốc Cốc caches of every profile on multi-user servers.",
   "how_vi": "Dùng Chính sách nhóm giới hạn dung lượng cache, hoặc xoá thư mục Cache_Data của từng hồ sơ.",
   "how_en": "Use Group Policy to cap cache size, or delete each profile's Cache_Data folder.",
   "paths": [
    "%ALLUSERS%\\AppData\\Local\\Google\\Chrome\\User Data\\*\\Cache\\Cache_Data",
    "%ALLUSERS%\\AppData\\Local\\Microsoft\\Edge\\User Data\\*\\Cache\\Cache_Data",
    "%ALLUSERS%\\AppData\\Local\\CocCoc\\Browser\\User Data\\*\\Cache\\Cache_Data"
   ],
   "risk": 0,
   "admin": true,
   "pro": true
  },
  {
   "slug": "srv-iis",
   "id": "srv.iis",
   "group": "server",
   "os": [
    "win"
   ],
   "vi": "Nhật ký IIS cũ hơn 30 ngày",
   "en": "IIS logs older than 30 days",
   "dvi": "Nhật ký truy cập web IIS (inetpub\\logs). Giữ 30 ngày gần nhất.",
   "den": "IIS web access logs (inetpub\\logs). Keeps the last 30 days.",
   "how_vi": "PowerShell (Admin): Get-ChildItem C:\\inetpub\\logs\\LogFiles -Recurse -Filter *.log | ? LastWriteTime -lt (Get-Date).AddDays(-30) | Remove-Item",
   "how_en": "PowerShell (Admin): Get-ChildItem C:\\inetpub\\logs\\LogFiles -Recurse -Filter *.log | ? LastWriteTime -lt (Get-Date).AddDays(-30) | Remove-Item",
   "paths": [
    "%SYSTEMDRIVE%\\inetpub\\logs\\LogFiles"
   ],
   "mask": "*.log",
   "minAge": 30,
   "risk": 0,
   "admin": true,
   "pro": true
  },
  {
   "slug": "srv-sqlerr",
   "id": "srv.sqlerr",
   "group": "server",
   "os": [
    "win"
   ],
   "vi": "SQL Server – ERRORLOG cũ",
   "en": "SQL Server – old ERRORLOG files",
   "dvi": "Nhật ký lỗi SQL Server đã xoay vòng (ERRORLOG.1…). Không đụng tới cơ sở dữ liệu.",
   "den": "Rotated SQL Server error logs (ERRORLOG.1…). Databases are not touched.",
   "how_vi": "SSMS › Management › SQL Server Logs; giới hạn số tệp: chuột phải › Configure.",
   "how_en": "SSMS › Management › SQL Server Logs; limit the number of files: right-click › Configure.",
   "paths": [
    "%PROGRAMFILES%\\Microsoft SQL Server\\*\\MSSQL\\Log"
   ],
   "mask": "ERRORLOG.*;SQLAGENT.*;*.mdmp",
   "minAge": 30,
   "risk": 1,
   "admin": true,
   "pro": true
  },
  {
   "slug": "srv-wsus",
   "id": "srv.wsus",
   "group": "server",
   "os": [
    "win"
   ],
   "vi": "WSUS – dọn bản cập nhật cũ",
   "en": "WSUS – server cleanup",
   "dvi": "Chạy Server Cleanup Wizard của WSUS bằng PowerShell (bản cập nhật hết hạn / bị thay thế, tệp không cần). Chỉ trên máy chủ có WSUS.",
   "den": "Runs the WSUS Server Cleanup Wizard via PowerShell (expired / superseded updates, unneeded files). Only on servers with WSUS.",
   "how_vi": "WSUS Console › Options › Server Cleanup Wizard.",
   "how_en": "WSUS Console › Options › Server Cleanup Wizard.",
   "paths": [],
   "risk": 1,
   "kind": "command",
   "cmd": "powershell.exe|-NoProfile|-Command|Invoke-WsusServerCleanup -CleanupObsoleteUpdates -CleanupUnneededContentFiles -DeclineExpiredUpdates -DeclineSupersededUpdates",
   "admin": true,
   "pro": true
  },
  {
   "slug": "srv-exchange",
   "id": "srv.exchange",
   "group": "server",
   "os": [
    "win"
   ],
   "vi": "Exchange – nhật ký giao dịch",
   "en": "Exchange – transaction logs",
   "dvi": "CHỈ BÁO dung lượng. Nhật ký giao dịch Exchange chỉ được cắt bởi phần mềm sao lưu – tuyệt đối không xoá tay.",
   "den": "REPORT ONLY. Exchange transaction logs are truncated by backup software – never delete them by hand.",
   "how_vi": "Chạy sao lưu đầy đủ bằng phần mềm hỗ trợ Exchange (VSS) để Exchange tự cắt nhật ký.",
   "how_en": "Run a full Exchange-aware (VSS) backup so Exchange truncates its logs.",
   "paths": [
    "%PROGRAMFILES%\\Microsoft\\Exchange Server\\V15\\Mailbox"
   ],
   "mask": "*.log",
   "risk": 2,
   "kind": "report",
   "pro": true
  }
 ],
 "appsVersion": 2,
 "appsDate": "2026-12-25",
 "apps": [
  {
   "id": "microsoft-store",
   "match": [
    "microsoft.windowsstore"
   ],
   "vi": "Microsoft Store",
   "en": "Microsoft Store",
   "level": "keep",
   "why_vi": "Cần để cài, cập nhật ứng dụng – và để cài lại ứng dụng đã gỡ.",
   "why_en": "Needed to install and update apps – and to reinstall removed apps."
  },
  {
   "id": "store-purchase-app",
   "match": [
    "microsoft.storepurchaseapp"
   ],
   "vi": "Store Purchase App",
   "en": "Store Purchase App",
   "level": "keep",
   "why_vi": "Thành phần của Windows – gỡ có thể làm hỏng tính năng khác.",
   "why_en": "Part of Windows – removing it can break other features."
  },
  {
   "id": "app-installer-winget",
   "match": [
    "microsoft.desktopappinstaller"
   ],
   "vi": "Trình cài ứng dụng (App Installer, winget)",
   "en": "App Installer (winget)",
   "level": "keep",
   "why_vi": "Chứa winget – thẻ Phần mềm › Cập nhật và việc cài .msix cần tới.",
   "why_en": "Contains winget – needed by Software › Updates and for installing .msix files."
  },
  {
   "id": "windows-security",
   "match": [
    "microsoft.sechealthui"
   ],
   "vi": "Bảo mật Windows",
   "en": "Windows Security",
   "level": "keep",
   "why_vi": "Giao diện của Microsoft Defender – không gỡ.",
   "why_en": "The Microsoft Defender interface – do not remove."
  },
  {
   "id": "xbox-identity-provider",
   "match": [
    "microsoft.xboxidentityprovider"
   ],
   "vi": "Xbox Identity Provider",
   "en": "Xbox Identity Provider",
   "level": "keep",
   "why_vi": "Đăng nhập Xbox cho game Microsoft Store / Game Pass – gỡ làm các game đó không chạy.",
   "why_en": "Xbox sign-in for Microsoft Store / Game Pass games – removing it stops those games from running."
  },
  {
   "id": "gaming-services",
   "match": [
    "microsoft.gamingservices"
   ],
   "vi": "Gaming Services",
   "en": "Gaming Services",
   "level": "keep",
   "why_vi": "Đăng nhập Xbox cho game Microsoft Store / Game Pass – gỡ làm các game đó không chạy.",
   "why_en": "Xbox sign-in for Microsoft Store / Game Pass games – removing it stops those games from running."
  },
  {
   "id": "image-video-codec",
   "match": [
    "microsoft.*extension*"
   ],
   "vi": "Bộ giải mã ảnh / video",
   "en": "Image / video codec",
   "level": "keep",
   "why_vi": "Bộ giải mã ảnh / video (HEIF, HEVC, WebP, AV1…) – gỡ thì Ảnh, trình phát, trình duyệt không mở được loại tệp đó.",
   "why_en": "Image / video codec (HEIF, HEVC, WebP, AV1…) – without it Photos, players and browsers can't open those files."
  },
  {
   "id": "winget-source",
   "match": [
    "microsoft.winget.source"
   ],
   "vi": "winget source",
   "en": "winget source",
   "level": "keep",
   "why_vi": "Thành phần của Windows – gỡ có thể làm hỏng tính năng khác.",
   "why_en": "Part of Windows – removing it can break other features."
  },
  {
   "id": "windows-language-pack",
   "match": [
    "microsoft.languageexperiencepack*"
   ],
   "vi": "Gói ngôn ngữ Windows",
   "en": "Windows language pack",
   "level": "keep",
   "why_vi": "Ngôn ngữ hiển thị của Windows – gỡ thì mất ngôn ngữ đó.",
   "why_en": "Windows display language – removing it removes that language."
  },
  {
   "id": "microsoft-edge",
   "match": [
    "microsoft.microsoftedge*"
   ],
   "vi": "Microsoft Edge",
   "en": "Microsoft Edge",
   "level": "keep",
   "why_vi": "Trình duyệt mặc định và là thành phần của Windows – Microsoft chỉ cho gỡ ở khu vực châu Âu (EEA). Không dùng thì đặt trình duyệt khác làm mặc định, tắt Tăng tốc khởi động & chạy nền, dọn bộ nhớ đệm; không dùng script gỡ ép (hỏng WebView2, cập nhật).",
   "why_en": "Default browser and part of Windows – Microsoft only allows removal in the EEA. If unused, set another default browser, turn off Startup boost & background running, clear its cache; avoid forced-removal scripts (they break WebView2 and updates)."
  },
  {
   "id": "windows-app-runtime",
   "match": [
    "microsoft.windowsappruntime*"
   ],
   "vi": "Windows App Runtime",
   "en": "Windows App Runtime",
   "level": "keep",
   "why_vi": "Thành phần của Windows – gỡ có thể làm hỏng tính năng khác.",
   "why_en": "Part of Windows – removing it can break other features."
  },
  {
   "id": "application-compatibility-enhancements",
   "match": [
    "microsoft.applicationcompatibilityenhancements"
   ],
   "vi": "Application Compatibility Enhancements",
   "en": "Application Compatibility Enhancements",
   "level": "keep",
   "why_vi": "Thành phần của Windows – gỡ có thể làm hỏng tính năng khác.",
   "why_en": "Part of Windows – removing it can break other features."
  },
  {
   "id": "windows-subsystem-for-linux",
   "match": [
    "microsoftcorporationii.windowssubsystemforlinux"
   ],
   "vi": "Windows Subsystem for Linux",
   "en": "Windows Subsystem for Linux",
   "level": "keep",
   "why_vi": "Chạy Linux trong Windows – gỡ thì mất các bản Linux đã cài trong đó.",
   "why_en": "Runs Linux inside Windows – removing it loses the Linux distributions installed in it."
  },
  {
   "id": "realtek-audio-console",
   "match": [
    "realtek*",
    "*realtekaudio*"
   ],
   "vi": "Bảng điều khiển âm thanh Realtek",
   "en": "Realtek Audio Console",
   "level": "keep",
   "why_vi": "Bảng điều khiển đi kèm driver (âm thanh, đồ hoạ, bàn di chuột) – gỡ có thể mất tuỳ chỉnh âm thanh / màn hình.",
   "why_en": "Control panel that comes with a driver (audio, graphics, touchpad) – removing it may lose audio / display settings."
  },
  {
   "id": "dolby-audio",
   "match": [
    "dolbylaboratories.*"
   ],
   "vi": "Dolby Audio",
   "en": "Dolby Audio",
   "level": "keep",
   "why_vi": "Bảng điều khiển đi kèm driver (âm thanh, đồ hoạ, bàn di chuột) – gỡ có thể mất tuỳ chỉnh âm thanh / màn hình.",
   "why_en": "Control panel that comes with a driver (audio, graphics, touchpad) – removing it may lose audio / display settings."
  },
  {
   "id": "waves-maxxaudio",
   "match": [
    "*wavesaudio*"
   ],
   "vi": "Waves MaxxAudio",
   "en": "Waves MaxxAudio",
   "level": "keep",
   "why_vi": "Bảng điều khiển đi kèm driver (âm thanh, đồ hoạ, bàn di chuột) – gỡ có thể mất tuỳ chỉnh âm thanh / màn hình.",
   "why_en": "Control panel that comes with a driver (audio, graphics, touchpad) – removing it may lose audio / display settings."
  },
  {
   "id": "nvidia-control-panel",
   "match": [
    "nvidiacorp.*"
   ],
   "vi": "NVIDIA Control Panel",
   "en": "NVIDIA Control Panel",
   "level": "keep",
   "why_vi": "Bảng điều khiển đi kèm driver (âm thanh, đồ hoạ, bàn di chuột) – gỡ có thể mất tuỳ chỉnh âm thanh / màn hình.",
   "why_en": "Control panel that comes with a driver (audio, graphics, touchpad) – removing it may lose audio / display settings."
  },
  {
   "id": "intel-graphics-command-center",
   "match": [
    "appup.intelgraphicsexperience"
   ],
   "vi": "Intel Graphics Command Center",
   "en": "Intel Graphics Command Center",
   "level": "keep",
   "why_vi": "Bảng điều khiển đi kèm driver (âm thanh, đồ hoạ, bàn di chuột) – gỡ có thể mất tuỳ chỉnh âm thanh / màn hình.",
   "why_en": "Control panel that comes with a driver (audio, graphics, touchpad) – removing it may lose audio / display settings."
  },
  {
   "id": "intel-tool",
   "match": [
    "appup.intel*"
   ],
   "vi": "Công cụ Intel",
   "en": "Intel tool",
   "level": "keep",
   "why_vi": "Bảng điều khiển đi kèm driver (âm thanh, đồ hoạ, bàn di chuột) – gỡ có thể mất tuỳ chỉnh âm thanh / màn hình.",
   "why_en": "Control panel that comes with a driver (audio, graphics, touchpad) – removing it may lose audio / display settings."
  },
  {
   "id": "amd-radeon-software",
   "match": [
    "advancedmicrodevicesinc*"
   ],
   "vi": "AMD Radeon Software",
   "en": "AMD Radeon Software",
   "level": "keep",
   "why_vi": "Bảng điều khiển đi kèm driver (âm thanh, đồ hoạ, bàn di chuột) – gỡ có thể mất tuỳ chỉnh âm thanh / màn hình.",
   "why_en": "Control panel that comes with a driver (audio, graphics, touchpad) – removing it may lose audio / display settings."
  },
  {
   "id": "synaptics-touchpad",
   "match": [
    "*synaptics*"
   ],
   "vi": "Bàn di chuột Synaptics",
   "en": "Synaptics touchpad",
   "level": "keep",
   "why_vi": "Bảng điều khiển đi kèm driver (âm thanh, đồ hoạ, bàn di chuột) – gỡ có thể mất tuỳ chỉnh âm thanh / màn hình.",
   "why_en": "Control panel that comes with a driver (audio, graphics, touchpad) – removing it may lose audio / display settings."
  },
  {
   "id": "elan-touchpad",
   "match": [
    "*elantech*"
   ],
   "vi": "Bàn di chuột ELAN",
   "en": "ELAN touchpad",
   "level": "keep",
   "why_vi": "Bảng điều khiển đi kèm driver (âm thanh, đồ hoạ, bàn di chuột) – gỡ có thể mất tuỳ chỉnh âm thanh / màn hình.",
   "why_en": "Control panel that comes with a driver (audio, graphics, touchpad) – removing it may lose audio / display settings."
  },
  {
   "id": "clipchamp",
   "match": [
    "clipchamp.clipchamp"
   ],
   "vi": "Clipchamp",
   "en": "Clipchamp",
   "level": "remove",
   "why_vi": "Trình dựng video cài sẵn – dùng trình dựng khác thì gỡ được.",
   "why_en": "Preinstalled video editor – removable if you use another editor."
  },
  {
   "id": "microsoft-news",
   "match": [
    "microsoft.bingnews"
   ],
   "vi": "Microsoft News",
   "en": "Microsoft News",
   "level": "remove",
   "why_vi": "Lấy tin từ Internet, hay chạy nền và hiện thông báo – xem trên trình duyệt cũng được.",
   "why_en": "Pulls content from the Internet, often runs in the background and shows notifications – a browser works just as well."
  },
  {
   "id": "msn-weather",
   "match": [
    "microsoft.bingweather"
   ],
   "vi": "MSN Weather",
   "en": "MSN Weather",
   "level": "remove",
   "why_vi": "Lấy tin từ Internet, hay chạy nền và hiện thông báo – xem trên trình duyệt cũng được.",
   "why_en": "Pulls content from the Internet, often runs in the background and shows notifications – a browser works just as well."
  },
  {
   "id": "msn-money",
   "match": [
    "microsoft.bingfinance"
   ],
   "vi": "MSN Money",
   "en": "MSN Money",
   "level": "remove",
   "why_vi": "Lấy tin từ Internet, hay chạy nền và hiện thông báo – xem trên trình duyệt cũng được.",
   "why_en": "Pulls content from the Internet, often runs in the background and shows notifications – a browser works just as well."
  },
  {
   "id": "msn-sports",
   "match": [
    "microsoft.bingsports"
   ],
   "vi": "MSN Sports",
   "en": "MSN Sports",
   "level": "remove",
   "why_vi": "Lấy tin từ Internet, hay chạy nền và hiện thông báo – xem trên trình duyệt cũng được.",
   "why_en": "Pulls content from the Internet, often runs in the background and shows notifications – a browser works just as well."
  },
  {
   "id": "bing-search",
   "match": [
    "microsoft.bingsearch"
   ],
   "vi": "Bing Search",
   "en": "Bing Search",
   "level": "remove",
   "why_vi": "Lấy tin từ Internet, hay chạy nền và hiện thông báo – xem trên trình duyệt cũng được.",
   "why_en": "Pulls content from the Internet, often runs in the background and shows notifications – a browser works just as well."
  },
  {
   "id": "microsoft-solitaire-collection",
   "match": [
    "microsoft.microsoftsolitairecollection"
   ],
   "vi": "Microsoft Solitaire Collection",
   "en": "Microsoft Solitaire Collection",
   "level": "remove",
   "why_vi": "Trò chơi bài cài sẵn, có quảng cáo.",
   "why_en": "Preinstalled card games with ads."
  },
  {
   "id": "tips",
   "match": [
    "microsoft.getstarted"
   ],
   "vi": "Tips",
   "en": "Tips",
   "level": "remove",
   "why_vi": "Giới thiệu tính năng Windows – gỡ không ảnh hưởng gì.",
   "why_en": "Introduces Windows features – removing it has no side effects."
  },
  {
   "id": "get-help",
   "match": [
    "microsoft.gethelp"
   ],
   "vi": "Get Help",
   "en": "Get Help",
   "level": "remove",
   "why_vi": "Hỏi đáp hỗ trợ của Microsoft – xem trên web cũng được.",
   "why_en": "Microsoft support Q&A – the website works just as well."
  },
  {
   "id": "feedback-hub",
   "match": [
    "microsoft.windowsfeedbackhub"
   ],
   "vi": "Feedback Hub",
   "en": "Feedback Hub",
   "level": "remove",
   "why_vi": "Gửi góp ý cho Microsoft – người dùng thường không cần.",
   "why_en": "Sends feedback to Microsoft – most people don't need it."
  },
  {
   "id": "microsoft-teams-personal",
   "match": [
    "microsoftteams"
   ],
   "vi": "Microsoft Teams (cá nhân)",
   "en": "Microsoft Teams (personal)",
   "level": "remove",
   "why_vi": "Teams bản cá nhân đi kèm Windows 11 – không phải Teams cơ quan / trường học.",
   "why_en": "The personal Teams that ships with Windows 11 – not Teams for work / school."
  },
  {
   "id": "microsoft-365-launcher",
   "match": [
    "microsoft.microsoftofficehub"
   ],
   "vi": "Microsoft 365 (lối vào)",
   "en": "Microsoft 365 (launcher)",
   "level": "remove",
   "why_vi": "Chỉ là lối vào / quảng cáo Microsoft 365 – không phải Word, Excel đã cài.",
   "why_en": "Just a launcher / ad for Microsoft 365 – not your installed Word or Excel."
  },
  {
   "id": "skype",
   "match": [
    "microsoft.skypeapp"
   ],
   "vi": "Skype",
   "en": "Skype",
   "level": "remove",
   "why_vi": "Microsoft đã ngừng ứng dụng này – gỡ không ảnh hưởng gì.",
   "why_en": "Microsoft has retired this app – removing it has no side effects."
  },
  {
   "id": "cortana",
   "match": [
    "microsoft.549981c3f5f10"
   ],
   "vi": "Cortana",
   "en": "Cortana",
   "level": "remove",
   "why_vi": "Microsoft đã ngừng ứng dụng này – gỡ không ảnh hưởng gì.",
   "why_en": "Microsoft has retired this app – removing it has no side effects."
  },
  {
   "id": "paint-3d",
   "match": [
    "microsoft.mspaint"
   ],
   "vi": "Paint 3D",
   "en": "Paint 3D",
   "level": "remove",
   "why_vi": "Microsoft đã ngừng ứng dụng này – gỡ không ảnh hưởng gì.",
   "why_en": "Microsoft has retired this app – removing it has no side effects."
  },
  {
   "id": "3d-viewer",
   "match": [
    "microsoft.microsoft3dviewer"
   ],
   "vi": "3D Viewer",
   "en": "3D Viewer",
   "level": "remove",
   "why_vi": "Microsoft đã ngừng ứng dụng này – gỡ không ảnh hưởng gì.",
   "why_en": "Microsoft has retired this app – removing it has no side effects."
  },
  {
   "id": "print-3d",
   "match": [
    "microsoft.print3d"
   ],
   "vi": "Print 3D",
   "en": "Print 3D",
   "level": "remove",
   "why_vi": "Microsoft đã ngừng ứng dụng này – gỡ không ảnh hưởng gì.",
   "why_en": "Microsoft has retired this app – removing it has no side effects."
  },
  {
   "id": "3d-builder",
   "match": [
    "microsoft.3dbuilder"
   ],
   "vi": "3D Builder",
   "en": "3D Builder",
   "level": "remove",
   "why_vi": "Microsoft đã ngừng ứng dụng này – gỡ không ảnh hưởng gì.",
   "why_en": "Microsoft has retired this app – removing it has no side effects."
  },
  {
   "id": "mixed-reality-portal",
   "match": [
    "microsoft.mixedreality.portal"
   ],
   "vi": "Mixed Reality Portal",
   "en": "Mixed Reality Portal",
   "level": "remove",
   "why_vi": "Microsoft đã ngừng ứng dụng này – gỡ không ảnh hưởng gì.",
   "why_en": "Microsoft has retired this app – removing it has no side effects."
  },
  {
   "id": "dev-home",
   "match": [
    "microsoft.windows.devhome"
   ],
   "vi": "Dev Home",
   "en": "Dev Home",
   "level": "remove",
   "why_vi": "Microsoft đã ngừng ứng dụng này – gỡ không ảnh hưởng gì.",
   "why_en": "Microsoft has retired this app – removing it has no side effects."
  },
  {
   "id": "messaging",
   "match": [
    "microsoft.messaging"
   ],
   "vi": "Messaging",
   "en": "Messaging",
   "level": "remove",
   "why_vi": "Microsoft đã ngừng ứng dụng này – gỡ không ảnh hưởng gì.",
   "why_en": "Microsoft has retired this app – removing it has no side effects."
  },
  {
   "id": "mobile-plans",
   "match": [
    "microsoft.oneconnect"
   ],
   "vi": "Mobile Plans",
   "en": "Mobile Plans",
   "level": "remove",
   "why_vi": "Mua gói dữ liệu di động – máy không có SIM thì không cần.",
   "why_en": "Buys mobile data plans – not needed on PCs without a SIM."
  },
  {
   "id": "people",
   "match": [
    "microsoft.people"
   ],
   "vi": "People",
   "en": "People",
   "level": "remove",
   "why_vi": "Danh bạ đồng bộ tài khoản Microsoft – gỡ không mất danh bạ.",
   "why_en": "Contacts synced with your Microsoft account – removing it doesn't lose contacts."
  },
  {
   "id": "maps",
   "match": [
    "microsoft.windowsmaps"
   ],
   "vi": "Maps",
   "en": "Maps",
   "level": "remove",
   "why_vi": "Bản đồ ngoại tuyến – dùng bản đồ trên web thì gỡ được.",
   "why_en": "Offline maps – removable if you use web maps."
  },
  {
   "id": "movies-tv",
   "match": [
    "microsoft.zunevideo"
   ],
   "vi": "Movies & TV",
   "en": "Movies & TV",
   "level": "remove",
   "why_vi": "Trình xem phim cũ – Windows có Media Player thay thế.",
   "why_en": "Old video player – Windows has Media Player instead."
  },
  {
   "id": "power-automate",
   "match": [
    "microsoft.powerautomatedesktop"
   ],
   "vi": "Power Automate",
   "en": "Power Automate",
   "level": "remove",
   "why_vi": "Tự động hoá thao tác – không dùng thì gỡ được.",
   "why_en": "Task automation – removable if you don't use it."
  },
  {
   "id": "candy-crush",
   "match": [
    "king.com.*",
    "*candycrush*"
   ],
   "vi": "Candy Crush / King",
   "en": "Candy Crush / King",
   "level": "remove",
   "why_vi": "Ứng dụng quảng cáo cài sẵn theo máy – gỡ nếu không dùng; muốn dùng lại thì cài từ Microsoft Store.",
   "why_en": "Promotional app preinstalled on the PC – remove it if you don't use it; reinstall from Microsoft Store if needed."
  },
  {
   "id": "disney",
   "match": [
    "*.disney*"
   ],
   "vi": "Disney+",
   "en": "Disney+",
   "level": "remove",
   "why_vi": "Ứng dụng quảng cáo cài sẵn theo máy – gỡ nếu không dùng; muốn dùng lại thì cài từ Microsoft Store.",
   "why_en": "Promotional app preinstalled on the PC – remove it if you don't use it; reinstall from Microsoft Store if needed."
  },
  {
   "id": "prime-video",
   "match": [
    "amazonvideo.primevideo"
   ],
   "vi": "Prime Video",
   "en": "Prime Video",
   "level": "remove",
   "why_vi": "Ứng dụng quảng cáo cài sẵn theo máy – gỡ nếu không dùng; muốn dùng lại thì cài từ Microsoft Store.",
   "why_en": "Promotional app preinstalled on the PC – remove it if you don't use it; reinstall from Microsoft Store if needed."
  },
  {
   "id": "photoshop-express",
   "match": [
    "*.adobephotoshopexpress"
   ],
   "vi": "Photoshop Express",
   "en": "Photoshop Express",
   "level": "remove",
   "why_vi": "Ứng dụng quảng cáo cài sẵn theo máy – gỡ nếu không dùng; muốn dùng lại thì cài từ Microsoft Store.",
   "why_en": "Promotional app preinstalled on the PC – remove it if you don't use it; reinstall from Microsoft Store if needed."
  },
  {
   "id": "picsart",
   "match": [
    "*.picsart*"
   ],
   "vi": "Picsart",
   "en": "Picsart",
   "level": "remove",
   "why_vi": "Ứng dụng quảng cáo cài sẵn theo máy – gỡ nếu không dùng; muốn dùng lại thì cài từ Microsoft Store.",
   "why_en": "Promotional app preinstalled on the PC – remove it if you don't use it; reinstall from Microsoft Store if needed."
  },
  {
   "id": "hulu",
   "match": [
    "*hulu*"
   ],
   "vi": "Hulu",
   "en": "Hulu",
   "level": "remove",
   "why_vi": "Ứng dụng quảng cáo cài sẵn theo máy – gỡ nếu không dùng; muốn dùng lại thì cài từ Microsoft Store.",
   "why_en": "Promotional app preinstalled on the PC – remove it if you don't use it; reinstall from Microsoft Store if needed."
  },
  {
   "id": "mcafee",
   "match": [
    "*mcafee*"
   ],
   "vi": "McAfee",
   "en": "McAfee",
   "level": "remove",
   "why_vi": "Bản dùng thử cài sẵn theo máy. Windows đã có Bảo mật Windows (Microsoft Defender); chỉ nên dùng một phần mềm diệt virus. Bản đầy đủ gỡ ở Phần mềm › Đã cài đặt.",
   "why_en": "Trial preinstalled on the PC. Windows already has Windows Security (Microsoft Defender); use only one antivirus. The full version is removed in Software › Installed."
  },
  {
   "id": "norton",
   "match": [
    "*norton*"
   ],
   "vi": "Norton",
   "en": "Norton",
   "level": "remove",
   "why_vi": "Bản dùng thử cài sẵn theo máy. Windows đã có Bảo mật Windows (Microsoft Defender); chỉ nên dùng một phần mềm diệt virus. Bản đầy đủ gỡ ở Phần mềm › Đã cài đặt.",
   "why_en": "Trial preinstalled on the PC. Windows already has Windows Security (Microsoft Defender); use only one antivirus. The full version is removed in Software › Installed."
  },
  {
   "id": "microsoft-teams-new",
   "match": [
    "mstteams"
   ],
   "vi": "Microsoft Teams (mới)",
   "en": "Microsoft Teams (new)",
   "level": "consider",
   "why_vi": "Có thể đang dùng cho cơ quan / trường học – hỏi người quản trị trước khi gỡ.",
   "why_en": "May be in use for work / school – ask your administrator before removing it."
  },
  {
   "id": "xbox",
   "match": [
    "microsoft.gamingapp"
   ],
   "vi": "Xbox",
   "en": "Xbox",
   "level": "consider",
   "why_vi": "Cần cho game từ Microsoft Store / Game Pass và ghi hình màn hình (Win+G). Không chơi game thì gỡ được.",
   "why_en": "Needed for Microsoft Store / Game Pass games and screen recording (Win+G). Removable if you don't play games."
  },
  {
   "id": "xbox-game-bar",
   "match": [
    "microsoft.xboxgamingoverlay"
   ],
   "vi": "Xbox Game Bar",
   "en": "Xbox Game Bar",
   "level": "consider",
   "why_vi": "Cần cho game từ Microsoft Store / Game Pass và ghi hình màn hình (Win+G). Không chơi game thì gỡ được.",
   "why_en": "Needed for Microsoft Store / Game Pass games and screen recording (Win+G). Removable if you don't play games."
  },
  {
   "id": "xbox-component",
   "match": [
    "microsoft.xbox*"
   ],
   "vi": "Xbox (thành phần)",
   "en": "Xbox (component)",
   "level": "consider",
   "why_vi": "Cần cho game từ Microsoft Store / Game Pass và ghi hình màn hình (Win+G). Không chơi game thì gỡ được.",
   "why_en": "Needed for Microsoft Store / Game Pass games and screen recording (Win+G). Removable if you don't play games."
  },
  {
   "id": "copilot",
   "match": [
    "microsoft.copilot",
    "microsoft.windows.ai.copilot*"
   ],
   "vi": "Copilot",
   "en": "Copilot",
   "level": "consider",
   "why_vi": "Trợ lý AI của Microsoft – không dùng thì gỡ được (cài lại từ Store). Phím Copilot sẽ không mở gì – đổi chức năng phím ở Cài đặt › Cá nhân hoá › Nhập liệu văn bản. Copilot trong Edge tắt riêng trong cài đặt Edge.",
   "why_en": "Microsoft's AI assistant – removable if unused (reinstall from the Store). The Copilot key will open nothing – remap it in Settings › Personalization › Text input. Copilot in Edge is turned off separately in Edge settings."
  },
  {
   "id": "m365-copilot",
   "match": [
    "microsoft.microsoftofficehub"
   ],
   "vi": "Microsoft 365 Copilot (ứng dụng Office)",
   "en": "Microsoft 365 Copilot (Office app)",
   "level": "consider",
   "why_vi": "Ứng dụng trung tâm Office / Microsoft 365 Copilot cài sẵn – chỉ là lối vào web, gỡ không ảnh hưởng Word / Excel đã cài. Cần thì cài lại từ Store.",
   "why_en": "Preinstalled Office hub / Microsoft 365 Copilot app – just a web launcher; removing it does not affect installed Word / Excel. Reinstall from the Store if needed."
  },
  {
   "id": "outlook-new",
   "match": [
    "microsoft.outlookforwindows"
   ],
   "vi": "Outlook (mới)",
   "en": "Outlook (new)",
   "level": "consider",
   "why_vi": "Thư lưu trên máy chủ, gỡ không mất thư – nhưng nếu đây là ứng dụng thư bạn đang dùng thì giữ.",
   "why_en": "Mail is stored on the server, so removing it loses no mail – but keep it if it's the mail app you use."
  },
  {
   "id": "mail-calendar-old",
   "match": [
    "microsoft.windowscommunicationsapps"
   ],
   "vi": "Thư & Lịch (cũ)",
   "en": "Mail & Calendar (old)",
   "level": "consider",
   "why_vi": "Microsoft đã ngừng – nếu còn dùng để đọc thư thì chuyển sang Outlook trước khi gỡ.",
   "why_en": "Retired by Microsoft – if you still read mail with it, switch to Outlook before removing it."
  },
  {
   "id": "phone-link",
   "match": [
    "microsoft.yourphone"
   ],
   "vi": "Phone Link",
   "en": "Phone Link",
   "level": "consider",
   "why_vi": "Nối điện thoại để nhắn tin, xem ảnh trên máy tính – không dùng thì gỡ được.",
   "why_en": "Connects your phone to text and see photos on the PC – removable if you don't use it."
  },
  {
   "id": "microsoft-to-do",
   "match": [
    "microsoft.todos"
   ],
   "vi": "Microsoft To Do",
   "en": "Microsoft To Do",
   "level": "consider",
   "why_vi": "Việc cần làm lưu trên tài khoản Microsoft – gỡ không mất dữ liệu.",
   "why_en": "Tasks are stored in your Microsoft account – removing it loses no data."
  },
  {
   "id": "sticky-notes",
   "match": [
    "microsoft.microsoftstickynotes"
   ],
   "vi": "Sticky Notes",
   "en": "Sticky Notes",
   "level": "consider",
   "why_vi": "Ghi chú đồng bộ tài khoản Microsoft – kiểm tra đã đồng bộ trước khi gỡ.",
   "why_en": "Notes synced with your Microsoft account – check they are synced before removing it."
  },
  {
   "id": "onedrive",
   "match": [
    "microsoft.onedrivesync"
   ],
   "vi": "OneDrive",
   "en": "OneDrive",
   "level": "consider",
   "why_vi": "Gỡ thì tệp không còn đồng bộ lên đám mây – tệp \"chỉ trên mạng\" phải tải về máy trước.",
   "why_en": "Removing it stops syncing files to the cloud – download \"online-only\" files first."
  },
  {
   "id": "widgets",
   "match": [
    "microsoftwindows.client.webexperience"
   ],
   "vi": "Widgets",
   "en": "Widgets",
   "level": "consider",
   "why_vi": "Bảng tin tức, thời tiết (Win+W), chạy nền – gỡ thì nút Tiện ích trên thanh tác vụ không còn.",
   "why_en": "News and weather board (Win+W) that runs in the background – removing it removes the Widgets button from the taskbar."
  },
  {
   "id": "media-player",
   "match": [
    "microsoft.zunemusic"
   ],
   "vi": "Media Player",
   "en": "Media Player",
   "level": "consider",
   "why_vi": "Trình phát nhạc / video mặc định – gỡ thì cần trình phát khác (VD VLC).",
   "why_en": "Default music / video player – you'll need another player (e.g. VLC)."
  },
  {
   "id": "photos",
   "match": [
    "microsoft.windows.photos"
   ],
   "vi": "Photos",
   "en": "Photos",
   "level": "consider",
   "why_vi": "Trình xem ảnh mặc định – gỡ thì cần trình xem ảnh khác.",
   "why_en": "Default photo viewer – you'll need another viewer."
  },
  {
   "id": "camera",
   "match": [
    "microsoft.windowscamera"
   ],
   "vi": "Camera",
   "en": "Camera",
   "level": "consider",
   "why_vi": "Công cụ nhỏ của Windows, chiếm ít chỗ – chỉ gỡ nếu chắc chắn không dùng.",
   "why_en": "Small Windows tool that takes little space – only remove it if you're sure you don't use it."
  },
  {
   "id": "clock",
   "match": [
    "microsoft.windowsalarms"
   ],
   "vi": "Clock",
   "en": "Clock",
   "level": "consider",
   "why_vi": "Công cụ nhỏ của Windows, chiếm ít chỗ – chỉ gỡ nếu chắc chắn không dùng.",
   "why_en": "Small Windows tool that takes little space – only remove it if you're sure you don't use it."
  },
  {
   "id": "sound-recorder",
   "match": [
    "microsoft.windowssoundrecorder"
   ],
   "vi": "Sound Recorder",
   "en": "Sound Recorder",
   "level": "consider",
   "why_vi": "Công cụ nhỏ của Windows, chiếm ít chỗ – chỉ gỡ nếu chắc chắn không dùng.",
   "why_en": "Small Windows tool that takes little space – only remove it if you're sure you don't use it."
  },
  {
   "id": "calculator",
   "match": [
    "microsoft.windowscalculator"
   ],
   "vi": "Calculator",
   "en": "Calculator",
   "level": "consider",
   "why_vi": "Công cụ nhỏ của Windows, chiếm ít chỗ – chỉ gỡ nếu chắc chắn không dùng.",
   "why_en": "Small Windows tool that takes little space – only remove it if you're sure you don't use it."
  },
  {
   "id": "notepad",
   "match": [
    "microsoft.windowsnotepad"
   ],
   "vi": "Notepad",
   "en": "Notepad",
   "level": "consider",
   "why_vi": "Công cụ nhỏ của Windows, chiếm ít chỗ – chỉ gỡ nếu chắc chắn không dùng.",
   "why_en": "Small Windows tool that takes little space – only remove it if you're sure you don't use it."
  },
  {
   "id": "paint",
   "match": [
    "microsoft.paint"
   ],
   "vi": "Paint",
   "en": "Paint",
   "level": "consider",
   "why_vi": "Công cụ nhỏ của Windows, chiếm ít chỗ – chỉ gỡ nếu chắc chắn không dùng.",
   "why_en": "Small Windows tool that takes little space – only remove it if you're sure you don't use it."
  },
  {
   "id": "snipping-tool",
   "match": [
    "microsoft.screensketch"
   ],
   "vi": "Snipping Tool",
   "en": "Snipping Tool",
   "level": "consider",
   "why_vi": "Công cụ nhỏ của Windows, chiếm ít chỗ – chỉ gỡ nếu chắc chắn không dùng.",
   "why_en": "Small Windows tool that takes little space – only remove it if you're sure you don't use it."
  },
  {
   "id": "terminal",
   "match": [
    "microsoft.windowsterminal"
   ],
   "vi": "Terminal",
   "en": "Terminal",
   "level": "consider",
   "why_vi": "Công cụ nhỏ của Windows, chiếm ít chỗ – chỉ gỡ nếu chắc chắn không dùng.",
   "why_en": "Small Windows tool that takes little space – only remove it if you're sure you don't use it."
  },
  {
   "id": "quick-assist",
   "match": [
    "microsoftcorporationii.quickassist"
   ],
   "vi": "Quick Assist",
   "en": "Quick Assist",
   "level": "consider",
   "why_vi": "Để người khác hỗ trợ từ xa – nên giữ nếu có người hay giúp bạn sửa máy.",
   "why_en": "Lets someone help you remotely – keep it if someone often fixes your PC."
  },
  {
   "id": "microsoft-family",
   "match": [
    "microsoftcorporationii.microsoftfamily"
   ],
   "vi": "Microsoft Family",
   "en": "Microsoft Family",
   "level": "consider",
   "why_vi": "Quản lý thời gian dùng máy của trẻ – giữ nếu gia đình đang dùng.",
   "why_en": "Manages children's screen time – keep it if your family uses it."
  },
  {
   "id": "spotify",
   "match": [
    "spotifyab.spotifymusic"
   ],
   "vi": "Spotify",
   "en": "Spotify",
   "level": "consider",
   "why_vi": "Có thể được cài sẵn để quảng cáo, cũng có thể bạn tự cài – gỡ thì mất đăng nhập và tệp tải về trong ứng dụng.",
   "why_en": "May be a preinstalled promo or something you installed yourself – removing it signs you out and deletes files downloaded inside the app."
  },
  {
   "id": "netflix",
   "match": [
    "4df9e0f8.netflix"
   ],
   "vi": "Netflix",
   "en": "Netflix",
   "level": "consider",
   "why_vi": "Có thể được cài sẵn để quảng cáo, cũng có thể bạn tự cài – gỡ thì mất đăng nhập và tệp tải về trong ứng dụng.",
   "why_en": "May be a preinstalled promo or something you installed yourself – removing it signs you out and deletes files downloaded inside the app."
  },
  {
   "id": "tiktok",
   "match": [
    "*tiktok*"
   ],
   "vi": "TikTok",
   "en": "TikTok",
   "level": "consider",
   "why_vi": "Có thể được cài sẵn để quảng cáo, cũng có thể bạn tự cài – gỡ thì mất đăng nhập và tệp tải về trong ứng dụng.",
   "why_en": "May be a preinstalled promo or something you installed yourself – removing it signs you out and deletes files downloaded inside the app."
  },
  {
   "id": "facebook-messenger",
   "match": [
    "facebook.*"
   ],
   "vi": "Facebook / Messenger",
   "en": "Facebook / Messenger",
   "level": "consider",
   "why_vi": "Có thể được cài sẵn để quảng cáo, cũng có thể bạn tự cài – gỡ thì mất đăng nhập và tệp tải về trong ứng dụng.",
   "why_en": "May be a preinstalled promo or something you installed yourself – removing it signs you out and deletes files downloaded inside the app."
  },
  {
   "id": "instagram",
   "match": [
    "*instagram*"
   ],
   "vi": "Instagram",
   "en": "Instagram",
   "level": "consider",
   "why_vi": "Có thể được cài sẵn để quảng cáo, cũng có thể bạn tự cài – gỡ thì mất đăng nhập và tệp tải về trong ứng dụng.",
   "why_en": "May be a preinstalled promo or something you installed yourself – removing it signs you out and deletes files downloaded inside the app."
  },
  {
   "id": "whatsapp",
   "match": [
    "*whatsapp*"
   ],
   "vi": "WhatsApp",
   "en": "WhatsApp",
   "level": "consider",
   "why_vi": "Có thể được cài sẵn để quảng cáo, cũng có thể bạn tự cài – gỡ thì mất đăng nhập và tệp tải về trong ứng dụng.",
   "why_en": "May be a preinstalled promo or something you installed yourself – removing it signs you out and deletes files downloaded inside the app."
  },
  {
   "id": "linkedin",
   "match": [
    "7ee7776c.linkedinforwindows"
   ],
   "vi": "LinkedIn",
   "en": "LinkedIn",
   "level": "consider",
   "why_vi": "Có thể được cài sẵn để quảng cáo, cũng có thể bạn tự cài – gỡ thì mất đăng nhập và tệp tải về trong ứng dụng.",
   "why_en": "May be a preinstalled promo or something you installed yourself – removing it signs you out and deletes files downloaded inside the app."
  },
  {
   "id": "dell-tool",
   "match": [
    "dellinc.*"
   ],
   "vi": "Công cụ Dell",
   "en": "Dell tool",
   "level": "consider",
   "why_vi": "Công cụ của hãng máy: cập nhật driver / BIOS, chế độ pin, bảo hành – trên laptop nên giữ, trừ khi bạn chắc không dùng.",
   "why_en": "PC maker tool: driver / BIOS updates, battery modes, warranty – keep it on laptops unless you're sure you don't use it."
  },
  {
   "id": "hp-tool",
   "match": [
    "ad2f1837.*"
   ],
   "vi": "Công cụ HP",
   "en": "HP tool",
   "level": "consider",
   "why_vi": "Công cụ của hãng máy: cập nhật driver / BIOS, chế độ pin, bảo hành – trên laptop nên giữ, trừ khi bạn chắc không dùng.",
   "why_en": "PC maker tool: driver / BIOS updates, battery modes, warranty – keep it on laptops unless you're sure you don't use it."
  },
  {
   "id": "lenovo-tool",
   "match": [
    "e046963f.*"
   ],
   "vi": "Công cụ Lenovo",
   "en": "Lenovo tool",
   "level": "consider",
   "why_vi": "Công cụ của hãng máy: cập nhật driver / BIOS, chế độ pin, bảo hành – trên laptop nên giữ, trừ khi bạn chắc không dùng.",
   "why_en": "PC maker tool: driver / BIOS updates, battery modes, warranty – keep it on laptops unless you're sure you don't use it."
  },
  {
   "id": "asus-tool",
   "match": [
    "b9eced6f.*"
   ],
   "vi": "Công cụ ASUS",
   "en": "ASUS tool",
   "level": "consider",
   "why_vi": "Công cụ của hãng máy: cập nhật driver / BIOS, chế độ pin, bảo hành – trên laptop nên giữ, trừ khi bạn chắc không dùng.",
   "why_en": "PC maker tool: driver / BIOS updates, battery modes, warranty – keep it on laptops unless you're sure you don't use it."
  },
  {
   "id": "acer-tool",
   "match": [
    "acerincorporated.*"
   ],
   "vi": "Công cụ Acer",
   "en": "Acer tool",
   "level": "consider",
   "why_vi": "Công cụ của hãng máy: cập nhật driver / BIOS, chế độ pin, bảo hành – trên laptop nên giữ, trừ khi bạn chắc không dùng.",
   "why_en": "PC maker tool: driver / BIOS updates, battery modes, warranty – keep it on laptops unless you're sure you don't use it."
  },
  {
   "id": "msi-tool",
   "match": [
    "*msi.*"
   ],
   "vi": "Công cụ MSI",
   "en": "MSI tool",
   "level": "consider",
   "why_vi": "Công cụ của hãng máy: cập nhật driver / BIOS, chế độ pin, bảo hành – trên laptop nên giữ, trừ khi bạn chắc không dùng.",
   "why_en": "PC maker tool: driver / BIOS updates, battery modes, warranty – keep it on laptops unless you're sure you don't use it."
  },
  {
   "id": "windows-component",
   "match": [
    "microsoft.windows.*",
    "microsoftwindows.*",
    "windows.*",
    "microsoft.aad.*",
    "microsoft.accountscontrol",
    "microsoft.ecapp",
    "microsoft.lockapp",
    "microsoft.creddialoghost",
    "microsoft.asynctextservice",
    "microsoft.bioenrollment",
    "microsoft.win32webviewhost",
    "microsoft.ui.xaml*",
    "microsoft.vclibs*",
    "microsoft.net.*",
    "microsoft.services.store.engagement",
    "ncsiuwpapp"
   ],
   "vi": "Thành phần Windows",
   "en": "Windows component",
   "level": "keep",
   "why_vi": "Thành phần của Windows – gỡ có thể làm hỏng tính năng khác.",
   "why_en": "Part of Windows – removing it can break other features.",
   "generic": true
  }
 ]
};
