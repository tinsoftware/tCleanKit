// Chép dữ liệu dùng chung với bản máy tính vào bản web: ../data/rules.json (bộ quy tắc dọn) + ../data/sysapps.json (ứng dụng Windows
// cài sẵn) → src/data.js; ../data/devjunk.json → public/junk-data.js (chỉ các trường trang web cần). Chạy sau khi sửa data/*.json: node scripts/sync-data.mjs  (--check: chỉ so – CI)
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const rules = JSON.parse(readFileSync(join(ROOT, '..', 'data', 'rules.json'), 'utf8'));
const apps = JSON.parse(readFileSync(join(ROOT, '..', 'data', 'sysapps.json'), 'utf8'));
const pick = (o, keys) => Object.fromEntries(keys.filter((k) => o[k] !== undefined && o[k] !== false && o[k] !== '').map((k) => [k, o[k]]));
const RK = ['id', 'group', 'os', 'vi', 'en', 'dvi', 'den', 'how_vi', 'how_en', 'paths', 'mask', 'minAge', 'risk', 'kind', 'cmd', 'close', 'admin', 'pro'];
const data = {
  rulesVersion: rules.version, rulesDate: rules.date,
  groups: rules.groups.map((g) => pick(g, ['id', 'vi', 'en', 'icon'])),
  // trang /don-dep/<slug> – bỏ quy tắc nội bộ
  rules: rules.rules.filter((r) => !String(r.id).startsWith('tck.')).map((r) => ({ slug: r.id.replace(/\./g, '-'), ...pick(r, RK) })),
  appsVersion: apps.version, appsDate: apps.date,
  apps: apps.apps.map((a) => pick(a, ['id', 'match', 'vi', 'en', 'level', 'why_vi', 'why_en', 'generic'])),
};
const out = '// TỰ SINH – node scripts/sync-data.mjs từ ../data/rules.json + ../data/sysapps.json (dùng chung với bản máy tính). Đừng sửa tay.\n' +
  'export const DATA = ' + JSON.stringify(data, null, 1) + ';\n';
// ../data/devjunk.json (thư mục dựng lại được của dự án – Quét thư mục của web, AI & Lập trình › Dự án ít dùng của bản máy tính)
// → public/junk-data.js (trình duyệt tải trực tiếp, cùng junk.js)
const devjunk = JSON.parse(readFileSync(join(ROOT, '..', 'data', 'devjunk.json'), 'utf8'));
const outJunk = '// TỰ SINH – node scripts/sync-data.mjs từ ../data/devjunk.json (dùng chung với bản máy tính). Đừng sửa tay.\n' +
  'export const JUNK = ' + JSON.stringify(devjunk, null, 1) + ';\n';
const files = [[join(ROOT, 'src', 'data.js'), out, 'web/src/data.js'], [join(ROOT, 'public', 'junk-data.js'), outJunk, 'web/public/junk-data.js']];
if (process.argv.includes('--check')) {
  for (const [file, txt, name] of files) {
    let cur = '';
    try { cur = readFileSync(file, 'utf8'); } catch { /* chưa có */ }
    if (cur !== txt) { console.error(name + ' chưa khớp data/*.json – chạy: node web/scripts/sync-data.mjs'); process.exit(1); }
  }
  console.log('data.js, junk-data.js OK');
} else {
  for (const [file, txt] of files) writeFileSync(file, txt);
  console.log('ghi src/data.js:', data.rules.length, 'quy tắc,', data.apps.length, 'ứng dụng cài sẵn; public/junk-data.js:', devjunk.dirs.length, 'loại thư mục dự án');
}
