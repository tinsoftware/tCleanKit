// tCleanKit web – lõi "Quét thư mục" (JS thuần, không đụng trình duyệt; dùng chung app.js và kiểm thử node --test).
// Đầu vào: danh sách tệp { p: đường dẫn tương đối "a/b/c.txt", s: byte, m: ngày sửa (ms) }. CHỈ ĐỌC – chỉ phân loại, không xoá.
// Khác tFolderAudit web (dung lượng, tệp lớn, tệp trùng): ở đây nhận diện RÁC theo quy tắc – thư mục dựng lại được của dự án
// lập trình (cần tệp đánh dấu bên cạnh, VD node_modules cạnh package.json), dự án lâu không đụng tới, bộ cài cũ, tải dở, tệp nén đã
// giải nén, tệp rác hệ thống, kết xuất khi lỗi, nhật ký lớn. Bộ quy tắc thư mục dự án ở data/devjunk.json (dùng chung bản máy tính –
// AI & Lập trình › Dự án ít dùng; sync-data.mjs → junk-data.js).

import { JUNK } from './junk-data.js';

const DAY = 86400000;
const hasExt = (set, ...exts) => [...set].some((n) => exts.some((e) => n.toLowerCase().endsWith(e)));

/** mark trong data/devjunk.json: {} = luôn đúng; parent = tên phải có trong thư mục cha; parentExt = đuôi tệp trong thư mục cha;
 *  self = tên phải có bên trong chính thư mục đó (các điều kiện là HOẶC) */
const markFn = (m) => {
  const keys = ['parent', 'parentExt', 'self'].filter((k) => m[k] && m[k].length);
  if (!keys.length) return () => true;
  return (p, s) => (m.parent || []).some((n) => p.has(n)) || (m.parentExt && m.parentExt.length > 0 && hasExt(p, ...m.parentExt))
    || (m.self || []).some((n) => s.has(n));
};

/**
 * Thư mục dựng lại được (data/devjunk.json). names: tên thư mục; mark(parent, self): tên trong thư mục cha / trong chính nó (Set) → đúng là của dự án.
 * risk 0 = An toàn (bộ nhớ đệm, tự tạo lại) · 1 = Cân nhắc (phải tải / dựng lại, mất thời gian).
 */
export const DIR_RULES = JUNK.dirs.map((r) => ({ ...r, mark: markFn(r.mark || {}) }));

const INSTALL_EXT = ['msi', 'msix', 'msixbundle', 'appx', 'appxbundle', 'dmg', 'pkg', 'deb', 'rpm', 'apk', 'xapk', 'appimage', 'iso'];
const ARCH_EXT = ['zip', 'rar', '7z', 'tar', 'tgz', 'tar.gz', 'tar.xz', 'tar.bz2'];
const PARTIAL_EXT = ['crdownload', 'part', 'partial', 'download', 'opdownload', '!ut', '!qb', 'aria2'];
const EDITOR_RE = /(\.(orig|rej|swp|swo)|~)$/i;
const TOOLLOG_RE = /^(npm-debug|yarn-error|yarn-debug|pnpm-debug|lerna-debug)\.log/i;
const SETUP_RE = /(setup|install|installer|update|updater|patch|redist|_x64|_x86|-x64|-x86|win64|win32|amd64)/i;
const DL_RE = /(^|\/)(downloads|t[ảa]i v[ềe]|tai ve)(\/|$)/i;
const lower = (p) => p.slice(p.lastIndexOf('/') + 1).toLowerCase();
const extOf = (n) => { for (const e of ['tar.gz', 'tar.xz', 'tar.bz2']) if (n.endsWith('.' + e)) return e; const i = n.lastIndexOf('.'); return i > 0 ? n.slice(i + 1) : ''; };

