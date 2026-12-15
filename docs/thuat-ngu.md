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
| liên kết thư mục (junction) | directory junction | `mklink /J` |
| tên gợi nhớ | label | dữ liệu cá nhân – xanh lá |
| danh sách loại trừ | exclusions | dữ liệu cá nhân – xanh lá |
| lịch dọn tự động | scheduled cleaning | Task Scheduler / systemd timer / launchd |
| trình quản lý gói | package manager | winget, apt, Homebrew |
| trợ lý AI · máy chủ MCP | AI assistant · MCP server | |
| mã xác nhận | confirmation code | 6 số, 10 phút, một lần |
| cần quyền quản trị | needs admin rights | Windows "Run as administrator", Linux `sudo` |
