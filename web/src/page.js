// tCleanKit web – cẩm nang tự dọn máy tính + "có nên gỡ" ứng dụng Windows cài sẵn. Mọi trang dựng sẵn trên Worker (tốt cho SEO),
// trình duyệt chỉ chạy /app.js (tìm nhanh, lọc hệ điều hành, sáng / tối). Dữ liệu: src/data.js (tự sinh từ ../data/*.json – dùng chung
// với bản máy tính). Chữ giao diện trong T; chữ của app.js truyền qua <script type="application/json" id="cfg"> (CSP không cho script nội tuyến).
//   vi: /  · /don-dep/<slug> · /co-nen-go/<id>        en: /en · /en/clean/<slug> · /en/should-i-remove/<id>
import { ic } from '../public/icons.js';
import { DATA } from './data.js';
import { DIR_RULES, FILE_RULES } from '../public/junk.js';
import { TOPICS, ARTICLES, ART_UI, ART_DATE, artPath, topicPath } from './articles.js';

export const INTRO_URL = 'https://tinsoftware.net/app/tcleankit';
export const INTRO_URL_EN = 'https://tinsoftware.net/en/app/tcleankit';
export const SITE = 'https://tcleankit.tinsoftware.net';
export const VERSION = '0.1.0';
// Đã công khai: index theo cấu hình Quản trị (tVietCalendar api/site?id=tck – noindex vẫn tắt được từ đó). false → luôn noindex.
export const PUBLIC = true;
export const CSP = "default-src 'self'; img-src 'self' data:; style-src 'self' 'unsafe-inline'; font-src 'self'; script-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'; object-src 'none'";
export const OS = ['win', 'mac', 'linux'];
export const LEVELS = ['remove', 'consider', 'keep'];
const LEVEL_ICON = { remove: 'circle-check', consider: 'circle-alert', keep: 'lock' };
const RISK_ICON = ['shield-check', 'triangle-alert', 'shield-alert'];
export const PATHS = {
  vi: { rule: '/don-dep/', app: '/co-nen-go/', home: '/', scan: '/quet' },
  en: { rule: '/en/clean/', app: '/en/should-i-remove/', home: '/en', scan: '/en/scan' },
};

