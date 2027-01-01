# Hướng dẫn sử dụng tCleanKit

*English: [user-guide.md](user-guide.md)*

**tCleanKit** dọn rác máy tính **an toàn, minh bạch**: tệp tạm, bộ nhớ đệm (cache) của hệ thống và trình duyệt, bộ đệm Zalo
và các ứng dụng hay dùng, **rác AI** (model tải dở, blob mồ côi của Ollama, cache pip / conda / PyTorch / Hugging Face), cache
lập trình (npm, Gradle, Go, Cargo, Docker…), dọn máy chủ Windows (RDS, IIS, SQL Server, WSUS). Mỗi mục cho biết **xoá gì, ở đâu,
mức an toàn, cách tự dọn bằng tay**. Mục chưa chắc chắn được **cách ly** để **hoàn tác** khi cần.

Chạy trên Windows 10/11, Windows Server 2016 trở lên, Linux và macOS. Có bản dòng lệnh (`tCleanKit-cli`) và máy chủ MCP cho
trợ lý AI.

Trang sản phẩm: https://tinsoftware.net/app/tcleankit · Hỗ trợ: tinsoftware89@gmail.com

> ✅ **Cam kết an toàn:** tCleanKit không dùng thủ thuật hù doạ ("phát hiện 3.000 lỗi"), không dọn registry, không tắt dịch vụ
> Windows, không đụng tài liệu / ảnh / tin nhắn của bạn. Chỉ dọn **mục bạn chọn**, xem trước được **từng tệp**, ghi **nhật ký**
> mỗi lần dọn. Xem mục 11.

## Mục lục

