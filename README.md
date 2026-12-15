# tCleanKit

**Dọn rác máy tính, rác AI & ứng dụng – an toàn, minh bạch.** Bộ công cụ của [tinsoftware](https://tinsoftware.net) –
trang sản phẩm: https://tinsoftware.net/app/tcleankit

- **Màn hình lớn một nút:** QUÉT RÁC → thấy máy bừa bộn cỡ nào → DỌN NGAY → robot hút bụi dọn sạch → SẠCH BONG!
- **Biết rõ từng mục:** xoá gì, ở đâu, mức an toàn (An toàn · Cân nhắc · Chuyên gia), cách tự dọn bằng tay.
- **Hoàn tác được:** mục chưa chắc chắn vào **cách ly** 7 ngày; mỗi lần dọn có nhật ký CSV.
- **Rác AI:** blob mồ côi Ollama, tệp tải dở Hugging Face, cache pip / conda / PyTorch; tìm **model trùng** và gộp bằng hard link.
- **Lập trình:** npm, Yarn, pnpm, Gradle, NuGet, Go, Cargo, JetBrains, Docker, ổ ảo WSL.
- **Zalo PC:** xem dung lượng từng tài khoản, dọn bộ đệm, **chuyển dữ liệu sang ổ khác** (junction) mà Zalo vẫn chạy bình thường.
- **Dung lượng (không xoá gì):** chuyển kho model AI, bản sao lưu iPhone, Android SDK, bộ đệm gói… **sang ổ khác** (liên kết
  thư mục ở chỗ cũ, đưa về được); **nén** thư mục game / chương trình và **Compact OS** bằng nén trong suốt có sẵn của Windows.
- **Phần mềm:** dung lượng cài đặt từng phần mềm + tổng; gỡ cài đặt bằng trình gỡ chính thức rồi tìm tệp còn sót (vào cách ly, registry chỉ báo); kiểm tra & cập nhật qua winget / apt / Homebrew.
- **Hệ thống:** ứng dụng Windows cài sẵn (Clipchamp, Tin tức, Xbox, Copilot, bản dùng thử…) kèm lời khuyên từng mục – Gỡ được · Cân nhắc · Nên giữ; gỡ cho tài khoản hiện tại, cài lại từ Microsoft Store; xem ứng dụng khởi động cùng máy.
- **Máy chủ Windows / RDS** (Pro), **lịch dọn tự động** (Pro), **bản dòng lệnh**, **máy chủ MCP** cho trợ lý AI (dọn qua 2 bước xác nhận).
- Không dọn registry, không thủ thuật hù doạ, không gửi dữ liệu về tinsoftware.

Chạy trên Windows 10/11, Windows Server 2016+, Linux, macOS. Tải bản Windows portable:
https://github.com/tinsoftware/tCleanKit-releases/releases/latest

Hướng dẫn: [Tiếng Việt](docs/huong-dan-su-dung.md) · [English](docs/user-guide.md) · [Dòng lệnh](docs/huong-dan-dong-lenh.md) ·
[Cẩm nang tự dọn](docs/tra-cuu.md)

---

**Safe, transparent junk cleaner for PCs, AI and apps.** One big button: scan, see the mess, clean, spotless. Every item explains
what it deletes, where, how risky it is and how to do it by hand; uncertain items go to quarantine so you can undo. AI model stores
(Ollama, Hugging Face, LM Studio) with duplicate detection, developer caches, Zalo PC, moving large app data to another drive,
Windows folder compression and Compact OS, outdated software, Windows Server, command line
and an MCP server for AI assistants. No registry cleaning, no scare tactics, nothing sent home. [User guide](docs/user-guide.md).

## Build

```
lazbuild --ws=gtk2 tck.lpi                                         # GUI (Linux)
fpc -O2 -dTCK_CONSOLE -Fusrc -FUlib/cli -FEbin tckcli.lpr          # command line
bash tests/e2e.sh                                                  # CLI tests on a fake home folder
```

Windows builds run on GitHub Actions (`.github/workflows/build.yml`). Developer notes: [CLAUDE.md](CLAUDE.md).

© tinsoftware · tinsoftware89@gmail.com