export const T = {
  vi: {
    lang: 'vi',
    title: 'Cẩm nang dọn máy tính: tệp tạm, bộ nhớ đệm, có nên gỡ ứng dụng cài sẵn | tCleanKit',
    desc: 'Hướng dẫn tự dọn máy tính Windows, macOS, Linux: tệp tạm, bộ nhớ đệm trình duyệt, Zalo, Telegram, Discord, cache AI và lập trình – cái nào xoá an toàn, nằm ở đâu, dọn bằng tay thế nào. Có nên gỡ Clipchamp, Copilot, Xbox, McAfee…?',
    keywords: 'dọn máy tính, dọn rác máy tính, xoá tệp tạm, xoá file temp, dọn ổ C, xoá cache chrome, xoá cache zalo, giải phóng dung lượng, có nên gỡ ứng dụng windows, gỡ clipchamp, gỡ copilot, tCleanKit',
    sub: 'Cẩm nang',
    h1: 'Cẩm nang tự dọn máy tính',
    lead: 'Mỗi loại rác: nằm ở đâu, xoá có an toàn không, cách tự dọn bằng công cụ có sẵn của hệ điều hành – và nên gỡ ứng dụng Windows cài sẵn nào. Muốn dọn hết một lần, có cách ly và hoàn tác: dùng bản máy tính tCleanKit.',
    langBtn: 'English', theme: 'Sáng / tối', about: 'Giới thiệu tCleanKit',
    search: 'Tìm: Zalo, Chrome, tệp tạm, Copilot…', all: 'Tất cả', noHit: 'Không tìm thấy mục nào – thử từ khác.',
    os: { win: 'Windows', mac: 'macOS', linux: 'Linux' },
    guideH: 'Dọn gì, ở đâu', guideLead: '{n} loại rác, xếp theo nhóm. Bấm một mục để xem đường dẫn và cách tự dọn.',
    appsH: 'Có nên gỡ ứng dụng Windows cài sẵn?',
    appsLead: 'Lời khuyên cho từng ứng dụng đi kèm Windows 10 / 11 hoặc do hãng máy cài sẵn. Nói thật: gỡ thường chỉ lấy lại vài trăm MB – lợi ích chính là menu Start gọn, bớt thông báo và tiến trình chạy nền.',
    level: { remove: 'Gỡ được', consider: 'Cân nhắc', keep: 'Nên giữ' },
    levelD: { remove: 'Không ảnh hưởng gì nếu bạn không dùng.', consider: 'Gỡ được, nhưng đọc lời khuyên trước – có thể bạn đang dùng.', keep: 'Windows hoặc tính năng khác cần – không nên gỡ.' },
    risk: ['An toàn', 'Cân nhắc', 'Chuyên gia'],
    riskD: ['Bộ nhớ đệm, tệp tạm – ứng dụng tự tạo lại khi cần. Xoá không mất dữ liệu.', 'Mất ít tiện lợi: phải tải lại, mất hình thu nhỏ, mất thứ trong Thùng rác… Đọc kỹ trước khi xoá.', 'Chỉ dọn khi hiểu rõ – có thể mất khả năng quay về bản cũ hoặc dữ liệu chẩn đoán.'],
    crumbs: 'Cẩm nang',
    where: 'Nằm ở đâu', files: 'Chỉ các tệp', how: 'Cách tự dọn bằng tay', notes: 'Lưu ý', related: 'Cùng nhóm',
    closeNote: 'Đóng {apps} trước khi dọn – tệp đang mở không xoá được.',
    adminNote: 'Cần quyền quản trị (Windows: chạy với quyền Administrator; Linux / macOS: sudo).',
    ageNote: 'tCleanKit chỉ dọn tệp cũ hơn {n} ngày – tệp mới có thể đang được dùng.',
    proNote: 'Mục dành cho máy chủ – tCleanKit dọn ở bản Pro.',
    cmdNote: 'Lệnh dọn chính thức (tCleanKit chạy đúng lệnh này):',
    reportNote: 'tCleanKit chỉ báo dung lượng mục này, không tự xoá – làm theo cách tự dọn.',
    recycleNote: 'Dọn qua chức năng Dọn sạch Thùng rác của hệ điều hành.',
    ruleTitle: '{name} ({os}): có nên xoá? | tCleanKit',
    ruleDesc: '{desc} Mức: {risk}. Đường dẫn và cách tự dọn trên {os}.',
    appTitle: 'Có nên gỡ {name}? | tCleanKit',
    appH1: 'Có nên gỡ {name}?',
    appDesc: '{name} – {level}: {why}',
    advice: 'Lời khuyên', pkg: 'Tên gói (Appx)', removeH: 'Cách gỡ',
    rm1: 'Cài đặt › Ứng dụng › Ứng dụng đã cài đặt → tìm {name} → ⋯ → Gỡ cài đặt.',
    rm2: 'Hoặc tCleanKit › Phần mềm › Ứng dụng cài sẵn: xem lời khuyên mọi ứng dụng trên máy cùng lúc, chọn rồi bấm Gỡ cho tài khoản này.',
    rm3: 'Hoặc PowerShell – chỉ gỡ cho tài khoản đang đăng nhập:',
    reinstall: 'Cài lại: mở Microsoft Store, tìm "{name}" → Tải về.',
    keepH: 'Vì sao nên giữ', keepNote: 'tCleanKit không cho gỡ mục này.',
    wildNote: 'Tên gói khác nhau theo hãng / phiên bản – kiểm tra tên đúng trên máy bằng tCleanKit hoặc Get-AppxPackage.',
    sameLevel: 'Cùng lời khuyên', allApps: 'Xem tất cả ứng dụng cài sẵn', allRules: 'Xem cả cẩm nang',
    deskH: 'Dọn hết một lần bằng tCleanKit',
    desk: [
      'Quét chỉ đọc hơn 70 loại rác: hệ thống, trình duyệt, Zalo / Telegram / Discord, game, AI & lập trình – thấy dung lượng trước khi dọn',
      'Mục Cân nhắc / Chuyên gia vào cách ly 7 ngày – hoàn tác được; bỏ qua ứng dụng đang mở',
      'Không dọn registry, không đụng tài liệu, ảnh, tin nhắn, mật khẩu, cookie, lịch sử trình duyệt',
      'Thêm: chuyển dữ liệu lớn sang ổ khác, nén thư mục, gỡ phần mềm kèm tệp còn sót, ứng dụng cài sẵn, khởi động cùng máy',
    ],
    deskBtn: 'TẢI tCleanKit', deskNote: 'Windows · macOS · Linux · có bản miễn phí',
    plat: 'Có trên',
    faqH: 'Hỏi đáp',
    faq: [
      ['Xoá tệp tạm (%temp%) có an toàn không?', 'Có, với tệp cũ: ứng dụng tự tạo lại khi cần. Tệp đang dùng thì Windows báo không xoá được – bấm Bỏ qua. tCleanKit chỉ xoá tệp tạm cũ hơn 1 ngày và tự bỏ qua tệp đang mở.'],
      ['Có nên dùng công cụ "dọn registry" không?', 'Không. Dọn registry không làm máy nhanh hơn và có thể làm hỏng Windows – Microsoft không hỗ trợ việc này. tCleanKit không dọn registry.'],
      ['Xoá bộ nhớ đệm trình duyệt có mất mật khẩu không?', 'Không. Bộ nhớ đệm (cache) khác với cookie, mật khẩu, lịch sử, dấu trang. Cẩm nang này và tCleanKit chỉ nói tới bộ nhớ đệm – những thứ còn lại không bị đụng tới.'],
      ['Bản web có dọn máy được không?', 'Không. Trình duyệt không được phép đọc thư mục hệ thống, bộ nhớ đệm của ứng dụng hay chạy lệnh dọn. Trang này hướng dẫn tự dọn bằng tay; dọn tự động có cách ly và hoàn tác: dùng bản máy tính tCleanKit.'],
      ['Gỡ ứng dụng cài sẵn có lấy lại nhiều dung lượng không?', 'Thường chỉ vài trăm MB. Lợi ích chính là menu Start gọn hơn, bớt thông báo và tiến trình chạy nền. Bản cập nhật lớn của Windows đôi khi cài lại vài ứng dụng.'],
      ['Có mất phí không?', 'Cẩm nang miễn phí. tCleanKit có bản miễn phí đầy đủ chức năng dọn cơ bản.'],
    ],
    privacy: 'Chính sách riêng tư', terms: 'Điều khoản',
    credit: 'Biểu tượng: Lucide (ISC) · Dữ liệu dùng chung với bản máy tính tCleanKit',
    updated: 'Cập nhật bộ quy tắc: {d}',
    navGuide: 'Cẩm nang', navScan: 'Quét thư mục', navBlog: 'Blog',
    scanTitle: 'Quét thư mục tìm rác: node_modules, dự án cũ, bộ cài, tệp tải dở | tCleanKit',
    scanDesc: 'Chọn thư mục Tải về, thư mục dự án hay ổ USB – tìm rác dựng lại được của dự án lập trình (node_modules, target, build, .venv…), dự án lâu không đụng tới, bộ cài cũ, tệp tải dở, tệp nén đã giải nén. Chạy ngay trên trình duyệt, không tải tệp lên.',
    scanKw: 'xoá node_modules, dọn dự án lập trình, tìm file cài đặt cũ, dọn thư mục tải về, tệp tải dở crdownload, dọn ổ USB, tCleanKit',
    scanH1: 'Quét thư mục tìm rác',
    scanLead: 'Chọn thư mục Tải về, thư mục chứa dự án hay ổ USB: tìm rác dựng lại được của dự án lập trình, dự án đã lâu không đụng tới, bộ cài cũ, tệp tải dở, tệp nén đã giải nén.',
    scanPriv: 'Chạy hoàn toàn trên trình duyệt – tên và nội dung tệp không gửi đi đâu. Chỉ đọc tên, cỡ, ngày sửa; không mở tệp, không xoá gì.',
    scanTfa: 'Muốn xem thư mục nào chiếm nhiều chỗ, tệp lớn nhất, tệp trùng: dùng',
    scanWhatH: 'Tìm những gì', scanDirsH: 'Rác dựng lại được của dự án lập trình', scanFilesH: 'Tệp rác',
    scanDirsNote: 'Chỉ nhận khi có tệp đánh dấu bên cạnh (VD node_modules cạnh package.json, target cạnh Cargo.toml) – thư mục tên "build" của bạn không bị nhận nhầm.',
    scanFaq: [
      ['Trang này có xoá tệp của tôi không?', 'Không. Trang chỉ đọc tên, cỡ và ngày sửa để phân loại – không mở nội dung, không xoá, không gửi gì lên máy chủ. Xoá là việc của bạn, theo đường dẫn hoặc lệnh dọn chính thức kèm theo.'],
      ['Xoá node_modules có sao không?', 'Không mất mã nguồn – chỉ là thư viện tải về. Khi làm lại dự án chạy npm install (yarn / pnpm install) để tải lại. Với dự án đã lâu không đụng tới, đây thường là chỗ lấy lại nhiều dung lượng nhất.'],
      ['Trình duyệt nào dùng được?', 'Chrome, Edge, Opera trên máy tính chọn thư mục nhanh nhất. Firefox, Safari dùng ô chọn thư mục kiểu tải lên (vẫn không gửi tệp đi). Điện thoại chưa hỗ trợ chọn thư mục.'],
    ],
    app: { noHit: 'Không tìm thấy mục nào – thử từ khác.', copy: 'Chép', copied: 'Đã chép',
      pick: 'CHỌN THƯ MỤC', rescan: 'Quét lại', stop: 'Dừng', reading: 'Đang đọc', nFiles: '{n} tệp', nFile: '{n} tệp', stopped: 'Đã dừng – kết quả mới một phần.',
      stFiles: 'Đã đọc', stSize: 'Tổng dung lượng', stSafe: 'Rác an toàn', stConsider: 'Cần cân nhắc', unread: '{n} mục không đọc được',
      projH: 'Dự án lập trình', projLead: 'Thư mục dựng lại được, gộp theo dự án. "Ít dùng" = không sửa tệp nào (ngoài các thư mục đó) quá thời gian bạn chọn – thường là chỗ lấy lại nhiều nhất.',
      staleSel: 'Ít dùng nếu không sửa từ', months: '{n} tháng', stale: 'Ít dùng', lastEdit: 'Sửa lần cuối', never: 'không rõ',
      colPath: 'Đường dẫn', colSize: 'Dung lượng', colDate: 'Ngày sửa', colKind: 'Loại', more: '… và {n} mục khác (có đủ trong CSV)',
      noJunk: 'Không thấy rác theo các quy tắc – thư mục gọn gàng!', csv: 'Tải CSV',
      delNote: 'Trang web không xoá tệp. Xoá bằng Explorer / Finder theo đường dẫn, hoặc chạy lệnh dọn chính thức trong thư mục dự án. Dọn rác hệ thống & ứng dụng có cách ly, hoàn tác: bản máy tính tCleanKit.',
      noPick: 'Trình duyệt này không chọn được thư mục (thường gặp trên điện thoại). Hãy dùng Chrome / Edge / Firefox trên máy tính.',
      risk: ['An toàn', 'Cân nhắc'], root: 'thư mục gốc' },
  },
  en: {
    lang: 'en',
    title: 'PC cleanup guide: temp files, caches, which preinstalled apps to remove | tCleanKit',
    desc: 'How to clean up Windows, macOS and Linux by hand: temp files, browser caches, Telegram, Discord, AI and developer caches – what is safe to delete, where it lives, how to clean it. Should you remove Clipchamp, Copilot, Xbox, McAfee…?',
    keywords: 'pc cleanup, clean up computer, delete temp files, free up disk space, clear chrome cache, clean c drive, should i remove windows apps, remove clipchamp, remove copilot, bloatware, tCleanKit',
    sub: 'Guide',
    h1: 'Do-it-yourself PC cleanup guide',
    lead: 'For each kind of junk: where it lives, whether it is safe to delete, how to clean it with the tools your OS already has – and which preinstalled Windows apps to remove. To clean everything in one go, with quarantine and undo, use the tCleanKit desktop app.',
    langBtn: 'Tiếng Việt', theme: 'Light / dark', about: 'About tCleanKit',
    search: 'Search: Chrome, temp files, Copilot…', all: 'All', noHit: 'Nothing found – try another word.',
    os: { win: 'Windows', mac: 'macOS', linux: 'Linux' },
    guideH: 'What to clean, and where', guideLead: '{n} kinds of junk, by group. Open one to see its paths and how to clean it.',
    appsH: 'Should you remove preinstalled Windows apps?',
    appsLead: 'Advice for each app that ships with Windows 10 / 11 or was added by the PC maker. To be honest: removing them usually frees only a few hundred MB – the real benefit is a tidier Start menu, fewer notifications and background processes.',
    level: { remove: 'Removable', consider: 'Review', keep: 'Keep' },
    levelD: { remove: 'No side effects if you don\u2019t use it.', consider: 'Removable, but read the advice first – you may be using it.', keep: 'Windows or other features need it – don\u2019t remove it.' },
    risk: ['Safe', 'Review', 'Expert'],
    riskD: ['Caches and temp files – apps recreate them when needed. Deleting loses no data.', 'Small loss of convenience: re-downloads, lost thumbnails, emptied Recycle Bin… Read carefully first.', 'Only if you understand it – you may lose the ability to roll back or diagnostic data.'],
    crumbs: 'Guide',
    where: 'Where it lives', files: 'Only files', how: 'How to clean it by hand', notes: 'Notes', related: 'Same group',
    closeNote: 'Close {apps} first – files in use cannot be deleted.',
    adminNote: 'Needs admin rights (Windows: run as Administrator; Linux / macOS: sudo).',
    ageNote: 'tCleanKit only cleans files older than {n} days – newer ones may be in use.',
    proNote: 'Server item – tCleanKit cleans it in the Pro edition.',
    cmdNote: 'Official cleanup command (tCleanKit runs exactly this):',
    reportNote: 'tCleanKit only reports the size of this item and never deletes it – follow the manual steps.',
    recycleNote: 'Cleaned with the operating system\u2019s own Empty Recycle Bin / Trash.',
    ruleTitle: '{name} ({os}): safe to delete? | tCleanKit',
    ruleDesc: '{desc} Level: {risk}. Paths and manual cleanup on {os}.',
    appTitle: 'Should I remove {name}? | tCleanKit',
    appH1: 'Should you remove {name}?',
    appDesc: '{level}: {why}',
    advice: 'Advice', pkg: 'Package name (Appx)', removeH: 'How to remove it',
    rm1: 'Settings › Apps › Installed apps → find {name} → ⋯ → Uninstall.',
    rm2: 'Or tCleanKit › Software › Preinstalled apps: see advice for every app on the PC at once, select it and press Remove for this account.',
    rm3: 'Or PowerShell – removes it for the signed-in account only:',
    reinstall: 'To reinstall: open Microsoft Store, search for "{name}" → Get.',
    keepH: 'Why you should keep it', keepNote: 'tCleanKit does not allow removing this item.',
    wildNote: 'Package names vary by maker / version – check the exact name on your PC with tCleanKit or Get-AppxPackage.',
    sameLevel: 'Same advice', allApps: 'See all preinstalled apps', allRules: 'See the whole guide',
    deskH: 'Clean everything at once with tCleanKit',
    desk: [
      'Read-only scan of 70+ kinds of junk: system, browsers, Telegram / Discord, games, AI & developer caches – see the size before cleaning',
      'Review / Expert items go to a 7-day quarantine – undoable; apps that are open are skipped',
      'Never cleans the registry, never touches documents, photos, messages, passwords, cookies or browsing history',
      'Plus: move big app data to another drive, compress folders, uninstall software with leftovers, preinstalled apps, startup apps',
    ],
    deskBtn: 'GET tCleanKit', deskNote: 'Windows · macOS · Linux · free edition available',
    plat: 'Available on',
    faqH: 'FAQ',
    faq: [
      ['Is it safe to delete temp files (%temp%)?', 'Yes, for older files: apps recreate them when needed. Files in use make Windows say they cannot be deleted – click Skip. tCleanKit only deletes temp files older than 1 day and skips files that are open.'],
      ['Should I use a "registry cleaner"?', 'No. Cleaning the registry doesn\u2019t make PCs faster and can break Windows – Microsoft does not support it. tCleanKit never cleans the registry.'],
      ['Does clearing the browser cache delete my passwords?', 'No. The cache is separate from cookies, passwords, history and bookmarks. This guide and tCleanKit only deal with the cache – the rest is never touched.'],
      ['Can the web version clean my PC?', 'No. Browsers are not allowed to read system folders or app caches, or run cleanup commands. This page shows how to clean by hand; for automatic cleaning with quarantine and undo, use the tCleanKit desktop app.'],
      ['Does removing preinstalled apps free a lot of space?', 'Usually a few hundred MB. The real benefit is a tidier Start menu, fewer notifications and background processes. Big Windows updates sometimes reinstall a few of them.'],
      ['Is it free?', 'The guide is free. tCleanKit has a free edition with all the basic cleaning features.'],
    ],
    privacy: 'Privacy policy', terms: 'Terms',
    credit: 'Icons: Lucide (ISC) · Data shared with the tCleanKit desktop app',
    updated: 'Rules updated: {d}',
    navGuide: 'Guide', navScan: 'Scan a folder', navBlog: 'Blog',
    scanTitle: 'Scan a folder for junk: node_modules, old projects, installers, partial downloads | tCleanKit',
    scanDesc: 'Pick your Downloads, projects folder or a USB drive – find rebuildable project junk (node_modules, target, build, .venv…), projects you have not touched in months, old installers, unfinished downloads and archives you already extracted. Runs in your browser, nothing is uploaded.',
    scanKw: 'delete node_modules, clean dev projects, find old installers, clean downloads folder, crdownload partial files, clean USB drive, tCleanKit',
    scanH1: 'Scan a folder for junk',
    scanLead: 'Pick your Downloads, the folder with your projects or a USB drive: find rebuildable project junk, projects you have not touched in a while, old installers, unfinished downloads and archives you already extracted.',
    scanPriv: 'Runs entirely in your browser – file names and contents are never sent anywhere. Only names, sizes and dates are read; no file is opened or deleted.',
    scanTfa: 'To see which folders take the most space, the largest files or duplicates, use',
    scanWhatH: 'What it finds', scanDirsH: 'Rebuildable project junk', scanFilesH: 'Junk files',
    scanDirsNote: 'Only counted when a marker file sits next to it (e.g. node_modules next to package.json, target next to Cargo.toml) – your own folder named "build" is not mistaken for junk.',
    scanFaq: [
      ['Does this page delete my files?', 'No. It only reads names, sizes and dates to classify them – it does not open contents, delete anything or upload anything. Deleting is up to you, using the paths or the official clean commands shown.'],
      ['Is deleting node_modules safe?', 'Your source code is untouched – it only holds downloaded packages. Run npm install (yarn / pnpm install) when you work on the project again. For projects you have not touched in months it is usually the biggest win.'],
      ['Which browsers work?', 'Chrome, Edge and Opera on desktop pick folders fastest. Firefox and Safari use an upload-style folder picker (files are still not sent). Phones cannot pick folders yet.'],
    ],
    app: { noHit: 'Nothing found – try another word.', copy: 'Copy', copied: 'Copied',
      pick: 'PICK A FOLDER', rescan: 'Rescan', stop: 'Stop', reading: 'Reading', nFiles: '{n} files', nFile: '{n} file', stopped: 'Stopped – results are partial.',
      stFiles: 'Files read', stSize: 'Total size', stSafe: 'Safe junk', stConsider: 'Review first', unread: '{n} items could not be read',
      projH: 'Dev projects', projLead: 'Rebuildable folders grouped by project. "Stale" = no file (outside those folders) changed for longer than you choose – usually the biggest win.',
      staleSel: 'Stale if untouched for', months: '{n} months', stale: 'Stale', lastEdit: 'Last edited', never: 'unknown',
      colPath: 'Path', colSize: 'Size', colDate: 'Modified', colKind: 'Kind', more: '… and {n} more (all in the CSV)',
      noJunk: 'No junk found by these rules – this folder is tidy!', csv: 'Download CSV',
      delNote: 'This page never deletes files. Delete them in Explorer / Finder using the paths, or run the official clean command in the project folder. For system & app junk with quarantine and undo: the tCleanKit desktop app.',
      noPick: 'This browser cannot pick folders (common on phones). Use Chrome / Edge / Firefox on a computer.',
      risk: ['Safe', 'Review'], root: 'top folder' },
  },
};

