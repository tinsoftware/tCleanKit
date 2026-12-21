# tCleanKit – bản web

**https://tcleankit.tinsoftware.net** (vi `/`, en `/en`) – Cẩm nang tự dọn máy tính + "Có nên gỡ" ứng dụng Windows cài sẵn.
Cloudflare Worker, mọi trang dựng sẵn trên Worker (tốt cho SEO), trình duyệt chỉ chạy `public/app.js` (tìm nhanh bỏ dấu, lọc hệ điều hành,
sáng / tối, nút chép lệnh; trang Quét thư mục nạp thêm `public/scan.js`). Dọn thật (quét, cách ly, hoàn tác, gỡ ứng dụng): bản máy tính – https://tinsoftware.net/app/tcleankit.

| Đường dẫn (vi · en) | Trang |
|---|---|
| `/` · `/en` | Trang chủ: tìm nhanh, mọi quy tắc theo nhóm, ứng dụng cài sẵn theo lời khuyên, hỏi đáp |
| `/quet` · `/en/scan` | **Quét thư mục** người dùng chọn – chỉ đọc tên / cỡ / ngày sửa trên trình duyệt (`public/scan.js`, lõi `public/junk.js`): rác dựng lại được của dự án lập trình (cần tệp đánh dấu bên cạnh), dự án ít dùng, bộ cài & ảnh đĩa, tải dở, tệp nén đã giải nén, kết xuất khi lỗi, rác hệ thống, nhật ký lớn; CSV. Không xoá gì; không lặp tFolderAudit web (dung lượng, tệp lớn, tệp trùng) |
| `/blog` · `/blog/<slug>` · `/blog/cat/<chủ đề>` · `/en/blog` · `/en/blog/<slug>` · `/en/blog/cat/<topic>` | **Blog** (đường dẫn theo TS-SKILL mục 5 – `cat` chung, cũ `/chuyen-muc/` · `/category/` → 301): bài hướng dẫn SEO theo chuyên mục – nội dung `src/articles.js`, trang `src/artpage.js` (TechArticle + FAQPage + BreadcrumbList). Slug ngôn ngữ kia → 301; không có → 404. Mỗi bài liên kết cẩm nang (`rules`) và bài liên quan (`rel`); trang cẩm nang hiện bài có nhắc tới nó; trang chủ có mục Bài viết. Thêm bài: thêm mục `ARTICLES` – test kiểm tra đủ trường, slug, độ dài (tiêu đề ≤ 70, mô tả 90–165) |
| `/don-dep/<slug>` · `/en/clean/<slug>` | Một loại rác: nằm ở đâu, mức an toàn, cách tự dọn bằng tay, lưu ý (slug = id quy tắc, `.` → `-`) |
| `/co-nen-go/<id>` · `/en/should-i-remove/<id>` | Một ứng dụng cài sẵn: Gỡ được / Cân nhắc / Nên giữ, vì sao, cách gỡ (Cài đặt, tCleanKit, PowerShell – **chỉ tài khoản hiện tại**, không `-AllUsers`) |
| `/robots.txt`, `/sitemap.xml`, `/llms.txt`, `/ads.txt`, `/api/v1/status` | – |
| `/privacy`, `/terms` | chuyển sang trang tCleanKit trên tinsoftware.net |

Mục không còn (đổi id / bỏ khỏi bộ quy tắc) → chuyển về trang chủ cùng ngôn ngữ.

## Dữ liệu dùng chung với bản máy tính

`src/data.js` **tự sinh** từ `../data/rules.json` (bộ quy tắc dọn) + `../data/sysapps.json` (danh mục ứng dụng cài sẵn – thẻ Hệ thống):

```bash
cd web
node scripts/sync-data.mjs           # sau khi sửa data/*.json
node scripts/sync-data.mjs --check   # CI: báo lỗi nếu chưa khớp
```

Chữ giao diện (vi / en) trong `T` của `src/page.js`. Ảnh chia sẻ `public/og-vi.png`, `og-en.png`: `python3 scripts/og.py`.
Biểu tượng Lucide `public/icons.js` (lucide-static, bỏ thẻ `<svg>` ngoài).

## Chạy & kiểm thử

```bash
cd web
npm test              # node --test test/*.test.js – không cần mạng (cấu hình quản trị đưa qua env.TCK_BASIC)
npx wrangler dev      # http://localhost:8787
```

## Triển khai (Cloudflare)

1. Workers & Pages › Create › Worker tên **`tcleankit`** (trùng `name` trong `wrangler.jsonc`).
2. Worker › Settings › Builds › Connect repo **tinsoftware/tCleanKit**: nhánh `main`, *Root directory* `web/`, *Deploy command* `npx wrangler deploy`.
3. Tên miền: `wrangler.jsonc` khai báo custom domain `tcleankit.tinsoftware.net` – lần triển khai đầu tự tạo bản ghi DNS & chứng chỉ.
4. Cấu hình quản trị (SEO, noindex, ads.txt, mã chèn, khu vực chèn) đọc từ `GET https://tvietcalendar.tinsoftware.net/api/site?id=tck`
   (bên tVietCalendar cần thêm mục `tck`; chưa có thì dùng mặc định).
5. **Đã công khai:** `PUBLIC = true` trong `src/page.js` → trang index được, robots mở, sitemap đủ trang (noindex vẫn bật được từ
   Quản trị). Đổi về `false` → mọi trang `noindex`, robots chặn hết, sitemap trống.

An toàn: CSP chỉ `'self'` (mở thêm máy chủ khi mã chèn quản trị cần), không script nội tuyến (cấu hình cho `app.js` qua
`<script type="application/json" id="cfg">`), không gọi API ngoài từ trình duyệt, không lưu gì ngoài cookie `ts_theme`.
