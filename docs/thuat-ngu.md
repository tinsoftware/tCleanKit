# Thuật ngữ – tCleanKit

Dùng thống nhất trong giao diện, hướng dẫn, bản dịch (`lang/en.po`). Ưu tiên từ Microsoft / Apple / freedesktop dùng trong sản phẩm
của họ; tránh từ hù doạ ("lỗi", "nguy hiểm", "rác độc hại") khi chỉ là bộ nhớ đệm.

| Tiếng Việt | English | Ghi chú |
|---|---|---|
| dọn rác / dọn dẹp | clean up / clean | không dùng "tối ưu", "tăng tốc" cho việc xoá cache |
| rác | junk | tệp có thể xoá an toàn hoặc tải lại được |
| bộ nhớ đệm | cache | không viết "cache" trong câu tiếng Việt trừ tên thư mục |
| tệp tạm | temporary files | `%TEMP%`, `C:\Windows\Temp` |
| tệp kết xuất khi lỗi | crash dump | |
| quy tắc dọn / bộ quy tắc | cleaning rule / rule set | dữ liệu `data/rules.json` |
| mức an toàn: An toàn · Cân nhắc · Chuyên gia | level: Safe · Review · Expert | |
| quét (chỉ xem) | scan (read-only) | quét không xoá gì |
| cách ly | quarantine | chuyển vào `quarantine/`, hoàn tác được |
| hoàn tác | undo / restore | |
| xả cách ly | purge | xoá hẳn phần đang cách ly |
| xoá hẳn | delete (permanently) | không qua Thùng rác |
| Thùng rác | Recycle Bin (Windows) · Trash (macOS / Linux) | |
| lần dọn · mã lần dọn | run · run id | `yyyymmdd-hhnnss` |
| nhật ký dọn | clean log | CSV từng tệp |
| kho thành phần (WinSxS) | component store | chỉ dọn bằng DISM |
| kho model | model store | Ollama, Hugging Face, LM Studio |
| blob mồ côi | orphaned blob | không model nào trỏ tới |
| tải dở | partial / incomplete download | |
| model trùng · gộp bằng hard link | duplicate models · merge with hard links | |
| liên kết thư mục (junction) | directory junction / directory link | `mklink /J`; Linux / macOS: symlink |
| Dọn tuỳ chọn (thẻ) · Chọn từng mục | Custom clean (tab) · Pick items | bảng quy tắc dọn, tự chọn từng mục – không gọi "Chi tiết" |
| Dữ liệu ứng dụng (thẻ) | App data (tab) | dung lượng dữ liệu, Zalo, bộ nhớ đệm của ứng dụng – khác **Phần mềm** (chương trình đã cài) |
| Phần mềm (thẻ): Đã cài đặt · Ứng dụng cài sẵn · Khởi động cùng máy · Cập nhật | Software: Installed · Preinstalled apps · Startup apps · Updates | như Cài đặt › Ứng dụng của Windows 11 |
| Dung lượng (thẻ) | Storage (tab) | i18n `@tab|Dung lượng` – cột "Dung lượng" vẫn là Size |
| chuyển sang ổ khác · đưa về chỗ cũ | move to another drive · move back | không viết "chuyển nhà", "di dời" |
| cách chính thức (của ứng dụng) | (app's) official way | biến môi trường / cài đặt của chính ứng dụng |
| nén hệ điều hành (Compact OS) | Compact OS | `compact /CompactOS:always` – không viết "xoá" |
| nén thư mục · giải nén | compress folder · uncompress | nén trong suốt của Windows (WOF: XPRESS 4K/8K/16K, LZX) |
| dữ liệu có thể mồ côi | possibly orphaned data | thư mục dữ liệu không khớp phần mềm nào còn cài – chỉ gợi ý |
| thời gian hoạt động | up time | như Trình quản lý tác vụ (Windows tiếng Việt) |
| khởi động lại · tắt máy | restart · shut down | đề xuất **Khởi động lại**, không đề xuất Tắt máy (Khởi động nhanh) |
| đang chờ khởi động lại | restart required / pending restart | cập nhật đang chờ |
| Đang chạy (trang) · kết thúc tác vụ · buộc kết thúc | Running · End task · Force end | như Trình quản lý tác vụ |
| Trình quản lý tác vụ · Giám sát hoạt động | Task Manager · Activity Monitor | tên chính thức của hệ điều hành |
| bảng tạm · lịch sử bảng tạm · đồng bộ giữa các thiết bị | clipboard · clipboard history · sync across devices | như Cài đặt › Hệ thống › Bảng tạm của Windows |
| xoá bảng tạm · đang bị giữ | clear clipboard · held (in use by another app) | không viết "dọn RAM" |
| thu gọn ổ ảo | compact virtual disk | `.vhdx` WSL 2 / Docker Desktop – `diskpart compact vdisk`, không xoá dữ liệu |
| kích thước trên ổ đĩa | size on disk | như Explorer "Size on disk" |
| ứng dụng liên lạc · đa phương tiện · trò chơi | communication apps · media · games | nhóm quy tắc `chat`, `media`, `games` |
| tên gợi nhớ | label | dữ liệu cá nhân – xanh lá |
| danh sách loại trừ | exclusions | dữ liệu cá nhân – xanh lá |
| lịch dọn tự động | scheduled cleaning | Task Scheduler / systemd timer / launchd |
| trình quản lý gói | package manager | winget, apt, Homebrew |
| trợ lý AI · máy chủ MCP | AI assistant · MCP server | |
| mã xác nhận | confirmation code | 6 số, 10 phút, một lần |
| cần quyền quản trị | needs admin rights | Windows "Run as administrator", Linux `sudo` |
| dự án ít dùng | unused projects | AI & Lập trình › trang thứ ba; dự án không sửa hơn 90 ngày |
| thư mục dựng lại được | rebuildable folder | node_modules, .venv, target, build… – tải / dựng lại được |
| tải về dở dang | unfinished downloads | .crdownload, .part |
| bộ cài | installer | .msi, setup.exe, .dmg, .deb |