/** Nhóm tệp rác (ngoài thư mục dự án đã nhận diện). test(name, path, f, ctx) → đúng là thuộc nhóm */
export const FILE_RULES = [
  { id: 'partial', risk: 0, icon: 'download', vi: 'Tải về dở dang', en: 'Unfinished downloads',
    test: (n) => PARTIAL_EXT.includes(extOf(n)),
    how_vi: 'Tệp trình duyệt / phần mềm tải về chưa xong. Đóng trình duyệt (hoặc kiểm tra không còn tải) rồi xoá.',
    how_en: 'Downloads that never finished. Close the browser (or check nothing is downloading) and delete them.' },
  { id: 'installers', risk: 1, icon: 'package', vi: 'Bộ cài & ảnh đĩa', en: 'Installers & disk images',
    test: (n, p) => INSTALL_EXT.includes(extOf(n)) || (extOf(n) === 'exe' && (SETUP_RE.test(n) || DL_RE.test(p))),
    how_vi: 'Phần mềm đã cài xong thì bộ cài thường không cần nữa – tải lại bản mới từ trang chính thức khi cần. Giữ lại bộ cài khó tìm, bản cũ cần dùng, hoặc tệp .exe là ứng dụng chạy trực tiếp (portable).',
    how_en: 'Once installed, the installer is rarely needed – download the latest from the official site when you need it. Keep hard-to-find or old versions you rely on, and .exe files that are portable apps.' },
  { id: 'extracted', risk: 1, icon: 'file-archive', vi: 'Tệp nén đã giải nén', en: 'Archives already extracted',
    test: (n, p, f, ctx) => ARCH_EXT.includes(extOf(n)) && ctx.dirs.has(p.slice(0, p.length - extOf(n).length - 1)),
    how_vi: 'Bên cạnh có thư mục cùng tên – nội dung đã được giải nén. Mở thư mục kiểm tra đủ tệp rồi xoá tệp nén.',
    how_en: 'A folder with the same name sits next to it – the content was extracted. Check the folder is complete, then delete the archive.' },
  { id: 'dumps', risk: 0, icon: 'bug', vi: 'Tệp kết xuất khi lỗi', en: 'Crash dumps',
    test: (n) => /\.(dmp|mdmp|hdmp)$/.test(n) || /^hs_err_pid\d+\.log$/.test(n) || /^java_pid\d+\.hprof$/.test(n),
    how_vi: 'Bản ghi bộ nhớ khi ứng dụng bị lỗi – chỉ cần khi gửi cho nhà phát triển phân tích.',
    how_en: 'Memory snapshots from crashed apps – only needed when sending them to a developer.' },
  { id: 'toollogs', risk: 0, icon: 'file-text', vi: 'Nhật ký lỗi công cụ lập trình', en: 'Dev tool error logs',
    test: (n) => TOOLLOG_RE.test(n),
    how_vi: 'npm / yarn / pnpm ghi khi lệnh bị lỗi – xoá được.', how_en: 'Written by npm / yarn / pnpm when a command fails – safe to delete.' },
  { id: 'biglogs', risk: 1, icon: 'file-text', vi: 'Tệp nhật ký lớn (≥ 10 MB)', en: 'Large log files (≥ 10 MB)',
    test: (n, p, f) => n.endsWith('.log') && f.s >= 10 * 1048576,
    how_vi: 'Nhật ký ứng dụng phình to. Xoá khi ứng dụng đã đóng và không cần tra cứu lỗi cũ.',
    how_en: 'Application logs that grew large. Delete when the app is closed and you do not need old error history.' },
  { id: 'litter', risk: 0, icon: 'trash-2', vi: 'Tệp rác hệ thống & tệp tạm', en: 'System litter & temp files',
    test: (n, p, f, ctx) => ['thumbs.db', 'ehthumbs.db', 'ehthumbs_vista.db', '.ds_store'].includes(n) || (n.startsWith('._') && f.s <= 8192)
      || (n.startsWith('~$') && f.s <= 4096) || (/^~wrl\d+\.tmp$/.test(n)) || (n.endsWith('.tmp') && ctx.now - f.m > DAY),
    how_vi: 'Thumbs.db, .DS_Store, ._* (macOS ghi lên USB), ~$ (khoá tệp Office còn sót), .tmp cũ hơn 1 ngày. Đóng Office trước khi xoá ~$.',
    how_en: 'Thumbs.db, .DS_Store, ._* (macOS on USB drives), leftover ~$ Office lock files, .tmp older than a day. Close Office before deleting ~$ files.' },
  { id: 'editor', risk: 1, icon: 'file-pen', vi: 'Bản tạm của trình soạn thảo', en: 'Editor backup files',
    test: (n) => EDITOR_RE.test(n) && !n.startsWith('~$'),
    how_vi: '*.orig / *.rej (Git, patch), *~ và .swp (Vim, Emacs). Không còn mở trong trình soạn thảo thì xoá được.',
    how_en: '*.orig / *.rej (Git, patch), *~ and .swp (Vim, Emacs). Safe once the editor is closed.' },
];

/** Thư mục không bao giờ xét bên trong (không phải rác, chỉ tốn thời gian) */
export const SKIP_DIRS = JUNK.skip;

/**
 * Phân tích. files: [{p,s,m}] · opt: { now, staleDays (dự án ít dùng – mặc định 90), oldDays (bộ cài cũ – 30) }
 * → { files, bytes, artifacts:[{path,rule,bytes,files}], projects:[{root,types,bytes,last,stale,artifacts}], groups:[{rule,items,bytes}], safe, consider }
 */