1. [Cài đặt & mở lần đầu](#1-cài-đặt--mở-lần-đầu)
2. [Màn hình chính](#2-màn-hình-chính)
3. [Dọn dẹp](#3-dọn-dẹp)
4. [Dọn tuỳ chọn – chọn từng mục](#4-dọn-tuỳ-chọn--chọn-từng-mục)
5. [Dung lượng](#5-dung-lượng)
6. [AI & Lập trình](#6-ai--lập-trình)
7. [Dữ liệu ứng dụng & Zalo](#7-dữ-liệu-ứng-dụng--zalo)
8. [Phần mềm](#8-phần-mềm)
9. [Lịch sử & cách ly](#9-lịch-sử--cách-ly)
10. [Cài đặt](#10-cài-đặt)
11. [Mức an toàn & những gì không đụng tới](#11-mức-an-toàn--những-gì-không-đụng-tới)
12. [Lịch dọn tự động & máy chủ](#12-lịch-dọn-tự-động--máy-chủ)
13. [Trợ lý AI (MCP)](#13-trợ-lý-ai-mcp)
14. [Bản dòng lệnh](#14-bản-dòng-lệnh)
15. [Xử lý sự cố](#15-xử-lý-sự-cố)
16. [Câu hỏi thường gặp](#16-câu-hỏi-thường-gặp)
17. [Bản quyền Pro](#17-bản-quyền-pro)

## 1. Cài đặt & mở lần đầu

- **Windows:** giải nén file zip rồi chạy `tCleanKit.exe`. Không cần cài đặt. Dọn tệp của chính bạn **không cần quyền quản
  trị**; một số mục hệ thống (Windows Update, WinSxS, Prefetch, tệp tạm của Windows) cần **quyền quản trị** – tCleanKit
  ghi rõ "cần quyền quản trị" ở các mục đó và tự bỏ qua nếu không có quyền. Khi cần, bấm nút cam **Chạy quyền quản trị** trên
  thanh đầu: tCleanKit mở lại chính nó qua hộp thoại UAC của Windows, ở đúng thẻ đang xem. tCleanKit **không bao giờ tự** nâng
  quyền – chỉ khi bạn bấm. Đang có quyền, nút chuyển xanh **Quyền quản trị**.
- **Linux:** giải nén rồi chạy `tCleanKit`. Mục nhật ký hệ thống / gói apt cần `sudo` (chạy bản dòng lệnh bằng `sudo`).
- **macOS:** giải nén rồi mở `tCleanKit.app`.

Lần đầu mở, thẻ **Dọn dẹp** hiện một **màn hình máy tính lớn** với nút cam **QUÉT RÁC**. Bấm nút (hoặc **F5**) – quét chỉ
**xem**, chưa xoá gì.

## 2. Màn hình chính

- **Thanh đầu:** bấm **logo / tên tCleanKit** (góc trái) để mở **Giới thiệu**. Góc phải, từ trái sang: **nút phiên bản** ·
  *Chạy quyền quản trị* (Windows, khi chưa có quyền) · Ngôn ngữ · Cỡ chữ · Hướng dẫn (F1) · Giới thiệu · Cài đặt.
- **Nút phiên bản** (luôn hiện, giống mọi app tKit) – chữ là phiên bản đang dùng, màu là tình trạng cập nhật:
  - **xanh lá** ✓ – đang dùng bản mới nhất; bấm mở Giới thiệu;
  - **cam** – **Có bản …** (bấm xem có gì mới và cập nhật), **Đang tải …** hoặc **Khởi động lại để cập nhật** (đã tải xong);
  - **đỏ** – **đã cũ**: bản mới hơn đã ra từ 30 ngày hoặc cách từ 2 bản mà máy này chưa cập nhật; bấm để cập nhật;
  - **tối** – chưa kiểm tra (vừa cài, không có mạng, tắt tự kiểm tra); bấm để kiểm tra ngay.

  Cửa sổ hẹp thì nút chỉ còn biểu tượng + số phiên bản. tCleanKit không tự cài khi bạn chưa bấm (trừ khi bật *Tự cập nhật* trong Cài đặt).
- **Hàng thẻ:** Dọn dẹp · Dọn tuỳ chọn · Dung lượng · AI & Lập trình · Dữ liệu ứng dụng · Phần mềm · Lịch sử & cách ly · Cài đặt.
- **Thanh trạng thái** (dưới cùng): việc đang làm, kết quả lần quét / dọn.

Phím tắt: **F5** quét · **Ctrl+Enter** dọn mục đã chọn · **Esc** dừng quét · **Ctrl+F** lọc mục · **F1** hướng dẫn đúng mục
của thẻ đang xem · **Ctrl+,** cài đặt.

## 3. Dọn dẹp

Thẻ đầu tiên là một **màn hình máy tính lớn** – mọi việc chính làm ở đây bằng **một nút**:

1. **QUÉT RÁC** (nút cam, viền sọc vàng đen như biển công trường). Màn hình mờ bụi dần, tiến độ chạy vòng quanh nút, dưới
   có tên mục đang quét. Bấm lại (hoặc **Esc**) để dừng.
2. Quét xong, **màn hình bừa bộn**: giấy vụn, tệp TMP, hộp cache, khối model AI, bụi… nằm rải rác – càng nhiều rác càng bừa.
   Bảng bên cạnh ghi **tổng dung lượng dọn được** và các nhóm lớn nhất (Hệ thống, Trình duyệt, Rác AI…). Nút đổi thành
   **DỌN NGAY** (xanh lá). Bấm **Chọn từng mục** để chọn từng mục trước (mục 4), **Quét lại** để quét lần nữa.
3. **DỌN NGAY** → hộp thoại hỏi lại: bao nhiêu **xoá hẳn**, bao nhiêu vào **cách ly**, bao nhiêu chạy **lệnh dọn** của hệ thống,
   ứng dụng nào đang mở (mục của ứng dụng đó sẽ bỏ qua). Đồng ý thì **robot hút bụi** chạy dọc màn hình, hút từng món rác vào
   thùng, chỗ đã đi qua sáng sạch lại.
4. **Màn hình sạch bong** – pháo giấy, lấp lánh, ghi **đã giải phóng bao nhiêu**, số tệp, phần đang cách ly, và **đã dọn theo từng nhóm**
   (VD Hệ thống 2.3 GB · Trình duyệt 820 MB). Kết quả **từng mục** xem ở thẻ Dọn tuỳ chọn (cột Dung lượng ghi *đã dọn …*, cột Ghi chú
   ghi mục bỏ qua vì ứng dụng đang mở / tệp đang dùng) cho tới lần quét sau. Có nút
   **Hoàn tác** (trả các tệp đang cách ly về chỗ cũ) và **Quét lại**.

Dải trên cùng thẻ có **hình từng ổ đĩa**: phần trăm đã dùng, thanh dung lượng, còn trống bao nhiêu (đèn trên ổ xanh lá ·
cam khi sắp đầy · đỏ khi đầy trên 90%). Rê chuột vào ổ để xem số phần trăm lớn và chi tiết đã dùng / trống / tổng. **Bấm vào ổ**: *Xem dung lượng ổ* (thư mục nào,
tệp nào chiếm chỗ) hoặc *Sức khoẻ ổ cứng – S.M.A.R.T.* – hai việc này mở bằng **tFolderAudit** (app tKit chuyên về dung lượng &
ổ đĩa; chưa có trên máy thì hỏi cài). Bên phải là **cách dọn** đang dùng.

Hai bên màn hình lớn là **các app tKit khác** của tinsoftware (lục giác): bên trái **tFolderAudit**, **tNetKit**; bên phải
**tBox**, **tVideoAuto**. Bấm: app đã có trên máy (chấm xanh) thì **mở app**, chưa có thì mở **trang giới thiệu**; tBox mở
kho tiện ích trên trình duyệt. Cửa sổ hẹp thì các lục giác tự ẩn.

Nút chính (**QUÉT RÁC** · **DỪNG** · **DỌN NGAY**) hình lục giác theo phong cách tinsoftware; lúc quét, vòng tiến độ chạy quanh
viền lục giác.

**Biểu tượng trên màn hình mẫu là lối tắt** (rê chuột để xem tên, bấm để mở):

- Cột trái (màn hình nền): **Dung lượng** · **Thùng rác** (Dọn tuỳ chọn lọc sẵn Thùng rác) · **Dữ liệu ứng dụng** · **Phần mềm**.
- Thanh tác vụ: nút bắt đầu → **Dọn tuỳ chọn** · trình duyệt → **bộ nhớ đệm trình duyệt** · trò chuyện → **Zalo** · dòng lệnh →
  **AI & Lập trình** · đồng hồ quay lại → **Lịch sử & cách ly**.

Thanh tác vụ của màn hình lớn có ba ô (như khay hệ thống):

- **Đã chạy …** – **thời gian hoạt động** kể từ lần khởi động (giống Trình quản lý tác vụ › Hiệu suất › CPU › *Thời gian
  hoạt động*). Chuyển **vàng** khi máy đã chạy từ **7 ngày** hoặc có bản cập nhật **đang chờ khởi động lại** (đọc Windows Update /
  `/var/run/reboot-required`). Bấm → hỏi lại → **Khởi động lại** (như nút Restart của hệ điều hành – ứng dụng còn tài liệu chưa lưu
  vẫn được hỏi). tCleanKit không bao giờ tự khởi động lại.
  > 💡 Windows 10 / 11 bật sẵn **Khởi động nhanh**: *Tắt máy* thực ra cho phần lõi hệ thống ngủ đông nên thời gian hoạt động không
  > về 0 – máy "tắt mỗi tối" vẫn có thể đã chạy 20 ngày. Muốn làm mới hẳn (giải phóng RAM, cài nốt cập nhật) hãy dùng **Khởi động lại**.
- **RAM …%** – bộ nhớ đang dùng; **vàng** từ 85 %. Bấm → **Phần mềm › Đang chạy** (mục 8).
- **Biểu tượng bảng tạm** – rê chuột: loại / cỡ đang có (*Văn bản 1,2 KB · từ Excel*, *Ảnh 1920×1080*, *3 tệp*) – **không bao giờ
  hiện nội dung**; **vàng** khi bảng tạm **đang bị ứng dụng khác giữ** (lỗi Excel / Word *"couldn't copy … in use by another
  application"*). Bấm → hộp thoại **Bảng tạm**:
  - **Đang có gì** – nội dung ẩn `••••`; bấm **Hiện nội dung** mới đọc, tự ẩn sau 10 giây, không lưu / gửi đi đâu. Nội dung do
    trình quản lý mật khẩu chép (đánh dấu nhạy cảm) không bao giờ hiện.
  - **Chẩn đoán** – cho biết **ứng dụng nào đang giữ bảng tạm** và cách sửa đúng: phần mềm điều khiển từ xa (UltraViewer,
    TeamViewer, AnyDesk – tắt đồng bộ bảng tạm), Remote Desktop (**Khởi động lại rdpclip**), bộ gõ tiếng Việt (Unikey / EVKey –
    chuyển mã qua bảng tạm), trình quản lý bảng tạm, Office chép vùng lớn. **Kết thúc tác vụ…** chỉ khi bấm, có hỏi lại.
  - **Lịch sử bảng tạm (Win+V)** – đang bật / tắt, đồng bộ giữa các thiết bị (chỉ xem); **Xoá lịch sử bảng tạm…** (như Cài đặt ›
    Hệ thống › Bảng tạm › Xoá – mục đã ghim vẫn giữ), **Mở Cài đặt › Bảng tạm**.
  - **Xoá bảng tạm…** – hỏi lại; không hoàn tác được (bảng tạm không phải tệp nên không vào cách ly).

  tCleanKit **không chạy nền theo dõi bảng tạm**, không lưu lịch sử – ô trên thanh tác vụ chỉ hỏi loại dữ liệu, không mở bảng tạm.
  Linux / macOS: xem loại / cỡ và xoá (cần `wl-clipboard` hoặc `xclip` / `xsel` trên Linux).

> 💡 Hiệu ứng chỉ là cách thể hiện – số liệu là thật, đo từ ổ đĩa. Máy yếu hoặc muốn giao diện tĩnh thì tắt ở
> Cài đặt › Chung › **Hiệu ứng thẻ Dọn dẹp**.

## 4. Dọn tuỳ chọn – chọn từng mục

Bảng các **quy tắc dọn** chia theo nhóm: **Hệ thống · Trình duyệt · Ứng dụng liên lạc · Đa phương tiện · Trò chơi · Ứng dụng khác · Rác AI · Lập trình · Máy chủ**. Chỉ hiện
quy tắc hợp với hệ điều hành đang chạy.

- Cột **Mức**: **An toàn** (xanh) · **Cân nhắc** (cam) · **Chuyên gia** (đỏ) – xem mục 11.
- Cột **Dung lượng / Tệp**: sau khi quét. "chưa rõ" = mục chạy lệnh dọn của hệ thống (DISM, journalctl…) – hệ thống tự tính.
- Cột **Ghi chú**: "cần quyền quản trị", "đóng Chrome trước"…
- **Sắp xếp**: bấm **tiêu đề cột** để xếp theo cột đó (mục xếp trong từng nhóm; theo Dung lượng thì nhóm cũng xếp theo tổng),
  bấm lại để đổi chiều. Mọi bảng trong tCleanKit đều xếp được như vậy.
- **Dạng cây**: mỗi nhóm một dòng chữ đậm (kèm số mục), bấm mũi tên / bấm đúp / phím ← → để **mở hoặc thu gọn**; hai nút mũi tên
  trên thanh công cụ **mở hết / thu gọn hết**.
- **Ô tích**: chọn mục để dọn. Tích dòng tên nhóm = chọn / bỏ cả nhóm (kể cả khi nhóm đang thu gọn). Mặc định chỉ chọn mục **An toàn**; **Chọn mặc định**
  đưa về như cũ, **Bỏ chọn hết** để tự chọn từ đầu. Lựa chọn được nhớ cho lần sau và cho lịch dọn tự động.
- **Khung bên phải**: mục đang chọn **xoá gì**, **đường dẫn thật** trên máy này (nút **Mở thư mục**), **mẫu tên tệp**, tuổi tệp
  tối thiểu, ứng dụng nên đóng trước, và **Cách tự dọn bằng tay** – muốn tự làm không cần tCleanKit cũng được. Sau khi quét,
  nút **Dọn mục này** chỉ dọn riêng mục đang xem (hỏi lại trước, các mục khác đã chọn không bị đụng tới). Mục **Thùng rác** có
  thêm nút **Xem từng mục bằng tFolderAudit** – liệt kê từng tệp trong Thùng rác (tên, ngày xoá, chỗ cũ), khôi phục hoặc xoá
  riêng mục chọn (tCleanKit chỉ làm trống cả Thùng rác).
- Ô **Lọc** (Ctrl+F): gõ tên ứng dụng (VD `zalo`, `chrome`, `docker`).

Một vài mục tiêu biểu:

| Mục | Mức | Ghi chú |
|---|---|---|
| Tệp tạm của người dùng (`%TEMP%`) | An toàn | chỉ tệp cũ hơn 1 ngày, tệp đang mở tự bỏ qua |
| Bộ nhớ đệm trình duyệt | An toàn | chỉ cache – **không** xoá mật khẩu, cookie, lịch sử, dấu trang |
| Bộ nhớ đệm Windows Update | Cân nhắc | cần quyền quản trị; Windows tải lại khi cần |
| Kho thành phần WinSxS | Cân nhắc | chạy `DISM /StartComponentCleanup` – cách Microsoft khuyên dùng, **không xoá tay** WinSxS |
| Windows.old | Chuyên gia | xoá thì **không quay lại** bản Windows trước được |
| Thùng rác | Cân nhắc | dọn là xoá hẳn |
| Tải về dở dang (thư mục Tải về) | An toàn | `.crdownload`, `.part`… cũ hơn 2 ngày |
| Bộ cài cũ trong thư mục Tải về | Cân nhắc | `.msi`, `setup*.exe`, `.dmg`, `.deb`, `.iso`… cũ hơn 30 ngày – **không chọn sẵn**, vào cách ly |

## 5. Dung lượng

Thẻ này **không xoá dữ liệu** – giúp ổ C rộng hơn bằng cách **chuyển**, **nén** dữ liệu hoặc **thu gọn ổ ảo**; thêm **Sẵn sàng cập nhật**,
**Dự báo dung lượng** (chỉ xem) và **USB & thẻ nhớ** (chỉ xoá tệp ẩn do hệ điều hành tạo).

**Chuyển sang ổ khác** – dữ liệu lớn của ứng dụng: kho model AI của **Ollama**, **LM Studio**, **Hugging Face**, **bản sao lưu
iPhone / iPad** (iTunes, Apple Devices), **Telegram Desktop** (`tdata`), **Android SDK** và máy ảo Android (AVD), **Gradle**,
**NuGet**, bộ đệm **npm** / **pip**. Bấm **Quét** để xem từng mục đang chiếm bao nhiêu, ở đâu.

- Chọn một dòng → **Chuyển sang ổ khác…** → chọn thư mục ở ổ khác (VD `D:\AppData`). tCleanKit đặt dữ liệu vào
  `D:\AppData\<tên ứng dụng>\<tên thư mục>`.
- Trình tự: kiểm tra ứng dụng đã tắt, ổ đích **khác ổ hiện tại**, không phải ổ rời / ổ mạng, đủ chỗ → **chép → so số tệp & dung
  lượng → đặt liên kết thư mục ở chỗ cũ → xoá bản cũ**. Lỗi ở bước nào thì trả lại như cũ. Windows dùng **junction**
  (`mklink /J`), Linux / macOS dùng **symlink**. Ứng dụng vẫn thấy đường dẫn cũ nên chạy như thường.
- **Đưa về chỗ cũ** làm ngược lại (chép về, so lại, bỏ liên kết). Mọi lần chuyển ghi vào `moves.tsv` trong thư mục dữ liệu.
- Cột **Cách chính thức của ứng dụng**: nhiều ứng dụng có cách riêng để đổi chỗ lưu (VD biến môi trường `OLLAMA_MODELS`,
  `HF_HOME`, `GRADLE_USER_HOME`, cài đặt *Android SDK Location*). Nếu bạn quen dùng thì nên chọn cách đó; liên kết thư mục là
  cách chung cho mọi ứng dụng.
- Zalo có trang riêng: thẻ **Dữ liệu ứng dụng › Zalo** (mục 7).

> ⚠️ Thoát hẳn ứng dụng (cả biểu tượng ở khay hệ thống) trước khi chuyển. Không chọn ổ USB / ổ mạng – ứng dụng sẽ lỗi khi rút
> ổ. Thư mục có liên kết bên trong (junction) thì tCleanKit không chuyển.

**Nén** (Windows 10/11, ổ NTFS) – nén trong suốt có sẵn của Windows: tệp vẫn mở như thường, nội dung không đổi, đọc tốn thêm
chút CPU.

- **Nén hệ điều hành (Compact OS)** – lệnh `compact /CompactOS:always` của Windows: nén các tệp hệ thống, thường lấy lại
  khoảng 2 GB. Cần quyền quản trị, mất 10–30 phút. **Tắt** (`/CompactOS:never`) để trả lại như cũ.
- **Nén thư mục** – cùng cơ chế với `compact /c /exe:<thuật toán>`: chọn thư mục gợi ý (game Steam / Epic, ứng dụng cài cho
  riêng bạn, Android SDK, Program Files) hoặc **Thêm thư mục…**, chọn thuật toán (**XPRESS 8K** khuyên dùng · XPRESS 4K nhanh
  nhất · XPRESS 16K · **LZX** nén nhiều nhất, hợp thư mục ít dùng) rồi bấm **NÉN THƯ MỤC**. Cột **Trên ổ đĩa** cho biết chỗ thật
  đang dùng sau khi nén.
- Hợp với thư mục **ít ghi** (game, chương trình, SDK). Tệp đã nén sẵn (ảnh, video, zip, model GGUF), tệp < 8 KB và tệp của
  chương trình đang chạy được bỏ qua. Tệp bị ứng dụng ghi lại sau này tự bỏ nén – nén lại khi cần.
- **Giải nén** trả thư mục về như cũ. Thư mục Windows không nén tay – dùng Compact OS.

**Thu gọn ổ ảo** (Windows) – ổ ảo `.vhdx` của **WSL 2** (từng bản phân phối: Ubuntu, Debian…) và **Docker Desktop** chỉ phình ra:
xoá image / tệp bên trong không làm tệp `.vhdx` nhỏ lại. Bấm **Quét** để xem từng ổ ảo, đường dẫn và kích thước.

- Chọn một dòng → **THU GỌN**: tCleanKit làm đúng cách Microsoft hướng dẫn – `wsl --shutdown` (tắt mọi bản phân phối) rồi
  `diskpart` › `select vdisk` › `attach vdisk readonly` › `compact vdisk` › `detach vdisk`. **Không xoá dữ liệu** nào.
- Cần **quyền quản trị** (bấm **Chạy quyền quản trị** trên thanh đầu) và **thoát Docker Desktop** trước. Mất vài phút đến vài chục
  phút; đừng mở lại WSL / Docker cho tới khi xong.
- Muốn lấy lại nhiều hơn: trong bản phân phối chạy `sudo fstrim -a` trước; Docker thì `docker system prune` trước (hoặc
  Docker Desktop › Settings › Resources › *Disk image size*).

**Sẵn sàng cập nhật** – trước bản cập nhật lớn của hệ điều hành (Windows 11 24H2, 25H2…; Ubuntu lên bản mới; macOS mới). Bấm **Kiểm tra**:

- **Chỗ trống ổ hệ thống** – Windows nên còn từ 20 GB (*Chưa đạt* khi ít hơn, *Nên xử lý* khi dưới 30 GB); Linux 5 GB ở `/` và phân vùng
  `/boot` riêng còn từ 300 MB (nhân cũ gỡ bằng `sudo apt autoremove`); macOS 25 GB.
- **Đang chờ khởi động lại** – có bản cập nhật chờ khởi động lại thì khởi động lại trước.
- **Windows.old**, **bộ đệm Windows Update**, **Delivery Optimization**, **thư mục tạm** – dung lượng từng mục (chỉ đọc, đo tối đa ~5 giây
  mỗi mục, ghi "≥" khi chưa đo hết). Windows.old dùng để quay lại bản trước – chỉ xoá khi không cần quay lại.
- **QUÉT CÁC MỤC GIÚP ĐỦ CHỖ** sang thẻ Dọn dẹp, chỉ quét các mục dọn liên quan – bạn vẫn xem rồi mới bấm Dọn. Cách chính thức:
  Disk Cleanup, Cài đặt › Hệ thống › Lưu trữ; dòng lệnh `tCleanKit-cli --upgrade-ready`.

**Dự báo dung lượng** – tCleanKit ghi chỗ trống từng ổ **mỗi ngày một dòng** (khi mở app hoặc khi lịch dọn tự động chạy) vào
`space-history.tsv` trong thư mục dữ liệu (giữ 400 ngày). Bảng: còn trống, thay đổi mỗi ngày (xu hướng 30 ngày gần nhất) và **ước tính
đầy sau** bao nhiêu ngày – cần ít nhất 5 ngày số liệu. Ổ hệ thống sắp đầy trong 30 ngày hoặc còn dưới 10 % thì dòng trạng thái nhắc khi
mở app. Đây là ước tính theo xu hướng, không phải lời hứa – cài một game lớn sẽ làm thay đổi ngay.

**USB & thẻ nhớ** – trước khi đưa USB / thẻ nhớ cho người khác hoặc cắm vào TV, máy ảnh: chọn ổ (tự tìm ổ rời đang cắm) hoặc **Chọn thư
mục…** → **Quét** → **DỌN**. Chỉ nhận tệp ẩn do hệ điều hành tạo: `.DS_Store`, `._*` (≤ 4 MB), `Thumbs.db`, `ehthumbs.db` và các thư
mục `.Trashes`, `.Spotlight-V100`, `.fseventsd`, `.TemporaryItems`, `.DocumentRevisions-V100` ở gốc ổ. **Không đụng** tệp của bạn,
`desktop.ini`, `System Volume Information`, `$RECYCLE.BIN`; không đi theo liên kết. Dọn đi qua lõi dọn của tCleanKit (mức An toàn, có
nhật ký). Xong nhớ **Đẩy ổ an toàn**. Dòng lệnh: `tCleanKit-cli --usb-junk [<ổ>] [--clean --yes]`.

## 6. AI & Lập trình

**Kho model AI** – tCleanKit tự tìm kho của **Ollama**, **Hugging Face**, **LM Studio**, và thư mục bạn tự thêm (ComfyUI, Stable
Diffusion WebUI…). Bảng trên: từng kho, dung lượng, số tệp model. Bảng dưới: từng tệp model ≥ 50 MB (tên model Ollama / tên
kho Hugging Face).

- **Tìm model trùng**: so kích thước rồi băm 4 MB đầu + 4 MB cuối mỗi tệp để tìm **bản giống hệt nhau ở nhiều nơi** (VD cùng một
  GGUF vừa ở Hugging Face vừa ở LM Studio). Tệp đã là hard link của nhau không tính.
- **Gộp bản trùng** (Pro): so lại **SHA-256 toàn tệp**, rồi thay các bản thừa bằng **hard link** – ổ đĩa chỉ giữ một bản, mọi
  ứng dụng vẫn thấy tệp ở chỗ cũ. Chỉ gộp được tệp trên **cùng một ổ**. Có lỗi giữa chừng thì tự trả lại như cũ.
- tCleanKit **không tự xoá model** bạn đang dùng. Model không dùng nữa, xoá trong chính ứng dụng (VD `ollama rm <tên>`).
- Nút cuối thanh (biểu tượng mở ra ngoài): tìm **tệp trùng bất kỳ** (bộ dữ liệu, ảnh, video, bộ cài…) trong kho đang chọn – hoặc
  thư mục người dùng – bằng **tFolderAudit** (so nội dung, xem từng nhóm rồi mới xử lý).

**Rác AI** an toàn để dọn (nhóm Rác AI ở thẻ Dọn tuỳ chọn): blob **mồ côi** của Ollama (không model nào trỏ tới) và tệp tải dở,
tệp `.incomplete` của Hugging Face, bộ nhớ đệm pip / uv / conda. Checkpoint PyTorch Hub, model Whisper đã tải = **Cân nhắc**
(xoá thì lần sau tải lại).

**Bộ nhớ đệm AI & lập trình** – trang thứ hai: npm, Yarn, pnpm, Gradle, NuGet, Go, Cargo, JetBrains, Docker (image không dùng,
build cache), Xcode DerivedData, **ổ ảo WSL / Docker Desktop phình to** (chỉ báo – thu gọn ở **Dung lượng › Thu gọn ổ ảo**, mục 5). Bấm
**Chọn & dọn ở thẻ Dọn tuỳ chọn** để tích mục cần dọn.

**Dự án ít dùng** – trang thứ ba: bấm **QUÉT THƯ MỤC…**, chọn thư mục chứa mã nguồn (VD `Documents`, `D:\Projects`). tCleanKit
tìm **thư mục dựng lại được** của từng dự án – `node_modules`, `.next`, `.venv`, `__pycache__`, `target` (Rust / Maven), `build` /
`.gradle`, `obj` / `bin` (.NET), `Pods`, `vendor`, `.terraform`… – **chỉ khi có tệp dự án bên cạnh** (`package.json`, `Cargo.toml`,
`pom.xml`, `*.csproj`, `pyvenv.cfg`…), nên thư mục trùng tên nhưng không thuộc dự án không bị nhận nhầm. Cột **Sửa lần cuối** là
lần sửa gần nhất của tệp trong dự án (không tính các thư mục trên); dự án không sửa hơn 90 ngày ghi *ít dùng* và được tích sẵn.
**Dọn mục đã chọn** chuyển các thư mục đó vào **cách ly** (hoàn tác ở Lịch sử & cách ly) – **mã nguồn không bị đụng tới**; làm lại dự
án thì chạy lệnh cài / dựng như thường (`npm install`, `pip install -r requirements.txt`, `cargo build`…). Quét chỉ đọc, không đi
theo liên kết; bỏ qua `.git`, AppData, `~/Library`, bộ nhớ đệm dùng chung (đã có ở trang thứ hai). Bộ quy tắc dùng chung với bản web
(*Quét thư mục*).

**Runtime & SDK** – trang thứ tư: máy lập trình thường dồn nhiều bản **.NET SDK**, **Node.js** (nvm / nvm-windows), **Python** (pyenv /
pyenv-win), **JDK** (Program Files, `/usr/lib/jvm`, SDKMAN!, IntelliJ), **Android NDK**, **Rust** (rustup). Bấm **QUÉT**: từng bản, dung lượng,
tình trạng – *đang dùng* (bản mặc định / `JAVA_HOME` / bản SDK mới nhất), *mới nhất của dòng này*, **nên gỡ** (đã có bản mới hơn cùng
dòng, VD Node 18.19 khi có 18.20). **Gỡ bằng công cụ chính thức** chạy đúng lệnh của từng loại – `dotnet-core-uninstall remove <bản> --sdk`,
`nvm uninstall`, `pyenv uninstall`, `rustup toolchain uninstall`, `sdkmanager --uninstall "ndk;<bản>"`, `sdk uninstall java` – sau khi hỏi lại;
bản đang dùng không gỡ. Chưa có công cụ trên máy thì **Sao chép lệnh** để tự chạy, hoặc làm theo ghi chú (Cài đặt › Ứng dụng, trình quản
lý gói, IntelliJ). tCleanKit **không tự xoá thư mục** SDK. Dự án cần đúng bản đã gỡ phải cài lại. Dòng lệnh: `tCleanKit-cli --sdks [--suggested]`.

## 7. Dữ liệu ứng dụng & Zalo

Thẻ có 3 trang: **Dung lượng ứng dụng** · **Zalo** · **Rác ứng dụng**.

**Dung lượng ứng dụng** – tCleanKit **tự tìm** ứng dụng đang chiếm nhiều chỗ (tự đo lần đầu mở thẻ, chỉ đọc, không xoá gì):

- **Ứng dụng phổ biến** theo loại: **Liên lạc** (Zalo, Telegram, Discord, Teams, Slack, Zoom, Viber, WhatsApp, Messenger…),
  **Đa phương tiện** (Spotify, CapCut, Adobe, OBS, sao lưu iPhone), **Trò chơi** (Steam, Epic Games, Riot Games, Battle.net, EA app,
  Ubisoft, GOG, Xbox, Garena, Roblox, Minecraft), **Trình duyệt** (Chrome, Edge, Firefox, Cốc Cốc, Brave, Opera), **Diệt virus**
  (Microsoft Defender, Kaspersky, Avast / AVG, ESET, Bitdefender, Norton, McAfee, Malwarebytes, Bkav), **Đám mây & văn phòng**
  (OneDrive, Google Drive, Dropbox, Outlook), **Lập trình & AI** (Docker, JetBrains, VS Code, Android SDK, Ollama, LM Studio).
- **Tự phát hiện**: thư mục dữ liệu lớn khác (từ 300 MB) trong AppData / ProgramData (Linux: `~/.config`, `~/.local/share`,
  `~/.cache`; macOS: `~/Library`) – tên gói Microsoft Store được rút gọn cho dễ đọc. Thư mục của ứng dụng đã gỡ cũng có thể nằm
  ở đây (tệp còn sót).
- **Có thể mồ côi** (Windows): thư mục tự phát hiện **không khớp** tên / nhà phát hành / thư mục cài đặt của phần mềm nào còn
  cài (Phần mềm › Đã cài đặt) **và** không có tệp nào sửa trong 60 ngày – thường là dữ liệu còn sót sau khi gỡ. Đây chỉ là
  **gợi ý**: ứng dụng portable / công cụ dòng lệnh không có trong danh sách phần mềm nên có thể bị đánh dấu nhầm. Bấm biểu tượng
  thư mục để mở xem trước; chắc chắn thì chọn dòng → **Dọn rác của ứng dụng** → thư mục vào **cách ly** (hoàn tác được ở Lịch sử
  & cách ly). tCleanKit không tự dọn mục nào; gói Microsoft Store và thư mục chung của Windows / trình điều khiển không bao giờ
  bị đánh dấu.
- Cột **Cách giảm dung lượng**: cách **đúng của chính ứng dụng** (VD Telegram › Quản lý bộ nhớ, Steam gỡ game / chuyển thư viện,
  OneDrive *Tệp theo yêu cầu*, Outlook giảm thư giữ ngoại tuyến). Phần mềm diệt virus: dữ liệu nhận diện virus **không xoá** –
  chỉ nên dùng **một** phần mềm diệt virus.
- **Dọn rác của ứng dụng**: mở thẻ Dọn tuỳ chọn lọc sẵn các mục dọn của ứng dụng đang chọn. **Chuyển sang ổ khác…**: mở thẻ
  Dung lượng, chọn sẵn mục (nếu ứng dụng có trong danh mục). Nút cuối thanh (biểu tượng mở ra ngoài): **xem trong tFolderAudit**
  thư mục nào, tệp nào của ứng dụng chiếm chỗ. Dấu **+** sau dung lượng: có thư mục cần quyền quản trị mới đo hết.

**Zalo PC** thường chiếm hàng chục GB vì lưu mọi ảnh, video, tệp đã nhận. Bấm **Quét Zalo**:

- Bảng trên: **Dữ liệu Zalo** (`%APPDATA%\ZaloPC`, `%APPDATA%\ZaloData`), bộ đệm (`%LOCALAPPDATA%\ZaloPC`), **Zalo Received Files**
  – dung lượng, số tệp, **ở ổ nào**. Dòng tổng ghi dung lượng theo từng ổ (VD *C: 584 MB · E: 11,4 GB*).
- Zalo bản mới cho đổi chỗ lưu ngay trong Zalo: **Cài đặt › Quản lý dữ liệu › Vị trí lưu trữ › Thay đổi** và thư mục **lưu tệp tải
  về**. tCleanKit tự tìm các chỗ này (đọc tệp cấu hình của Zalo, dò thư mục `ZaloData` / `Zalo Received Files` ở các ổ cứng) và
  hiện thành dòng **Vị trí lưu trữ Zalo (ổ khác)** / **Thư mục lưu tệp tải về**; quy tắc dọn bộ đệm / ảnh – video Zalo cũng quét
  các chỗ đó. Không thấy (VD thư mục tải về tên khác): bấm nút **thêm thư mục** (biểu tượng thư mục có dấu +) – thư mục bạn thêm
  hiện màu xanh lá, chỉ lưu trên máy này; nút thư mục có dấu − bỏ khỏi danh sách (không xoá gì trên ổ đĩa).
- Bảng dưới: **từng tài khoản** đã đăng nhập trên máy (thư mục tên là mã tài khoản – dãy số, tìm ở mọi chỗ kể cả ổ khác, sâu tới
  2 cấp; một tài khoản có dữ liệu ở nhiều ổ được gộp thành một dòng): dung lượng, số tệp, **dùng gần nhất** (theo tệp mới sửa nhất
  trong dữ liệu tài khoản – chính xác hơn ngày của thư mục), *hôm nay / N ngày trước / lâu không dùng* (từ 90 ngày), **dữ liệu ở**
  thư mục nào. Tài khoản lâu không dùng vẫn chiếm chỗ: xoá trong Zalo (Quản lý dữ liệu, hoặc đăng xuất và chọn xoá dữ liệu) –
  tCleanKit không xoá tin nhắn. Nút **nhãn** (Đặt tên gợi nhớ) đặt tên dễ nhớ (VD "Zalo
  công ty") – tên **chỉ lưu trên máy này**, hiện màu xanh lá (dữ liệu cá nhân).
- **Dọn bộ đệm Zalo**: mở thẻ Dọn tuỳ chọn lọc sẵn Zalo – bộ đệm (An toàn) và **ảnh / video / tệp cũ hơn 90 ngày** (Cân nhắc → vào
  cách ly). Tin nhắn **không bị đụng tới**.
- **Chuyển sang ổ khác…** (Windows): chọn dòng (VD Dữ liệu Zalo), chọn thư mục ở ổ khác (VD `D:\ZaloData`). tCleanKit kiểm tra
  Zalo đã tắt, ổ đích đủ chỗ, rồi **chép → so số tệp & dung lượng → tạo liên kết thư mục (junction) ở chỗ cũ → xoá bản cũ**. Zalo
  vẫn chạy bình thường, tin nhắn & ảnh cũ không mất, ổ C nhẹ đi. Nút **Đưa về chỗ cũ** (mũi tên quay lại) làm ngược lại.
  Nếu Zalo bản của bạn có **Vị trí lưu trữ › Thay đổi**, nên dùng cách chính thức đó.

> ⚠️ Thoát hẳn Zalo (cả biểu tượng ở khay hệ thống) trước khi chuyển. Đường dẫn Zalo có thể thay đổi theo phiên bản Zalo – nếu
> tCleanKit không thấy Zalo, gửi phản hồi cho tinsoftware.

**Rác ứng dụng** – chia nhóm: **Ứng dụng liên lạc** (Zalo, Telegram Desktop, Discord, Microsoft Teams bản cổ điển),
**Đa phương tiện** (Spotify, Adobe Media Cache, CapCut), **Trò chơi** (bộ đệm trang web Steam, Epic Games Launcher, shader của
game Steam, bộ nhớ đệm đồ hoạ DirectX / NVIDIA / AMD) và **Ứng dụng khác** (Microsoft Office). Chỉ dọn **bộ nhớ đệm** – dữ liệu
tài khoản, tin nhắn, dự án, game đã cài **không bị đụng tới**. Mục của ứng dụng **đang mở** sẽ tự bỏ qua. VS Code nằm ở nhóm
Lập trình.

## 8. Phần mềm

Thẻ có 8 trang: **Đã cài đặt** · **Ứng dụng cài sẵn** · **Khởi động cùng máy** · **Đang chạy** · **Tiện ích trình duyệt** ·
**Trình duyệt bị đổi cài đặt** · **Phần mềm độc hại** · **Cập nhật**.

**Đã cài đặt** – danh sách phần mềm trên máy (tự đọc lần đầu mở thẻ, chỉ đọc) kèm **dung lượng cài đặt** từng phần mềm và
**Tổng dung lượng cài đặt**. Dung lượng cài đặt là phần mềm chiếm trên ổ đĩa theo **trình cài đặt khai báo** (Windows:
*EstimatedSize* – cùng số Windows hiện ở Cài đặt › Ứng dụng; Linux: *Installed-Size* của gói), không khai báo thì tCleanKit
**đo thư mục cài đặt**; chưa tính dữ liệu người dùng (xem Dữ liệu ứng dụng › Dung lượng ứng dụng). Mặc định xếp theo dung lượng – bấm
tiêu đề cột **Phần mềm** / **Ngày cài** để xếp theo tên / mới cài. Linux: chỉ hiện **ứng dụng** (gói có biểu tượng trong menu),
tích **Cả gói hệ thống** để xem cả thư viện.

**Gỡ cài đặt…** (Windows): chọn phần mềm → tCleanKit hỏi lại → chạy **đúng trình gỡ chính thức** của nhà phát triển (như bấm Gỡ
cài đặt trong Cài đặt Windows; phần mềm cài bằng MSI dùng `msiexec /X`). Làm theo hướng dẫn trên màn hình – Windows có thể hỏi quyền
quản trị. tCleanKit chờ đến khi phần mềm thật sự biến khỏi danh sách (nút ✕ để thôi chờ), rồi tự tìm **tệp còn sót**:

- **thư mục cài đặt** còn lại; thư mục **trùng tên phần mềm** hoặc **nhà phát hành › tên phần mềm** trong Program Files, AppData
  (Roaming, Local, LocalLow), ProgramData; **lối tắt** còn lại trong menu Start;
- bỏ qua thư mục trùng tên **phần mềm khác còn cài** và không đi theo liên kết thư mục;
- **khoá registry** còn sót chỉ **báo** cho biết – tCleanKit không xoá registry (mục 11).

Kiểm tra bảng **Tệp còn sót** (bỏ tích mục còn cần) → **Dọn tệp còn sót**: tệp vào **cách ly**, hoàn tác được ở Lịch sử & cách ly.
Linux / macOS: **Gỡ cài đặt…** hiện lệnh của hệ điều hành (VD `sudo apt remove …`, `flatpak uninstall …`) để bạn tự chạy; gỡ xong
bấm **Quét** – tCleanKit tự tìm tệp còn sót trong `~/.config`, `~/.local/share`, `~/.cache` (macOS: `~/Library`).

**Ứng dụng cài sẵn** (Windows 10 / 11) – ứng dụng Microsoft Store đi kèm Windows hoặc hãng máy cài sẵn (Clipchamp, Tin tức,
Thời tiết, Solitaire, Xbox, Copilot, McAfee dùng thử, công cụ Dell / HP / Lenovo…). tCleanKit đọc danh sách bằng
`Get-AppxPackage` (chỉ đọc, tự chạy lần đầu mở thẻ) và cho **lời khuyên từng mục**:

| Lời khuyên | Ý nghĩa | Ví dụ |
|---|---|---|
| **Gỡ được** | Không ảnh hưởng gì nếu bạn không dùng. | Clipchamp, Tin tức, Thời tiết, Solitaire, Mẹo, Trợ giúp, Feedback Hub, Teams cá nhân, ứng dụng quảng cáo, diệt virus dùng thử |
| **Cân nhắc** | Gỡ được, nhưng đọc lời khuyên trước – có thể bạn đang dùng. | Xbox, Game Bar, Copilot, Outlook mới, Liên kết điện thoại, Tiện ích (Widgets), Media Player, công cụ của hãng máy |
| **Nên giữ** | Không cho gỡ – Windows hoặc tính năng khác cần. | Microsoft Store, Trình cài ứng dụng (winget), Bảo mật Windows, bộ giải mã ảnh / video, đăng nhập Xbox, bảng điều khiển âm thanh / đồ hoạ |

Mặc định chỉ hiện **Gỡ được** và **Cân nhắc**; tích **Hiện tất cả** để xem cả mục **Nên giữ** và ứng dụng **ngoài danh mục**
(tra cứu tên gói trước khi gỡ). Bấm một dòng – thanh trạng thái hiện đủ lời khuyên.

**Gỡ cho tài khoản này…** chạy `Remove-AppxPackage` của Windows – **chỉ cho tài khoản đang đăng nhập**: tài khoản khác và bộ cài
Windows không đổi, không tắt dịch vụ, không sửa registry. Dữ liệu riêng của ứng dụng trên máy bị xoá cùng. Muốn dùng lại: chọn dòng
→ **Mở trong Store** → Cài đặt. Nói thật: gỡ ứng dụng cài sẵn thường chỉ lấy lại **vài trăm MB** – lợi ích chính là menu Start
gọn hơn, bớt thông báo và tiến trình chạy nền. Bản cập nhật lớn của Windows đôi khi cài lại vài ứng dụng.

**Khởi động cùng máy** – danh sách ứng dụng tự chạy khi bật máy / đăng nhập (càng nhiều, máy khởi động càng chậm), kèm trạng thái
**Đang bật / Đã tắt** và nơi ghi (khoá Run, thư mục Startup; Linux: `~/.config/autostart`; macOS: LaunchAgents). **Chỉ xem** –
tắt / bật trong **Cài đặt › Ứng dụng › Khởi động** (nút **Mở Cài đặt › Khởi động**) hoặc Trình quản lý tác vụ; tCleanKit không
sửa registry. Thường nên tắt: trình cập nhật, ứng dụng chat, Steam / Epic; nên giữ: diệt virus, driver âm thanh / bàn di chuột,
OneDrive nếu bạn cần đồng bộ.

**Đang chạy** – ứng dụng đang chạy, **gộp như Trình quản lý tác vụ** (Chrome 19 tiến trình = 1 dòng): bộ nhớ (ước tính gần
*bộ nhớ riêng* của Trình quản lý tác vụ), CPU, số tiến trình, **lời khuyên** (trình duyệt → *Tiết kiệm bộ nhớ*, ứng dụng liên lạc
→ thoát hẳn ở khay, đồng bộ đám mây → tạm dừng thay vì kết thúc, model AI → `ollama stop`, WSL / Docker → `wsl --shutdown`…;
ứng dụng **tự chạy khi bật máy** được ghi rõ – tắt ở trang Khởi động cùng máy). Dòng trên cùng: RAM, CPU, số ứng dụng.

- Mặc định chỉ hiện ứng dụng của tài khoản bạn; tích **Cả tiến trình hệ thống** để xem cả thành phần Windows / dịch vụ (chỉ xem).
- **Kết thúc tác vụ…** – chỉ khi bạn chọn một dòng và bấm, có hỏi lại: tCleanKit gửi lệnh đóng như khi bấm X (Linux / macOS:
  SIGTERM) để ứng dụng tự hỏi lưu. Nếu ứng dụng chưa thoát (đang hỏi lưu, hoặc chỉ thu xuống khay) bạn được hỏi có **Buộc kết
  thúc** không – buộc thì dữ liệu chưa lưu sẽ mất. Không bao giờ áp dụng cho tiến trình hệ thống / của tài khoản khác.
- **Mở Trình quản lý tác vụ** (macOS: Giám sát hoạt động; Linux: trình theo dõi hệ thống của môi trường máy tính).
- tCleanKit **không "dọn RAM"**: các nút "giải phóng RAM" chỉ đẩy dữ liệu của ứng dụng xuống ổ đĩa – số đẹp vài giây rồi máy
  chậm hơn vì phải nạp lại. Cách giảm RAM thật: đóng ứng dụng không dùng, bớt ứng dụng khởi động cùng máy; RAM thường xuyên trên
  85 % thì máy cần **thêm RAM** (VD 8 → 16 GB).

**Cập nhật** – phần mềm lâu không cập nhật thường có **lỗ hổng bảo mật**. Bấm **Kiểm tra bản mới**: tCleanKit hỏi trình quản lý gói chính thức
của hệ điều hành – **winget** (Windows), **apt** (Ubuntu / Debian), **Homebrew** (macOS) – và liệt kê phần mềm có bản mới. Tích
mục cần cập nhật → **Cập nhật mục đã tích**. Bộ cài tải từ nguồn của nhà phát triển, trình quản lý gói kiểm tra mã băm.

**Tiện ích trình duyệt** – tiện ích (extension) của Chrome, Edge, Brave, Cốc Cốc, Opera, Vivaldi và Firefox ở mọi hồ sơ: tên, trình duyệt,
hồ sơ, bật / tắt, quyền, phiên bản, dung lượng. Cột **Nên xem lại** ghi: *ngoài cửa hàng* (không cài từ Chrome Web Store / Edge Add-ons /
addons.mozilla.org), *do chính sách cài* (ép cài qua chính sách – trên máy cá nhân thường là dấu hiệu phần mềm quảng cáo), *quyền mọi trang*,
*quyền nhạy cảm* (proxy, debugger, quản lý tiện ích khác…), *bản giải nén (nhà phát triển)*. Đây chỉ là gợi ý để bạn xem lại – nhiều tiện ích tốt
(chặn quảng cáo, quản lý mật khẩu) cũng cần quyền mọi trang. **Gỡ tiện ích luôn làm trong trình duyệt**: **Mở trang tiện ích của trình duyệt**
mở đúng trang quản lý của tiện ích đang chọn; **Xem trên cửa hàng** mở trang của tiện ích trên cửa hàng. tCleanKit **không tự gỡ** tiện ích
đang cài, **không đọc** lịch sử / cookie / mật khẩu.
Bảng dưới – **dữ liệu thừa**: bản cũ của tiện ích còn để lại, thư mục của tiện ích đã gỡ, dữ liệu (Local Extension Settings, IndexedDB) của tiện
ích đã gỡ. Tích rồi bấm **Dọn dữ liệu thừa đã chọn** → vào **cách ly** (hoàn tác được). Đóng trình duyệt trước – dữ liệu của trình duyệt đang
mở được bỏ qua. Dòng lệnh: `tCleanKit-cli --extensions [--junk] [--clean-junk --yes]`.

**Trình duyệt bị đổi cài đặt** – **chỉ xem**, tham khảo cách các công cụ gỡ phần mềm quảng cáo kiểm tra: công cụ tìm kiếm mặc định, trang chủ,
trang mở khi khởi động (Chrome / Edge / Brave / Cốc Cốc / Opera / Vivaldi, Firefox kể cả `user.js`), **chính sách trình duyệt** (Windows
`HKLM` / `HKCU\Software\Policies`, Linux `/etc/opt/chrome/policies`… – đặt trang chủ, công cụ tìm kiếm, proxy, ép cài tiện ích), **lối tắt**
trình duyệt trên màn hình nền / menu Start / thanh tác vụ mở kèm một trang web, **proxy** của Windows, **tệp hosts** (tên trang quen thuộc như
ngân hàng, Google, Microsoft bị trỏ sang địa chỉ khác; danh sách chặn quảng cáo chỉ ghi một dòng thông tin). Mục khác thường ghi **Nên xem lại**,
cột **Cách sửa** chỉ cách chính thức (Cài đặt của trình duyệt › Đặt lại chế độ cài đặt, `chrome://policy`, Thuộc tính lối tắt, Cài đặt ›
Mạng & Internet › Proxy, Notepad quyền quản trị cho tệp hosts). Máy của cơ quan (vào miền) thì chính sách / proxy là bình thường.
tCleanKit **không sửa thay** (không sửa registry). Dòng lệnh: `tCleanKit-cli --browser-check` (mã 3 = có mục nên xem lại).

**Phần mềm độc hại** – **tCleanKit không phải phần mềm diệt virus** và không có bộ nhận diện riêng: trang này điều khiển công cụ bảo vệ **có sẵn**
của hệ điều hành – **Microsoft Defender** (Windows), **ClamAV** nếu đã cài (Linux), **XProtect** (macOS, chỉ xem trạng thái).
- Dòng trạng thái: bảo vệ thời gian thực, **chặn ứng dụng không mong muốn (PUA)**, phiên bản và tuổi định nghĩa, lần quét nhanh gần nhất, phần mềm
  diệt virus khác đang dùng (khi đó Defender ở chế độ bị động).
- **QUÉT NHANH** · **Quét toàn bộ** (một tới vài giờ) · **Quét thư mục…** – chạy `MpCmdRun.exe` của Defender / `clamscan` (không kèm
  `--remove`); nút ✕ dừng. Tệp phát hiện do **chính công cụ đó** xử lý (Defender tự cách ly) – tCleanKit không tự xoá.
- **Cập nhật định nghĩa** · **Bật chặn ứng dụng không mong muốn (PUA)** (cài đặt chính thức của Bảo mật Windows, cần quyền quản trị, tắt lại được)
  · **Quét ngoại tuyến…** (Defender khởi động lại máy, quét trước khi Windows chạy ~15 phút – hỏi lại trước) · **Mở Bảo mật Windows**.
- Bảng **Phát hiện**: lịch sử phát hiện 90 ngày của Defender (tên, mức, đã xử lý thế nào, tệp).
- Bảng **Mục khởi động cùng máy nên xem lại** – chỉ xem: mục chạy từ thư mục tạm, nằm thẳng trong AppData / ProgramData, thư mục Public, tên trông
  ngẫu nhiên, chạy tập lệnh qua wscript / mshta / PowerShell mã hoá, tệp không còn, không có chữ ký số (kể cả tác vụ theo lịch). Tắt ở Cài đặt ›
  Ứng dụng › Khởi động, hoặc **Quét thư mục…** chứa tệp đó.
Dòng lệnh: `tCleanKit-cli --malware` · `--malware-scan quick|full|<thư mục>` · `--malware-update`.

## 9. Lịch sử & cách ly

Ba trang con: **Các lần dọn** · **Tìm & khôi phục** · **Tìm tệp đã xoá**.

**Các lần dọn:** mỗi lần dọn (bằng tay, tự động, dòng lệnh, trợ lý AI) được ghi lại: thời gian, nguồn, dung lượng đã dọn, giải phóng ngay, đang
cách ly, số tệp, số mục bỏ qua. Khung dưới hiện **nhật ký CSV** của lần dọn đang chọn (từng tệp: thao tác, kích thước, quy tắc).

- **Cách ly** (quarantine): tệp được **chuyển** vào `…/quarantine/<mã lần dọn>/` thay vì xoá. Giữ **7 ngày** (đổi ở Cài đặt) rồi
  tự xả. Tệp ở **ổ khác** (VD `node_modules` trên ổ D:) được cách ly **ngay trên ổ đó** – thư mục ẩn `D:\.tck-quarantine\<mã lần dọn>` –
  chuyển tức thì, không chép rác sang ổ hệ thống. Ổ không tạo được thư mục đó (chỉ đọc, ổ RAM) thì chép vào kho chung nếu đủ chỗ;
  không đủ chỗ thì **để nguyên tệp** (nhật ký ghi `no-space`). Chỗ trống của mục đang cách ly có lại khi xả. Thư mục kho chỉ tài khoản của bạn
  mở được; ổ chứa kho đang rút ra (USB, ổ mạng) thì lần dọn đó được giữ nguyên tới khi cắm lại.
- **Hoàn tác**: trả mọi tệp đang cách ly của lần dọn về **đúng chỗ cũ**. Tệp mới cùng tên đã có ở chỗ cũ thì không ghi đè.
- **Xả cách ly**: xoá hẳn các tệp đang cách ly của lần dọn (lấy lại chỗ ngay, không hoàn tác được nữa). **Xả mục quá hạn**: xả mọi
  lần dọn cũ hơn số ngày giữ.
- Tệp **xoá hẳn** (mục An toàn) và **lệnh dọn** của hệ thống (DISM, journalctl, docker prune) không hoàn tác được.
- Bảng kê cách ly được ghi **từng tệp ngay khi chuyển** – app tắt đột ngột giữa lúc dọn vẫn hoàn tác được. Tệp chưa trả được (đã có tệp
  mới cùng tên, ổ khác bị rút…) vẫn nằm trong cách ly – bấm **Hoàn tác** lần nữa sau khi xử lý. Lần dọn **bị ngắt giữa chừng** hiện trong
  danh sách với nguồn *bị ngắt giữa chừng* ở lần mở app sau – hoàn tác như bình thường.
- **Xuất báo cáo…**: báo cáo **lần dọn đang chọn** hoặc **mọi lần dọn** – **HTML** (mở bằng trình duyệt, in ra PDF được: tổng đã dọn,
  từng lần dọn, từng mục dọn theo nhóm) hoặc **CSV** (mở bằng Excel). **Tên đơn vị trên báo cáo…** in tên công ty / phòng ban ở đầu báo cáo.
  **Báo cáo sạch** (Pro) bỏ tên, logo tCleanKit – như mọi app tKit; bản miễn phí vẫn xuất được, có ghi tCleanKit.

**Tìm & khôi phục:** gõ tên tệp / thư mục (để trống = tất cả) → **Tìm** qua mọi lần dọn. Cột *Tình trạng* cho biết tệp còn lấy lại được không:
*Đang cách ly – lấy lại được* · *Trong Thùng rác* (bấm **Mở Thùng rác**) · *Đã xoá hẳn* (mục An toàn – ứng dụng tự tạo lại) · *Đã trả lại / đã xả*.
Tích tệp rồi **Khôi phục** (về đúng chỗ cũ) hoặc **Khôi phục vào thư mục…**. Không bao giờ ghi đè: chỗ cũ đã có tệp cùng tên thì tệp khôi phục
được đặt tên mới `tên (khôi phục).đuôi`. Trả hết tệp của một lần dọn thì lần đó thành *đã hoàn tác*.
Muốn lấy lại được cả bộ nhớ đệm / tệp tạm: Cài đặt › Dọn dẹp & an toàn › **Giữ cả mục An toàn trong cách ly 1 ngày** (chỗ trống có sau 1 ngày).
Dòng lệnh: `tCleanKit-cli --restore <tên> [--to <thư mục>] --yes`.

**Tìm tệp đã xoá** (xoá ngoài tCleanKit – Shift+Delete, đã làm trống Thùng rác…): tCleanKit **không tự quét ổ để cứu tệp**, chỉ dẫn lần lượt
các cách chính thức và mở đúng công cụ. Đầu trang báo **loại ổ**: SSD có TRIM thì tệp xoá hẳn thường bị xoá thật sau ít giây / phút – cứu từ ổ
gần như không được (phần mềm nào cũng vậy); HDD / USB / thẻ nhớ còn cơ hội nếu chưa ghi đè. **Ngừng chép / cài thêm vào ổ đó.**
1. **Thùng rác** (Thùng rác của mọi người dùng / máy chủ: tFolderAudit).
2. **Thùng rác trên đám mây** – OneDrive, Google Drive (khoảng 30 ngày).
3. **Phiên bản trước** – Windows: Lịch sử tệp (File History), điểm khôi phục / bản sao bóng: **Phiên bản trước của thư mục…** mở hộp Thuộc tính
   của thư mục từng chứa tệp (Windows tiếng Việt: chọn thẻ *Phiên bản trước*) · macOS: Time Machine · Linux: Timeshift / ảnh chụp Btrfs / bản sao lưu.
4. **Windows File Recovery** (`winfr`, công cụ miễn phí của Microsoft, tải ở Microsoft Store): chọn ổ, **thư mục nhận ở ổ khác** (bắt buộc), mẫu
   lọc (`*.docx`, `\Users\Ten\Documents\`), *Quét kỹ* (`/extensive` – ổ đã format, USB / thẻ nhớ FAT / exFAT, xoá đã lâu). tCleanKit hiện câu
   lệnh, hỏi lại rồi chạy trong cửa sổ dòng lệnh quyền quản trị – bạn thấy tiến độ và gõ `y` khi winfr hỏi. Linux: công cụ cứu dữ liệu của hệ
   điều hành (PhotoRec / TestDisk).

## 10. Cài đặt

- **Chung:** ngôn ngữ, cỡ chữ (đổi ở đây hoặc bằng nút trên thanh đầu – **áp dụng ngay**, không cần mở lại app; lần quét / dọn, việc đang chạy ở nền và trang đang xem giữ nguyên), hiệu ứng thẻ Dọn dẹp, ô giới thiệu app tinsoftware.
  **Menu chuột phải:** thêm menu con **t C l e a n K i t ▸** khi chuột phải ổ đĩa / thư mục (Windows: Explorer – Windows 11 nằm trong
  *Hiện thêm tuỳ chọn*; Linux: Nautilus, Dolphin, Nemo). Ghi cho tài khoản đang dùng, không cần quyền quản trị, bỏ dấu là gỡ sạch; bật / tắt
  từng lệnh. **Không lệnh nào xoá ngay** – mỗi lệnh chỉ mở tCleanKit đúng chỗ, bạn vẫn xem trước rồi mới bấm Dọn:
  - Ổ đĩa: **Quét rác trên ổ này** (chỉ quy tắc có thư mục nằm trên ổ đó – ổ D: thường chỉ còn Tải về, dữ liệu đã chuyển sang…) ·
    **Tìm dự án ít dùng ở đây** · **Dọn Thùng rác…** · **Ứng dụng nào đang chiếm dung lượng** · **Chuyển dữ liệu ứng dụng sang ổ khác…** ·
    **Nén Windows (Compact OS)…**.
  - Thư mục / nền thư mục đang mở: **Tìm dự án ít dùng ở đây** · **Nén thư mục này (NTFS)…** · **Mở tCleanKit**.
  - tCleanKit đang mở thì lệnh chuyển sang **cửa sổ đang mở** (không mở thêm); đang quét / dọn thì báo đợi xong.
    Dòng lệnh (IT triển khai hàng loạt): `tCleanKit-cli --explorer-menu on|off|status [--off <mã,…>]`.
- **Dọn dẹp & an toàn:** **cách dọn** – *Theo mức an toàn* (khuyên dùng: An toàn xoá hẳn, Cân nhắc / Chuyên gia vào cách ly) ·
  *Luôn cách ly trước* · *Vào Thùng rác* · *Xoá hẳn*; số ngày giữ cách ly; **Giữ cả mục An toàn trong cách ly 1 ngày** (lấy lại được trong 24 giờ, sau đó tự xả); **danh sách loại trừ** (không bao giờ quét / dọn – VD
  thư mục dự án); thư mục model AI tự thêm; thư mục dữ liệu.
- **Chính sách của tổ chức** (doanh nghiệp, trường học): bộ phận IT đặt tệp `policy.json` qua GPO / Intune / công cụ quản lý máy – Windows
  `%ProgramData%\tinsoftware\tCleanKit\policy.json`, Linux `/etc/tcleankit/policy.json`, macOS `/Library/Application Support/tinsoftware/tCleanKit/policy.json`
  (hoặc biến `TCK_POLICY`, hoặc cạnh tệp chạy). Các khoá: `org` (tên đơn vị), `allowRules` / `denyRules` (mã quy tắc hoặc nhóm như `browser`
  – cấm thắng cho phép), `cleanMode` (`risk` · `quarantine` · `recycle` · `delete`), `quarantineDays` (1–90), `excludes` (cộng vào danh sách
  loại trừ), `lockSettings` (khoá ô cách dọn / số ngày), `reportDir` (thư mục chung, VD `\\server\share\tck` – mỗi máy ghi `<tên máy>.csv`, một dòng
  mỗi lần dọn). Áp dụng cho giao diện, dòng lệnh, lịch tự động, MCP; trang này hiện tóm tắt. Tệp lỗi thì **không áp dụng** gì và báo lỗi.
  Cài đặt riêng của người dùng giữ nguyên trong `settings.json` – gỡ chính sách là trở lại như cũ. Tệp mẫu: `tCleanKit-cli --policy template`.
- **Lịch tự động** (Pro): mục 12.
- **Trợ lý AI (MCP):** mục 13.
- **Ứng dụng liên kết:** tìm & mở các app tinsoftware khác trên máy (tFolderAudit, tNetKit, tVideoAuto, tMediaKit) – giống hệt ở mọi app tKit.
  **Cài / cài lại…** tải bản chính thức (kiểm tra SHA-256) và cài **vào đúng thư mục bạn chọn** – không lồng thêm thư mục con; gợi ý
  sẵn cạnh app tKit đã có (VD `E:\SOFTWARE\tNetKit` khi tCleanKit nằm ở `E:\SOFTWARE\tCleanKit`) hoặc `…\tinsoftware\<Tên>`. Thư mục
  đã có tệp khác thì hỏi cài vào thư mục con. App đã có thì có thêm **Di chuyển…**: chép cả thư mục cài sang chỗ mới, kiểm tra đủ tệp rồi
  mới xoá chỗ cũ, sửa lối tắt Desktop / Start menu (app đó tự sửa phần riêng lần mở đầu ở chỗ mới).
  Cuối trang: **Trình duyệt – extension tKit tinsoftware** – bấm **KẾT NỐI TRÌNH DUYỆT** để extension tKit tinsoftware (Chrome, Edge,
  Brave, Cốc Cốc, Firefox) gọi được tCleanKit trên máy này (chỉ ghi cho tài khoản của bạn, không cần quyền quản trị, không mở cổng mạng);
  **Gỡ kết nối** để bỏ. Nút trong popup của extension: **Quét nhanh rác** (chỉ đọc, tối đa ~10 giây, các nhóm đang chọn – trừ Docker /
  lệnh hệ thống), **Dọn rác máy tính** (mở tCleanKit ở thẻ Dọn dẹp), **Dọn bộ nhớ đệm trình duyệt** (mở Dọn tuỳ chọn lọc nhóm Trình duyệt);
  popup cũng hiện lần dọn / lần quét gần nhất. **Extension không xoá gì** – bạn chọn & bấm Dọn trong cửa sổ tCleanKit như thường
  (vào cách ly, hoàn tác được). Di chuyển… tCleanKit tự ghi lại đường dẫn cho trình duyệt đã kết nối. Dòng lệnh:
  `tCleanKit-cli --browser-status | --browser-install [chrome,edge,…] | --browser-uninstall [ds]`.
- **Bản quyền & cập nhật** (giống mọi app tKit): trạng thái Pro, **Kích hoạt Pro…**, **Mua bản quyền** (máy không có Internet:
  Kích hoạt Pro hiện "Mã máy này" – lấy mã ở tbox.tinsoftware.net/activate bằng điện thoại hoặc máy khác); **cập nhật** – tự kiểm
  tra bản mới, tự tải & khởi động lại, **Kiểm tra bản mới**, số bản đang dùng; **Nâng cao**: dọn bản cũ, proxy; **bộ quy tắc dọn**
  (tự tải bộ mới mỗi 7 ngày ở nền – thêm đường dẫn rác của ứng dụng mới mà không cần cập nhật app; bộ tải về được kiểm tra trước,
  bộ nào có đường dẫn trỏ vào gốc ổ, thư mục người dùng, Tài liệu, Màn hình nền, Windows… bị từ chối cả bộ).
  **Thư mục cài:** nơi tCleanKit đang nằm (bản portable: cấu hình đi theo thư mục này) · **Mở thư mục** · **Di chuyển…** – chép cả thư
  mục cài sang chỗ mới (giữ cấu hình, giấy phép, dữ liệu portable, vùng cách ly), mở lại tCleanKit ở đó rồi xoá chỗ cũ; tự sửa lối tắt,
  lịch dọn tự động, trợ lý AI (MCP) đã thêm. Đang quét / dọn thì đợi xong rồi di chuyển.

## 11. Mức an toàn & những gì không đụng tới

| Mức | Ý nghĩa | Cách dọn mặc định |
|---|---|---|
| **An toàn** | Bộ nhớ đệm, tệp tạm – ứng dụng tự tạo lại khi cần. | Xoá hẳn |
| **Cân nhắc** | Mất ít tiện lợi: phải tải lại (cache Windows Update, model đã tải), mất hình thu nhỏ, Thùng rác. | Cách ly 7 ngày |
| **Chuyên gia** | Chỉ dọn khi hiểu rõ: Windows.old, Prefetch, model LM Studio, nhật ký Exchange. | Cách ly 7 ngày |

tCleanKit **không bao giờ**:

- dọn **registry** ("sửa lỗi registry" không làm máy nhanh hơn và có thể làm hỏng Windows – Microsoft không hỗ trợ việc này);
- tắt dịch vụ, xoá điểm khôi phục, chỉnh driver; **tự gỡ** phần mềm – chỉ gỡ khi **bạn bấm Gỡ cài đặt**, và luôn bằng **trình gỡ
  chính thức** của phần mềm / Windows (mục 8); tệp còn sót dọn vào cách ly, registry còn sót chỉ báo; ứng dụng cài sẵn chỉ gỡ khi
  bạn bấm, bằng `Remove-AppxPackage` cho tài khoản hiện tại, cài lại được từ Microsoft Store (mục 8);
- đụng **tài liệu, ảnh, tin nhắn, mật khẩu, cookie, lịch sử, dấu trang** trình duyệt;
- xoá tệp đang mở, tệp mới hơn tuổi tối thiểu của quy tắc (kiểm tra **lại lúc dọn**, không chỉ lúc quét), tệp trong **danh sách loại
  trừ** (cả ở Dự án ít dùng và tệp còn sót), đi theo **liên kết thư mục** (symlink / junction) ra ngoài thư mục của quy tắc;
- xoá **thư mục rỗng có sẵn** của bạn – chỉ gỡ thư mục vừa trống vì tệp rác trong đó được dọn;
- **tự chạy quyền quản trị** – chỉ nâng quyền khi bạn bấm **Chạy quyền quản trị** (qua hộp thoại UAC của Windows);
- gửi kết quả quét về tinsoftware – mọi thứ chạy và lưu **trên máy này**.

## 12. Lịch dọn tự động & máy chủ

**Lịch dọn tự động** (Pro) – Cài đặt › Lịch tự động: chọn hằng ngày / tuần / tháng, giờ chạy, chỉ khi máy rảnh, chỉ khi cắm sạc,
chỉ khi ổ hệ thống còn dưới N% trống → **Đặt lịch**. Hệ điều hành tự chạy `tCleanKit-cli --auto` (Windows **Task Scheduler** –
thư mục `tinsoftware`, Linux **systemd** user timer, macOS **launchd**) – không cần mở app. Lịch tự động **chỉ dọn mục An toàn
đang chọn**, ghi lịch sử như lần dọn tay.

**Gói máy chủ** (Pro, nhóm Máy chủ) cho Windows Server / RDS: tệp tạm & cache trình duyệt của **mọi người dùng** (máy chủ
Remote Desktop), nhật ký IIS cũ hơn 30 ngày, ERRORLOG cũ của SQL Server, dọn WSUS (`Invoke-WsusServerCleanup`), báo cáo nhật ký
giao dịch Exchange (chỉ báo – dọn đúng cách bằng sao lưu đầy đủ). Chạy với quyền quản trị.

## 13. Trợ lý AI (MCP)

tCleanKit có **máy chủ MCP** (Model Context Protocol) để Claude Desktop, VS Code, Cursor… xem tình trạng ổ đĩa, quét rác, giải
thích quy tắc, kho model AI, phần mềm cũ, lịch sử dọn – ngay trong cuộc trò chuyện. Trợ lý AI tự chạy `tCleanKit-cli --mcp`, không
cần mở app.

**Cách nhanh:** Cài đặt › Trợ lý AI (MCP) › bấm **THÊM VÀO MỌI TRỢ LÝ AI CÓ TRÊN MÁY**. tCleanKit tự ghi đúng tệp cấu hình của
Claude Desktop (cả bản cài từ Microsoft Store), Claude Code, Cursor, Windsurf, Antigravity, Gemini CLI, VS Code (Copilot), Cline,
Codex và LM Studio – chỉ những trợ lý có trên máy. Trước khi sửa, tệp cũ được sao lưu thành `<tệp>.bak-tck-<thời gian>`; các mục
khác giữ nguyên; tệp hỏng vì dán thêm khối `{ }` thứ hai hoặc dán nhầm vào `"preferences"` được tự sửa. Mỗi trợ lý một dòng
trạng thái (*không thấy trên máy* · *có trên máy, chưa thêm* · **đã thêm** · *cấu hình lỗi*) với nút **Thêm / sửa** và **Gỡ**.
Xong thì **thoát hẳn** trợ lý AI (Claude Desktop: chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại.

**Tự sửa tay:** cùng trang có đoạn cấu hình (đường dẫn đúng máy này) + **Sao chép cấu hình** để dán vào `claude_desktop_config.json`
(Claude Desktop › Settings › Developer › Edit Config), lệnh `claude mcp add --scope user tcleankit -- "<tCleanKit-cli>" --mcp` cho
Claude Code và `.vscode/mcp.json` cho VS Code. Dòng lệnh: `--mcp-clients`, `--mcp-install <tên|all>`, `--mcp-uninstall <tên|all>`.

Hỏi thử: *"Máy tôi có bao nhiêu rác? Mục nào an toàn để dọn?"* · *"Kho model Ollama chiếm bao nhiêu, có model trùng không?"*

Dọn qua trợ lý AI luôn **2 bước**: trợ lý gọi `plan_clean` → nhận kế hoạch kèm **mã xác nhận 6 số** (hết hạn sau 10 phút) → bạn
đồng ý thì trợ lý mới gọi `clean_confirm` với đúng mã đó. Tắt **Cho trợ lý AI dọn & hoàn tác** thì trợ lý chỉ xem. Dữ liệu chỉ
đi tới trợ lý AI bạn dùng, không qua tinsoftware.

## 14. Bản dòng lệnh

`tCleanKit-cli` (Windows `tCleanKit-cli.exe`) làm được mọi việc của app: quét, dọn, hoàn tác, Zalo, model AI, phần mềm cũ, lịch,
MCP. Xem **Hướng dẫn dòng lệnh** (nút ở đầu cửa sổ Hướng dẫn).

```
tCleanKit-cli --scan
tCleanKit-cli --clean --yes
tCleanKit-cli --history
tCleanKit-cli --undo 20261215-093000
```

## 15. Xử lý sự cố

- **Mục ghi "cần quyền quản trị"**: Windows – bấm **Chạy quyền quản trị** trên thanh đầu (hoặc chuột phải `tCleanKit.exe` › Run as administrator). Linux – `sudo tCleanKit-cli --clean …`.
- **Mục ghi "đóng … trước"**: ứng dụng đang mở giữ tệp – đóng ứng dụng (cả biểu tượng ở khay hệ thống) rồi **Quét lại**.
- **Dọn xong ổ vẫn đầy**: phần vào **cách ly** chưa giải phóng chỗ cho tới khi xả (thẻ Lịch sử & cách ly › Xả cách ly). Xem thêm
  thẻ AI & Lập trình (model AI, ổ ảo WSL) và Zalo – thường là phần lớn nhất. Tìm tệp lớn theo thư mục: dùng **tFolderAudit**.
- **Bỏ qua nhiều tệp**: tệp đang được dùng, hoặc bị khoá bởi phần mềm diệt virus – bình thường, lần sau dọn tiếp.
- **Phần mềm diệt virus cảnh báo**: app xoá nhiều tệp trong thời gian ngắn – chọn Cho phép. Bản phát hành chính thức tải từ
  GitHub Releases của tinsoftware, có mã SHA-256.

## 16. Câu hỏi thường gặp

- **Xoá cache trình duyệt có bị đăng xuất không?** Không – tCleanKit chỉ xoá thư mục *Cache / Code Cache / GPUCache*, không xoá
  cookie, mật khẩu, lịch sử.
- **Bao lâu nên dọn một lần?** Máy văn phòng: 1 lần / tháng là đủ. Cache tự lớn lại khi dùng – dọn quá thường xuyên còn làm trình
  duyệt, ứng dụng chậm hơn lúc đầu.
- **Dọn rác có làm máy nhanh hơn?** Chủ yếu là **lấy lại dung lượng**. Máy chỉ nhanh hơn rõ khi ổ hệ thống **gần đầy** (dưới 10–15%
  trống) – lúc đó Windows không còn chỗ cho bộ nhớ ảo, cập nhật.
- **Có dọn registry không?** Không, và không nên dùng công cụ nào làm việc đó – mục 11.
- **Có cần tắt tCleanKit chạy nền?** tCleanKit không chạy nền. Lịch tự động do hệ điều hành gọi bản dòng lệnh rồi thoát.

## 17. Bản quyền Pro

Miễn phí mãi mãi: quét & dọn tay mọi nhóm rác (trừ nhóm Máy chủ), cách ly & hoàn tác, Zalo, phần mềm cũ, MCP chỉ xem, bản dòng
lệnh. **Pro** (dùng thử 30 ngày): lịch dọn tự động, gói máy chủ (RDS, IIS, SQL Server, WSUS, Exchange), gộp model AI trùng, cho
trợ lý AI dọn & hoàn tác, báo cáo sạch (không ghi tên tCleanKit – mục 9). Bản quyền tKit dùng chung giữa các app tinsoftware. Kích hoạt ở Cài đặt › Bản quyền & cập nhật › **Kích
hoạt Pro…** hoặc `tCleanKit-cli --activate <mã>`.

- **Mã lẻ tCleanKit** – mã ngắn `TCK-XXXX-XXXX-XXXX-XXXX` (kích hoạt online, máy chủ đếm số máy) hoặc mã dài `TCK1-…` / tệp
  `.lic` (không cần mạng). Chỉ mở tCleanKit; có gói vĩnh viễn hoặc theo năm.
- **Mã trọn bộ tKit** (*tKit Trọn bộ* – `TKS-…` / `TKS1-…`): **một mã mở Pro mọi app tKit** (tFolderAudit, tNetKit, tVideoAuto,
  tCleanKit và cả app ra sau). Chỉ bán theo năm; số máy đếm **theo máy** – một máy dùng nhiều app tKit vẫn tính 1 chỗ. Kích hoạt
  ở **một** app, các app tKit khác trên máy tự nhận (mã lưu ở kho chung `%APPDATA%\tinsoftware\tkit.lic` · `~/.config/tinsoftware/tkit.lic`).
  Gỡ mã trọn bộ = gỡ khỏi cả máy. Cài đặt › Bản quyền & cập nhật ghi "Pro – tKit Trọn bộ · <tổ chức> · N máy · hạn …" và dòng
  **Áp dụng cho**. Dùng thử 30 ngày và danh sách tính năng Pro vẫn riêng từng app.