export const esc = (x) => String(x == null ? '' : x).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const fill = (s, o) => String(s).replace(/\{(\w+)\}/g, (_, k) => (o[k] != null ? o[k] : ''));
/** bỏ dấu, chữ thường – để tìm "tep tam" ra "Tệp tạm" */
export const fold = (s) => String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D').toLowerCase();

export const ruleBySlug = (s) => DATA.rules.find((r) => r.slug === s) || null;
export const appById = (id) => DATA.apps.find((a) => a.id === id) || null;
const groupOf = (id) => DATA.groups.find((g) => g.id === id) || { id, vi: id, en: id, icon: 'folder-open' };
export const ruleName = (r, lang) => (lang === 'en' ? r.en : r.vi);
export const ruleDescOf = (r, lang) => (lang === 'en' ? r.den : r.dvi) || '';
export const ruleHow = (r, lang) => (lang === 'en' ? r.how_en : r.how_vi) || '';
export const appName = (a, lang) => (lang === 'en' ? a.en || a.vi : a.vi);
export const appWhy = (a, lang) => (lang === 'en' ? a.why_en || a.why_vi : a.why_vi);
const osList = (r, t) => (r.os || []).map((o) => t.os[o] || o).join(' · ');
export const ruleUrl = (r, lang) => PATHS[lang].rule + r.slug;
export const appUrl = (a, lang) => PATHS[lang].app + a.id;
/** tên gói không có ký tự đại diện → lệnh PowerShell gỡ đúng gói đó */
const exactPkgs = (a) => (a.match || []).filter((m) => !/[*?]/.test(m));