export function analyze(files, opt = {}) {
  const now = opt.now || Date.now(), staleDays = opt.staleDays || JUNK.staleDays || 90;
  // tên con trực tiếp của mỗi thư mục + tập thư mục
  const kids = new Map(), dirs = new Set(['']);
  const kidsOf = (d) => { let k = kids.get(d); if (!k) { k = new Set(); kids.set(d, k); } return k; };
  const addDir = (d) => {
    while (d && !dirs.has(d)) { dirs.add(d); const c = d.lastIndexOf('/'), par = c < 0 ? '' : d.slice(0, c); kidsOf(par).add(d.slice(c + 1)); d = par; }
  };
  let total = 0;
  for (const f of files) {
    total += f.s;
    const c = f.p.lastIndexOf('/'), d = c < 0 ? '' : f.p.slice(0, c);
    addDir(d); kidsOf(d).add(f.p.slice(c + 1));
  }
  // thư mục dựng lại được: tên khớp + tệp đánh dấu ở thư mục cha (chỉ giữ thư mục ngoài cùng)
  const art = new Map();
  for (const d of [...dirs].sort((a, b) => a.length - b.length)) {
    if (!d) continue;
    const c = d.lastIndexOf('/'), par = c < 0 ? '' : d.slice(0, c), name = d.slice(c + 1);
    let up = par, inside = false;
    while (true) { if (art.has(up)) { inside = true; break; } if (!up) break; const k = up.lastIndexOf('/'); up = k < 0 ? '' : up.slice(0, k); }
    if (inside) continue;
    const pk = kids.get(par) || new Set(), sk = kids.get(d) || new Set();
    const rule = DIR_RULES.find((r) => r.names.includes(name) && r.mark(pk, sk));
    if (rule) art.set(d, { path: d, root: par, rule, bytes: 0, files: 0 });
  }
  const artOf = (p) => { let d = p; while (true) { const k = d.lastIndexOf('/'); if (k < 0) return null; d = d.slice(0, k); const a = art.get(d); if (a) return a; } };
  const skipped = (p) => p.split('/').some((x) => SKIP_DIRS.includes(x));
  // dự án = thư mục cha của thư mục dựng lại được; lần sửa gần nhất tính trên tệp ngoài các thư mục đó
  const projects = new Map();
  for (const a of art.values()) {
    let pr = projects.get(a.root);
    if (!pr) { pr = { root: a.root, types: [], bytes: 0, last: 0, artifacts: [] }; projects.set(a.root, pr); }
    pr.artifacts.push(a); if (!pr.types.includes(a.rule.type)) pr.types.push(a.rule.type);
  }
  const groups = new Map(FILE_RULES.map((r) => [r.id, { rule: r, items: [], bytes: 0 }]));
  const ctx = { dirs, now };
  for (const f of files) {
    const a = artOf(f.p);
    if (a) { a.bytes += f.s; a.files++; continue; }
    const sk = skipped(f.p);
    // lần sửa của dự án: đi ngược các thư mục cha của tệp (không duyệt mọi dự án cho mỗi tệp – 200 000 tệp × 1 000 dự án treo trang)
    if (!sk && projects.size) {
      let d = f.p;
      while (true) {
        const k = d.lastIndexOf('/'); d = k < 0 ? '' : d.slice(0, k);
        const pr = projects.get(d); if (pr && f.m > pr.last) pr.last = f.m;
        if (!d) break;
      }
    }
    if (sk) continue;
    const n = lower(f.p);
    const r = FILE_RULES.find((x) => x.test(n, f.p, f, ctx));
    if (r) { const g = groups.get(r.id); g.items.push(f); g.bytes += f.s; }
  }
  const artifacts = [...art.values()].sort((x, y) => y.bytes - x.bytes);
  const plist = [...projects.values()];
  for (const pr of plist) {
    pr.bytes = pr.artifacts.reduce((t, a) => t + a.bytes, 0);
    pr.artifacts.sort((x, y) => y.bytes - x.bytes);
    pr.stale = pr.last > 0 && now - pr.last > staleDays * DAY;
  }
  plist.sort((x, y) => (y.stale - x.stale) || y.bytes - x.bytes);
  const glist = [...groups.values()].filter((g) => g.items.length);
  for (const g of glist) g.items.sort((x, y) => y.s - x.s);
  let safe = 0, consider = 0;
  for (const a of artifacts) if (a.rule.risk === 0) safe += a.bytes; else consider += a.bytes;
  for (const g of glist) if (g.rule.risk === 0) safe += g.bytes; else consider += g.bytes;
  return { files: files.length, bytes: total, artifacts, projects: plist, groups: glist, safe, consider };
}

/** Bảng CSV (Excel đọc được: BOM + ; ) */
export function toCsv(head, rows) {
  // ô bắt đầu bằng = + - @ (tên tệp do người khác đặt) → thêm ' để Excel không chạy như công thức (CSV injection)
  const q = (v) => { let s = String(v == null ? '' : v); if (/^[=+\-@\t\r]/.test(s)) s = "'" + s; return /[;"\n\r]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s; };
  return '﻿' + [head, ...rows].map((r) => r.map(q).join(';')).join('\r\n') + '\r\n';
}

/** Cỡ kiểu Windows (1 KB = 1024 byte) */
export function fmtSize(n, lang = 'vi') {
  const dec = lang === 'en' ? '.' : ',';
  if (!(n >= 1024)) return Math.max(0, Math.round(n || 0)) + ' B';
  const u = ['KB', 'MB', 'GB', 'TB']; let v = n / 1024, i = 0;
  while (v >= 1024 && i < u.length - 1) { v /= 1024; i++; }
  return v.toFixed(v < 10 ? 2 : v < 100 ? 1 : 0).replace('.', dec) + ' ' + u[i];
}