/** Host https:// xuất hiện trong mã chèn (src/href) – mở CSP đúng các host này (giống bản web tFolderAudit / tNetKit) */
export function codeHosts(code) {
  const out = new Set();
  for (const m of String(code || '').matchAll(/\b(?:src|href)\s*=\s*["']?(https:\/\/[a-z0-9.-]+\.[a-z]{2,})(?:[/:"'\s>]|$)/gi)) out.add(m[1].toLowerCase());
  return [...out].slice(0, 20);
}
export function cspFor(basic = {}, zones = null) {
  const code = [basic.headCode, basic.bodyCode, basic.footCode, zones && zones.top, zones && zones.mid, zones && zones.foot].filter(Boolean).join('\n');
  const inline = !!(basic.headCode || basic.bodyCode || basic.footCode || (zones && zones.js));
  const list = codeHosts(code);
  if (list.some((x) => x.endsWith('googlesyndication.com'))) list.push('https://*.googlesyndication.com', 'https://googleads.g.doubleclick.net', 'https://*.doubleclick.net', 'https://*.adtrafficquality.google', 'https://www.google.com', 'https://*.google.com', 'https://*.google.com.vn', 'https://*.gstatic.com', 'https://*.googleadservices.com', 'https://*.googletagservices.com', 'https://*.googleapis.com');
  const hosts = [...new Set(list)].join(' ');
  if (!hosts && !inline) return CSP;
  const add = { 'script-src': (inline ? " 'unsafe-inline'" : '') + (hosts ? ' ' + hosts : ''), 'img-src': hosts ? ' ' + hosts : '', 'connect-src': hosts ? ' ' + hosts : '' };
  let out = CSP.split(';').map((d) => { const t = d.trim(), n = t.split(/\s+/)[0]; return t + (add[n] || ''); }).join('; ');
  if (hosts) out += '; frame-src ' + hosts;
  return out;
}
export const noindexOf = (basic = {}) => !PUBLIC || !!basic.noindex;

const ORG = { '@type': 'Organization', '@id': 'https://www.tinsoftware.net/#org', name: 'tinsoftware', url: 'https://tinsoftware.net' };
export function crumbsLd(lang, items) {
  const t = T[lang];
  const base = [{ name: 'tinsoftware', item: lang === 'en' ? 'https://tinsoftware.net/en/' : 'https://tinsoftware.net/' },
    { name: 'tCleanKit', item: lang === 'en' ? INTRO_URL_EN : INTRO_URL }, { name: t.crumbs, item: SITE + PATHS[lang].home }];
  return { '@type': 'BreadcrumbList', itemListElement: [...base, ...items].map((x, i) => ({ '@type': 'ListItem', position: i + 1, name: x.name, item: x.item })) };
}
const ldScript = (g) => `<script type="application/ld+json">${JSON.stringify({ '@context': 'https://schema.org', '@graph': g }).replace(/</g, '\\u003c')}</script>`;

/** khung trang chung: <head>, thanh đầu, khối bản máy tính, chân trang */
export function shell({ lang, basic, zones, title, desc, kw, canon, alt, ld, body, faq, nav = 'guide', ogType = 'website' }) {
  const t = T[lang], vi = lang === 'vi';
  const intro = vi ? INTRO_URL : INTRO_URL_EN;
  const noindex = noindexOf(basic);
  const img = basic.ogImage ? (basic.ogImage.startsWith('/') ? 'https://tvietcalendar.tinsoftware.net' + basic.ogImage : basic.ogImage) : SITE + '/og-' + lang + '.png';
  const cfg = JSON.stringify({ lang, ...t.app }).replace(/</g, '\\u003c');
  const z = (k) => (zones && zones[k] ? `<div class="zone zone-${k}">${zones[k]}</div>` : '');
  return `<!doctype html>
<html lang="${lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${esc(title)}</title><meta name="description" content="${esc(desc)}">${kw ? `<meta name="keywords" content="${esc(kw)}">` : ''}
<meta name="robots" content="${noindex ? 'noindex, nofollow' : 'index, follow, max-image-preview:large'}">
<link rel="canonical" href="${canon}"><link rel="alternate" hreflang="vi" href="${alt.vi}"><link rel="alternate" hreflang="en" href="${alt.en}"><link rel="alternate" hreflang="x-default" href="${alt.vi}">
<meta property="og:type" content="${ogType}"><meta property="og:site_name" content="tCleanKit"><meta property="og:locale" content="${vi ? 'vi_VN' : 'en_US'}">
<meta property="og:title" content="${esc(title)}"><meta property="og:description" content="${esc(desc)}"><meta property="og:url" content="${canon}">
<meta property="og:image" content="${esc(img)}"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630"><meta name="twitter:card" content="summary_large_image"><meta name="theme-color" content="#2563eb">
<link rel="icon" href="/favicon.svg" type="image/svg+xml"><link rel="preload" href="/fonts/exo2-lat.woff2" as="font" type="font/woff2" crossorigin><link rel="preload" href="/fonts/exo2-vi.woff2" as="font" type="font/woff2" crossorigin><link rel="stylesheet" href="/fonts/eco.css"><link rel="stylesheet" href="/app.css">
${ldScript([ORG, ...ld])}
<script src="/theme.js"></script>${zones && zones.css ? `<style>${zones.css}</style>` : ''}${basic.headCode || ''}</head><body>${basic.bodyCode || ''}
<header><a class="brand" href="${PATHS[lang].home}"><img src="/favicon.svg" alt="" width="38" height="38"><span><b>t</b><i>CleanKit</i><small>${esc(t.sub)}</small></span></a>
<nav class="eco-ics"><a class="eco-ic" href="${alt[vi ? 'en' : 'vi']}" hreflang="${vi ? 'en' : 'vi'}" title="${esc(t.langBtn)}" aria-label="${esc(t.langBtn)}">${ic('languages')}</a><button class="eco-ic" id="th" type="button" title="${esc(t.theme)}" aria-label="${esc(t.theme)}">${ic('sun')}</button><a class="eco-ic" href="${intro}" title="${esc(t.about)}" aria-label="${esc(t.about)}">${ic('info')}</a></nav></header>
<main><nav class="tabs" aria-label="Menu"><a href="${PATHS[lang].home}"${nav === 'guide' ? ' class="on" aria-current="page"' : ''}>${ic('brush-cleaning')}${esc(t.navGuide)}</a><a href="${PATHS[lang].scan}"${nav === 'scan' ? ' class="on" aria-current="page"' : ''}>${ic('folder-search')}${esc(t.navScan)}</a><a href="${artPath(lang)}"${nav === 'blog' ? ' class="on" aria-current="page"' : ''}>${ic('book-open')}${esc(t.navBlog)}</a></nav>${body}${z('mid')}
<section class="box desk"><h2>${ic('laptop')}${esc(t.deskH)}</h2><ul>${t.desk.map((x) => '<li>' + esc(x) + '</li>').join('')}</ul>
<div class="row"><a class="btn pri" href="${intro}">${ic('download')}<span>${esc(t.deskBtn)}</span></a><span class="note">${esc(t.deskNote)}</span></div>
<p class="note plat">${esc(t.plat)}: <a href="${intro}#plat">Windows</a> · <a href="${intro}#plat">macOS</a> · <a href="${intro}#plat">Linux</a> · <a href="${SITE}${PATHS[lang].home}">Web</a></p></section>
${faq || ''}</main>
${z('foot')}<footer><a href="https://tinsoftware.net${vi ? '' : '/en/'}">tinsoftware</a> · <a href="${intro}">tCleanKit</a> · <a href="/privacy">${esc(t.privacy)}</a> · <a href="/terms">${esc(t.terms)}</a><br><small>${esc(t.credit)} · ${esc(fill(t.updated, { d: DATA.rulesDate }))}</small></footer>
<script type="application/json" id="cfg">${cfg}</script>
<script type="module" src="/app.js"></script>${zones && zones.js ? `<script>${zones.js}</script>` : ''}${basic.footCode || ''}
</body></html>`;
}

const riskBadge = (r, t) => `<span class="badge r${r.risk || 0}">${ic(RISK_ICON[r.risk || 0])}${esc(t.risk[r.risk || 0])}</span>`;
const levelBadge = (a, t) => `<span class="badge l-${a.level}">${ic(LEVEL_ICON[a.level])}${esc(t.level[a.level])}</span>`;
const osTags = (r, t) => (r.os || []).map((o) => `<span class="tag">${esc(t.os[o] || o)}</span>`).join('');

/** thẻ một quy tắc ở trang chủ / mục cùng nhóm */
function ruleCard(r, lang) {
  const t = T[lang], name = ruleName(r, lang), d = ruleDescOf(r, lang);
  const k = fold([name, r.vi, r.en, d, (r.paths || []).join(' '), (r.os || []).map((o) => T.vi.os[o]).join(' ')].join(' '));
  return `<a class="item" href="${ruleUrl(r, lang)}" data-os="${(r.os || []).join(' ')}" data-k="${esc(k)}"><span class="it-h"><b>${esc(name)}</b>${riskBadge(r, t)}</span><span class="it-d">${esc(d)}</span><span class="tags">${osTags(r, t)}</span></a>`;
}
function appCard(a, lang) {
  const t = T[lang], name = appName(a, lang);
  const k = fold([name, a.vi, a.en, appWhy(a, lang), (a.match || []).join(' ')].join(' '));
  return `<a class="item" href="${appUrl(a, lang)}" data-os="win" data-k="${esc(k)}"><span class="it-h"><b>${esc(name)}</b>${levelBadge(a, t)}</span><span class="it-d">${esc(appWhy(a, lang))}</span></a>`;
}
const faqHtml = (t) => `<section class="faq" id="hoi-dap"><h2>${esc(t.faqH)}</h2>${t.faq.map(([q, a]) => `<details class="box"><summary>${esc(q)}</summary><p>${esc(a)}</p></details>`).join('')}</section>`;

/** thẻ một bài blog (dùng ở trang chủ, trang cẩm nang, trang blog) */
export const artCard = (a, L) => `<a class="acard" href="${artPath(L, a)}"><h3>${ic(a.icon)}<span>${esc(a[L].name)}</span></h3><p>${esc(a[L].desc)}</p></a>`;
/** trang chủ: mục Bài viết – chuyên mục + mỗi chuyên mục một bài đầu */
function blogHome(L) {
  const u = ART_UI[L];
  const d = (a) => a.upd || a.date || ART_DATE;
  const pick = TOPICS.flatMap((tp) => ARTICLES.filter((a) => a.topic === tp.id).sort((x, y) => (d(y) > d(x) ? 1 : d(y) < d(x) ? -1 : 0)).slice(0, 2));
  return `<section class="part" id="bai-viet"><h2>${ic('book-open')}${esc(u.homeH)}</h2>
<nav class="tchips">${TOPICS.map((tp) => `<a href="${topicPath(L, tp)}">${ic(tp.icon)}<span>${esc(tp[L][0])}</span></a>`).join('')}</nav>
<div class="agrid">${pick.map((a) => artCard(a, L)).join('')}</div><p><a class="btn sm" href="${artPath(L)}">${ic('book-open')}<span>${esc(u.homeAll)} (${ARTICLES.length})</span></a></p></section>`;
}
/** trang cẩm nang một quy tắc: bài blog có nhắc tới quy tắc này */
function artsForRule(r, L) {
  const list = ARTICLES.filter((a) => (a.rules || []).includes(r.slug));
  return list.length ? `<section class="part"><h2>${ic('book-open')}${esc(ART_UI[L].related)}</h2><div class="agrid">${list.map((a) => artCard(a, L)).join('')}</div></section>` : '';
}

/** Trang chủ (vi "/", en "/en") */
export function renderHome(lang, basic = {}, zones = null) {
  const t = T[lang] || T.vi, vi = t.lang === 'vi';
  const canon = SITE + PATHS[lang].home;
  const title = (vi && basic.seoTitle) || t.title, desc = (vi && basic.seoDesc) || t.desc, kw = (vi && basic.keywords) || t.keywords;
  const groups = DATA.groups.map((g) => {
    const rs = DATA.rules.filter((r) => r.group === g.id);
    if (!rs.length) return '';
    return `<section class="grp" id="g-${g.id}"><h3>${ic(g.icon)}${esc(lang === 'en' ? g.en : g.vi)} <small>${rs.length}</small></h3><div class="items">${rs.map((r) => ruleCard(r, lang)).join('')}</div></section>`;
  }).join('');
  const apps = LEVELS.map((lv) => {
    const as = DATA.apps.filter((a) => a.level === lv && !a.generic);
    return `<section class="grp" id="a-${lv}"><h3>${ic(LEVEL_ICON[lv])}${esc(t.level[lv])} <small>${as.length}</small></h3><p class="note">${esc(t.levelD[lv])}</p><div class="items">${as.map((a) => appCard(a, lang)).join('')}</div></section>`;
  }).join('');
  const body = `<h1>${esc(t.h1)}</h1><p class="lead">${esc(t.lead)}</p>${zones && zones.top ? `<div class="zone zone-top">${zones.top}</div>` : ''}
<div class="find box"><label class="q">${ic('search')}<input id="q" type="search" placeholder="${esc(t.search)}" aria-label="${esc(t.search)}" autocomplete="off"></label>
<div class="seg" id="os" role="group"><button type="button" data-os="" class="on">${esc(t.all)}</button>${OS.map((o) => `<button type="button" data-os="${o}">${esc(t.os[o])}</button>`).join('')}</div></div>
<p class="nohit note" id="nohit" hidden>${esc(t.noHit)}</p>
<section class="part" id="cam-nang"><h2>${ic('brush-cleaning')}${esc(t.guideH)}</h2><p class="note">${esc(fill(t.guideLead, { n: DATA.rules.length }))}</p>
<div class="legend">${[0, 1, 2].map((i) => `<span>${riskBadge({ risk: i }, t)} ${esc(t.riskD[i])}</span>`).join('')}</div>${groups}</section>
${blogHome(lang)}
<section class="part" id="ung-dung-cai-san"><h2>${ic('package-minus')}${esc(t.appsH)}</h2><p class="note">${esc(t.appsLead)}</p>${apps}</section>`;
  const ld = [
    { '@type': 'WebPage', '@id': canon + '#page', name: title, url: canon, description: desc, inLanguage: lang, publisher: { '@id': ORG['@id'] },
      // tham chiếu, không phải mục SoftwareApplication đầy đủ (thiếu đánh giá / giá → Search Console báo lỗi)
      about: { '@type': 'Thing', name: 'tCleanKit', url: vi ? INTRO_URL : INTRO_URL_EN } },
    { '@type': 'FAQPage', '@id': canon + '#faq', mainEntity: t.faq.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a } })) },
    crumbsLd(lang, []),
  ];
  return shell({ lang, basic, zones, title, desc, kw, canon, alt: { vi: SITE + '/', en: SITE + '/en' }, ld, body, faq: faqHtml(t) });
}

/** Trang một quy tắc dọn: /don-dep/<slug> · /en/clean/<slug> */
export function renderRule(lang, r, basic = {}, zones = null) {
  const t = T[lang] || T.vi;
  const name = ruleName(r, lang), d = ruleDescOf(r, lang), how = ruleHow(r, lang), os = osList(r, t);
  const g = groupOf(r.group), gName = lang === 'en' ? g.en : g.vi;
  const canon = SITE + ruleUrl(r, lang);
  const title = fill(t.ruleTitle, { name, os }), desc = fill(t.ruleDesc, { desc: d, risk: t.risk[r.risk || 0], os }).slice(0, 300);
  const notes = [];
  if (r.close && r.close.length) notes.push(fill(t.closeNote, { apps: r.close.map((x) => x.replace(/\.exe$/i, '')).filter((x, i, a) => a.indexOf(x) === i).join(', ') }));
  if (r.admin) notes.push(t.adminNote);
  if (r.minAge) notes.push(fill(t.ageNote, { n: r.minAge }));
  if (r.kind === 'report') notes.push(t.reportNote);
  if (r.kind === 'recyclebin') notes.push(t.recycleNote);
  if (r.pro) notes.push(t.proNote);
  const cmd = r.cmd ? r.cmd.split('|').map((x) => (/\s/.test(x) && !x.startsWith('-') ? '"' + x + '"' : x)).join(' ') : '';
  const rel = DATA.rules.filter((x) => x.group === r.group && x.slug !== r.slug);
  const body = `<nav class="crumbs" aria-label="Breadcrumb"><a href="${PATHS[lang].home}">${esc(t.crumbs)}</a> › <a href="${PATHS[lang].home}#g-${esc(r.group)}">${esc(gName)}</a></nav>
<article class="box doc"><h1>${esc(DATA.rules.some((x) => x !== r && ruleName(x, lang) === name) ? `${name} (${os})` : name)}</h1><p class="meta">${riskBadge(r, t)}${osTags(r, t)}</p><p class="lead">${esc(d)}</p>
<p class="riskd note">${ic(RISK_ICON[r.risk || 0])}<span>${esc(t.riskD[r.risk || 0])}</span></p>
${(r.paths || []).length ? `<h2>${ic('folder-open')}${esc(t.where)}</h2><ul class="paths">${r.paths.map((p) => `<li><code>${esc(p)}</code></li>`).join('')}</ul>${r.mask ? `<p class="note">${esc(t.files)}: <code>${esc(r.mask.split(';').join(', '))}</code></p>` : ''}` : ''}
${how ? `<h2>${ic('list-checks')}${esc(t.how)}</h2><p class="how">${esc(how)}</p>` : ''}
${cmd ? `<p class="note">${esc(t.cmdNote)}</p><pre class="code"><code>${esc(cmd)}</code></pre>` : ''}
${notes.length ? `<h2>${ic('info')}${esc(t.notes)}</h2><ul>${notes.map((x) => '<li>' + esc(x) + '</li>').join('')}</ul>` : ''}</article>
${zones && zones.top ? `<div class="zone zone-top">${zones.top}</div>` : ''}
${artsForRule(r, lang)}
${rel.length ? `<section class="part"><h2>${ic(g.icon)}${esc(t.related)}: ${esc(gName)}</h2><div class="items">${rel.map((x) => ruleCard(x, lang)).join('')}</div><p><a href="${PATHS[lang].home}#cam-nang">${esc(t.allRules)} ›</a></p></section>` : ''}`;
  const ld = [
    { '@type': 'TechArticle', '@id': canon + '#article', headline: name, description: d, inLanguage: lang, url: canon, dateModified: DATA.rulesDate, author: { '@id': ORG['@id'] }, publisher: { '@id': ORG['@id'] }, about: os },
    crumbsLd(lang, [{ name: gName, item: SITE + PATHS[lang].home + '#g-' + r.group }, { name, item: canon }]),
  ];
  return shell({ lang, basic, zones, title, desc, canon, alt: { vi: SITE + ruleUrl(r, 'vi'), en: SITE + ruleUrl(r, 'en') }, ld, body });
}

/** Trang "có nên gỡ": /co-nen-go/<id> · /en/should-i-remove/<id> */
export function renderApp(lang, a, basic = {}, zones = null) {
  const t = T[lang] || T.vi;
  const name = appName(a, lang), why = appWhy(a, lang);
  const canon = SITE + appUrl(a, lang);
  const title = fill(t.appTitle, { name }), desc = fill(t.appDesc, { name, level: t.level[a.level], why }).slice(0, 300);
  const pk = exactPkgs(a), wild = (a.match || []).length > pk.length;
  const ps = pk.map((p) => `Get-AppxPackage -Name ${p} | Remove-AppxPackage`).join('\n');
  const how = a.level === 'keep'
    ? `<h2>${ic('lock')}${esc(t.keepH)}</h2><p>${esc(why)}</p><p class="note">${esc(t.keepNote)}</p>`
    : `<h2>${ic('list-checks')}${esc(t.removeH)}</h2><ol class="steps"><li>${esc(fill(t.rm1, { name }))}</li><li>${esc(t.rm2)}</li>${ps ? `<li>${esc(t.rm3)}<pre class="code"><code>${esc(ps)}</code></pre></li>` : ''}</ol><p class="note">${esc(fill(t.reinstall, { name }))}</p>`;
  const rel = DATA.apps.filter((x) => x.level === a.level && x.id !== a.id && !x.generic).slice(0, 12);
  const body = `<nav class="crumbs" aria-label="Breadcrumb"><a href="${PATHS[lang].home}">${esc(t.crumbs)}</a> › <a href="${PATHS[lang].home}#ung-dung-cai-san">${esc(t.appsH)}</a></nav>
<article class="box doc"><h1>${esc(fill(t.appH1, { name }))}</h1><p class="meta">${levelBadge(a, t)}<span class="tag">Windows 10 / 11</span></p>
<h2>${ic(LEVEL_ICON[a.level])}${esc(t.advice)}: ${esc(t.level[a.level])}</h2><p class="lead">${esc(why)}</p><p class="note">${esc(t.levelD[a.level])}</p>
${how}
<h2>${ic('package-minus')}${esc(t.pkg)}</h2><ul class="paths">${(a.match || []).map((m) => `<li><code>${esc(m)}</code></li>`).join('')}</ul>${wild ? `<p class="note">${esc(t.wildNote)}</p>` : ''}</article>
${zones && zones.top ? `<div class="zone zone-top">${zones.top}</div>` : ''}
${rel.length ? `<section class="part"><h2>${ic(LEVEL_ICON[a.level])}${esc(t.sameLevel)}: ${esc(t.level[a.level])}</h2><div class="items">${rel.map((x) => appCard(x, lang)).join('')}</div><p><a href="${PATHS[lang].home}#ung-dung-cai-san">${esc(t.allApps)} ›</a></p></section>` : ''}`;
  const ld = [
    { '@type': 'TechArticle', '@id': canon + '#article', headline: fill(t.appH1, { name }), description: why, inLanguage: lang, url: canon, dateModified: DATA.appsDate, author: { '@id': ORG['@id'] }, publisher: { '@id': ORG['@id'] }, about: 'Windows' },
    crumbsLd(lang, [{ name: t.appsH, item: SITE + PATHS[lang].home + '#ung-dung-cai-san' }, { name, item: canon }]),
  ];
  return shell({ lang, basic, zones, title, desc, canon, alt: { vi: SITE + appUrl(a, 'vi'), en: SITE + appUrl(a, 'en') }, ld, body });
}

/** Quét thư mục: /quet · /en/scan – trang dựng sẵn phần giới thiệu + danh sách quy tắc (SEO); public/scan.js chạy phần quét */
export function renderScan(lang, basic = {}, zones = null) {
  zones = null;   // riêng tư: không khu vực chèn (quảng cáo) trên trang hiện tên tệp của người dùng
  const t = T[lang] || T.vi, vi = t.lang === 'vi';
  const canon = SITE + PATHS[lang].scan, tfa = 'https://tfolderaudit.tinsoftware.net' + (vi ? '/' : '/en');
  const nm = (r) => (vi ? r.vi : r.en), hw = (r) => (vi ? r.how_vi : r.how_en);
  const li = (r, extra = '') => `<li><span class="badge r${r.risk}">${ic(RISK_ICON[r.risk])}${esc(t.risk[r.risk])}</span> <b>${esc(nm(r))}</b>${extra} – <span class="note">${esc(hw(r))}</span></li>`;
  const body = `<h1>${esc(t.scanH1)}</h1><p class="lead">${esc(t.scanLead)}</p>${zones && zones.top ? `<div class="zone zone-top">${zones.top}</div>` : ''}
<section class="box scan" id="scan"><div class="row"><button type="button" class="btn pri" id="pick" disabled>${ic('folder-open')}<span>${esc(t.app.pick)}</span></button>
<input type="file" id="inp" webkitdirectory multiple hidden><p class="note priv">${ic('shield-check')}<span>${esc(t.scanPriv)}</span></p></div>
<p class="note">${esc(t.scanTfa)} <a href="${tfa}">tFolderAudit</a>.</p><div id="res" aria-live="polite"></div></section>
<section class="part"><h2>${ic('list-checks')}${esc(t.scanWhatH)}</h2>
<h3>${ic('code')}${esc(t.scanDirsH)}</h3><p class="note">${esc(t.scanDirsNote)}</p><ul class="rules">${DIR_RULES.map((r) => li(r, ` <span class="tag">${esc(r.type)}</span>`)).join('')}</ul>
<h3>${ic('file-text')}${esc(t.scanFilesH)}</h3><ul class="rules">${FILE_RULES.map((r) => li(r)).join('')}</ul></section>`;
  const faq = `<section class="faq" id="hoi-dap"><h2>${esc(t.faqH)}</h2>${t.scanFaq.map(([q, a]) => `<details class="box"><summary>${esc(q)}</summary><p>${esc(a)}</p></details>`).join('')}</section>`;
  const ld = [
    { '@type': 'WebPage', '@id': canon + '#page', name: t.scanH1 + ' – tCleanKit', url: canon, description: t.scanDesc, inLanguage: lang, publisher: { '@id': ORG['@id'] } },
    { '@type': 'FAQPage', '@id': canon + '#faq', mainEntity: t.scanFaq.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a } })) },
    crumbsLd(lang, [{ name: t.navScan, item: canon }]),
  ];
  // riêng tư: trang quét hiện tên tệp của người dùng – không chèn mã quản trị / quảng cáo của bên thứ ba
  const safe = { ...basic, headCode: '', bodyCode: '', footCode: '' };
  return shell({ lang, basic: safe, zones: null, title: t.scanTitle, desc: t.scanDesc, kw: t.scanKw, canon, alt: { vi: SITE + PATHS.vi.scan, en: SITE + PATHS.en.scan }, ld, body, faq, nav: 'scan' });
}

/** mọi đường dẫn trang (cặp vi / en) – cho sitemap & kiểm thử */
export function allPages() {
  const out = [{ vi: '/', en: '/en', pri: '1.0' }, { vi: PATHS.vi.scan, en: PATHS.en.scan, pri: '0.9' }];
  for (const r of DATA.rules) out.push({ vi: ruleUrl(r, 'vi'), en: ruleUrl(r, 'en'), pri: '0.7' });
  for (const a of DATA.apps) if (!a.generic) out.push({ vi: appUrl(a, 'vi'), en: appUrl(a, 'en'), pri: '0.6', mod: DATA.appsDate });
  const newest = (list) => list.map((a) => a.upd || a.date || ART_DATE).sort().pop() || ART_DATE;   // ngày bài mới nhất
  out.push({ vi: artPath('vi'), en: artPath('en'), pri: '0.8', mod: newest(ARTICLES) });
  for (const tp of TOPICS) out.push({ vi: topicPath('vi', tp), en: topicPath('en', tp), pri: '0.6', mod: newest(ARTICLES.filter((a) => a.topic === tp.id)) });
  for (const a of ARTICLES) out.push({ vi: artPath('vi', a), en: artPath('en', a), pri: '0.8', mod: a.upd || a.date || ART_DATE });
  return out;
}

export function robotsTxt(basic = {}) {
  if (noindexOf(basic)) return 'User-agent: *\nDisallow: /\n';
  const dis = (basic.robots || []).map((p) => 'Disallow: ' + p).join('\n');
  return `User-agent: *\nAllow: /\nDisallow: /api/\n${dis ? dis + '\n' : ''}\nSitemap: ${SITE}/sitemap.xml\n`;
}
export function sitemapXml(basic = {}) {
  if (noindexOf(basic)) return '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"></urlset>\n';
  const off = basic.smOff || [], drop = (p) => off.some((o) => p === o || (o.endsWith('*') && p.startsWith(o.slice(0, -1))));
  const urls = [];
  for (const pg of allPages()) {
    const alt = `<xhtml:link rel="alternate" hreflang="vi" href="${SITE}${pg.vi}"/><xhtml:link rel="alternate" hreflang="en" href="${SITE}${pg.en}"/><xhtml:link rel="alternate" hreflang="x-default" href="${SITE}${pg.vi}"/>`;
    for (const p of [pg.vi, pg.en]) if (!drop(p)) urls.push(`<url><loc>${esc(SITE + p)}</loc>${alt}<lastmod>${pg.mod || DATA.rulesDate}</lastmod><priority>${pg.pri}</priority></url>`);
  }
  for (const p of basic.smAdd || []) urls.push(`<url><loc>${esc(SITE + p)}</loc></url>`);
  return `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n${urls.join('\n')}\n</urlset>\n`;
}
/** llms.txt theo đề xuất llmstxt.org: H1 · tóm tắt (blockquote) · các mục danh sách liên kết markdown "- [tên](url): ghi chú";
 *  bản đầy đủ /llms-full.txt kèm "Trả lời nhanh" của từng bài (AIO) */
export function llmsTxt(full = false) {
  const t = T.vi, md = (n) => String(n).replace(/[[\]]/g, '');
  const rules = DATA.rules.map((r) => `- [${md(r.vi)}](${SITE}${ruleUrl(r, 'vi')}): ${osList(r, t)}, ${t.risk[r.risk || 0]} · [EN](${SITE}${ruleUrl(r, 'en')})`).join('\n');
  const apps = DATA.apps.filter((a) => !a.generic).map((a) => `- [${md(a.vi)}](${SITE}${appUrl(a, 'vi')}): ${t.level[a.level]} · [EN](${SITE}${appUrl(a, 'en')})`).join('\n');
  const arts = ARTICLES.map((a) => `- [${md(a.vi.title)}](${SITE}${artPath('vi', a)}): ${full && a.vi.ans ? a.vi.ans : a.vi.desc} · [EN – ${md(a.en.title)}](${SITE}${artPath('en', a)})` +
    (full && a.en.ans ? `\n  - Quick answer: ${a.en.ans}` : '')).join('\n');
  return `# tCleanKit – cẩm nang tự dọn máy tính\n\n> ${t.desc}\n\nBản web: cẩm nang dọn từng loại rác (đường dẫn, mức an toàn, cách tự dọn bằng công cụ chính thức), có nên gỡ ứng dụng Windows cài sẵn, quét thư mục chỉ đọc trên trình duyệt và blog hướng dẫn. Bản máy tính tCleanKit (Windows, macOS, Linux) dọn có xem trước, cách ly và hoàn tác.\n\n- [Trang chủ (tiếng Việt)](${SITE}/) · [English](${SITE}/en)\n- [Giới thiệu & tải bản máy tính](${INTRO_URL})\n- [Quét thư mục tìm rác – chỉ đọc](${SITE}${PATHS.vi.scan}) · [Scan a folder](${SITE}${PATHS.en.scan})\n${full ? '' : `- [Bản đầy đủ kèm Trả lời nhanh của từng bài](${SITE}/llms-full.txt)\n`}\n## Blog – bài viết hướng dẫn\n\n${arts}\n\n## Cẩm nang dọn dẹp\n\n${rules}\n\n## Optional\n\n### Có nên gỡ ứng dụng Windows cài sẵn\n\n${apps}\n`;
}
