// Kiểm thử bản web (không cần mạng – cấu hình quản trị đưa qua env.TCK_BASIC): node --test test/
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import worker, { route } from '../src/worker.js';
import { T, PUBLIC, allPages, fold, noindexOf, cspFor } from '../src/page.js';
import { DATA } from '../src/data.js';
import { ICONS } from '../public/icons.js';
import { FILE_RULES } from '../public/junk.js';
import { TOPICS, ARTICLES, ART_UI, artPath, topicPath } from '../src/articles.js';

const BASE = { basic: {}, zones: null };
const ORIGIN = 'https://tcleankit.tinsoftware.net';
const get = (path, init = {}, basic = BASE) => worker.fetch(new Request(ORIGIN + path, init), { TCK_BASIC: basic });

test('dữ liệu: src/data.js khớp ../data/*.json', () => {
  execFileSync(process.execPath, [new URL('../scripts/sync-data.mjs', import.meta.url).pathname, '--check'], { stdio: 'pipe' });
  assert.ok(DATA.rules.length >= 50 && DATA.apps.length >= 50);
  assert.ok(DATA.rules.every((r) => /^[a-z0-9-]+$/.test(r.slug) && r.vi && r.en), 'slug / tên');
  assert.equal(new Set(DATA.rules.map((r) => r.slug)).size, DATA.rules.length, 'slug trùng');
  assert.equal(new Set(DATA.apps.map((a) => a.id)).size, DATA.apps.length, 'id trùng');
  for (const a of DATA.apps) {
    assert.ok(['remove', 'consider', 'keep'].includes(a.level), a.id);
    assert.ok(a.vi && a.en && a.why_vi && a.why_en, a.id);
    assert.ok(a.match.length && a.match.every((m) => m === m.toLowerCase()), a.id);
  }
});

test('chữ giao diện: vi / en đủ khoá như nhau', () => {
  const keys = (o, p = '') => Object.entries(o).flatMap(([k, v]) => (v && typeof v === 'object' && !Array.isArray(v) ? keys(v, p + k + '.') : [p + k])).sort();
  assert.deepEqual(keys(T.vi), keys(T.en));
  assert.equal(T.vi.faq.length, T.en.faq.length);
  assert.equal(T.vi.desk.length, T.en.desk.length);
});

test('biểu tượng: mọi tên dùng trong page.js / app.js / nhóm đều có', () => {
  const src = ['../src/page.js', '../src/artpage.js', '../public/app.js', '../public/scan.js'].map((f) => readFileSync(new URL(f, import.meta.url), 'utf8')).join('\n');
  const used = new Set([...src.matchAll(/ic\('([a-z-]+)'/g)].map((m) => m[1]));
  for (const g of DATA.groups) used.add(g.icon);
  for (const r of FILE_RULES) used.add(r.icon);
  for (const x of [...TOPICS, ...ARTICLES]) used.add(x.icon);
  for (const n of ['circle-check', 'circle-alert', 'lock', 'shield-check', 'triangle-alert', 'shield-alert']) used.add(n);
  for (const n of used) assert.ok(ICONS[n], 'thiếu biểu tượng ' + n);
});

test('trang chủ vi / en: 200, CSP, noindex khi chưa công khai, JSON-LD, đủ mục', async () => {
  for (const [p, lang] of [['/', 'vi'], ['/en', 'en']]) {
    const r = await get(p);
    assert.equal(r.status, 200);
    assert.match(r.headers.get('content-type'), /text\/html/);
    assert.match(r.headers.get('content-security-policy'), /script-src 'self'/);
    if (!PUBLIC) assert.equal(r.headers.get('x-robots-tag'), 'noindex, nofollow');
    else assert.equal(r.headers.get('x-robots-tag'), null);
    const h = await r.text();
    assert.match(h, new RegExp(`<html lang="${lang}">`));
    assert.match(h, /<script type="application\/ld\+json">/);
    assert.ok(!/<script>(?!<)/.test(h.replace(/<script type="application\/(ld\+)?json"[^>]*>/g, '')), 'không có script nội tuyến');
    const ld = JSON.parse(/<script type="application\/ld\+json">(.*?)<\/script>/s.exec(h)[1]);
    assert.ok(ld['@graph'].some((x) => x['@type'] === 'FAQPage'));
    assert.equal((h.match(/class="item"/g) || []).length, DATA.rules.length + DATA.apps.filter((a) => !a.generic).length);
    assert.match(h, /id="cfg">\{/);
    JSON.parse(/<script type="application\/json" id="cfg">(.*?)<\/script>/s.exec(h)[1]);
  }
});

test('mọi trang trong allPages: 200, canonical + hreflang đúng', async () => {
  for (const pg of allPages()) {
    for (const lang of ['vi', 'en']) {
      const r = await get(pg[lang]);
      assert.equal(r.status, 200, pg[lang]);
      const h = await r.text();
      assert.ok(h.includes(`<link rel="canonical" href="${ORIGIN}${pg[lang]}">`), 'canonical ' + pg[lang]);
      assert.ok(h.includes(`hreflang="vi" href="${ORIGIN}${pg.vi}"`) && h.includes(`hreflang="en" href="${ORIGIN}${pg.en}"`), 'hreflang ' + pg[lang]);
      assert.ok(!/undefined|NaN|\{name\}|\{n\}/.test(h.replace(/<script type="application\/(ld\+)?json"[^>]*>.*?<\/script>/gs, '')), 'chữ thừa ở ' + pg[lang]);
    }
  }
});

test('trang quy tắc: đường dẫn, cách tự dọn; trang ứng dụng: lệnh PowerShell chỉ cho tên đúng', async () => {
  const r = DATA.rules.find((x) => x.id === 'win.temp') || DATA.rules[0];
  const h = await (await get('/don-dep/' + r.slug)).text();
  for (const p of r.paths || []) assert.ok(h.includes(p.replace(/&/g, '&amp;').replace(/</g, '&lt;')), p);
  const bw = DATA.apps.find((a) => a.match.includes('microsoft.bingweather'));
  assert.ok(bw && bw.level === 'remove');
  const ha = await (await get('/co-nen-go/' + bw.id)).text();
  assert.match(ha, /Get-AppxPackage -Name microsoft\.bingweather \| Remove-AppxPackage/);
  assert.ok(!/-AllUsers/.test(ha), 'không gỡ cho mọi tài khoản');
  const keep = DATA.apps.find((a) => a.level === 'keep' && !a.generic);
  const hk = await (await get('/en/should-i-remove/' + keep.id)).text();
  assert.ok(!/Remove-AppxPackage/.test(hk), 'mục Nên giữ không đưa lệnh gỡ');
});

test('đường dẫn lạ: mục không có / /en/... lạ → 404 thật (noindex, trang gợi ý); tệp khác 404', async () => {
  let r = await get('/don-dep/khong-co');
  assert.equal(r.status, 404); assert.equal(r.headers.get('x-robots-tag'), 'noindex');
  r = await get('/en/should-i-remove/nope');
  assert.equal(r.status, 404); assert.match(await r.text(), /lang="en"/);
  r = await get('/en/abc');
  assert.equal(r.status, 404);
  assert.equal((await get('/khong-co.txt')).status, 404);
  assert.equal((await get('/api/x')).status, 404);
  assert.equal((await get('/', { method: 'POST' })).status, 405);
  assert.equal(route('/don-dep/../x'), null);
});

test('trang Quét thư mục: vi / en, nút chọn thư mục, danh sách quy tắc, JSON-LD', async () => {
  for (const [p, lang] of [['/quet', 'vi'], ['/en/scan', 'en']]) {
    const r = await get(p);
    assert.equal(r.status, 200);
    const h = await r.text();
    assert.match(h, new RegExp(`<html lang="${lang}">`));
    assert.match(h, /id="scan"/); assert.match(h, /id="pick"/); assert.match(h, /webkitdirectory/);
    assert.match(h, /class="on" aria-current="page"[^>]*>.*?(Quét thư mục|Scan a folder)/);
    assert.ok(h.includes('node_modules') && h.includes('tfolderaudit.tinsoftware.net'));
    const ld = JSON.parse(/<script type="application\/ld\+json">(.*?)<\/script>/s.exec(h)[1]);
    assert.ok(ld['@graph'].some((x) => x['@type'] === 'WebPage'));
  }
});

test('robots / sitemap / llms / ads / status / privacy', async () => {
  const pub = { basic: {}, zones: null };
  const rb = await (await get('/robots.txt', {}, pub)).text();
  const sm = await (await get('/sitemap.xml', {}, pub)).text();
  if (!PUBLIC) {
    assert.match(rb, /Disallow: \/\n/);
    assert.ok(!sm.includes('<url>'), 'sitemap trống khi chưa công khai');
  } else {
    assert.ok(!/Disallow: \/\n/.test(rb), 'robots không chặn hết khi công khai');
    assert.match(rb, /Sitemap: https:\/\/tcleankit\.tinsoftware\.net\/sitemap\.xml/);
    for (const u of ['/', '/en', '/quet', '/en/scan', '/don-dep/', '/co-nen-go/', '/en/clean/', '/en/should-i-remove/'])
      assert.ok(sm.includes('<loc>https://tcleankit.tinsoftware.net' + u), 'sitemap thiếu ' + u);
  }
  const llm = await (await get('/llms.txt')).text();
  assert.ok(llm.includes('/don-dep/') && llm.includes('/co-nen-go/'));
  assert.equal((await get('/ads.txt')).status, 404);
  const ads = await get('/ads.txt', {}, { basic: { adsTxt: 'google.com, pub-1, DIRECT' }, zones: null });
  assert.equal(await ads.text(), 'google.com, pub-1, DIRECT\n');
  const st = await (await get('/api/v1/status')).json();
  assert.equal(st.ok, true); assert.equal(st.rules, DATA.rules.length); assert.equal(st.index, !noindexOf({}));
  const pv = await get('/privacy');
  assert.equal(pv.status, 302); assert.match(pv.headers.get('location'), /tinsoftware\.net\/app\/tcleankit\/privacy$/);
});

test('cấu hình quản trị: tiêu đề SEO, mã chèn, khu vực chèn, CSP mở thêm máy chủ', async () => {
  const basic = { seoTitle: 'Tiêu đề thử', headCode: '<meta name="x-test" content="1">', noindex: true };
  const zones = { top: '<p>khu-tren</p>', js: 'console.log(1)' };
  const r = await get('/', {}, { basic, zones });
  const h = await r.text();
  assert.match(h, /<title>Tiêu đề thử<\/title>/);
  assert.match(h, /x-test/); assert.match(h, /khu-tren/);
  assert.equal(r.headers.get('x-robots-tag'), 'noindex, nofollow');
  const csp = cspFor({ headCode: '<script src="https://www.googletagmanager.com/gtag/js"></script>' }, null);
  assert.match(csp, /googletagmanager\.com/);
});

test('fold: bỏ dấu tiếng Việt cho tìm nhanh', () => {
  assert.equal(fold('Tệp tạm Đồ hoạ'), 'tep tam do hoa');
});

test('blog: bài đủ trường, slug không trùng, rel / rules / chủ đề tồn tại, độ dài SEO', () => {
  assert.ok(ARTICLES.length >= 20);
  const keys = (o, p = '') => Object.entries(o).flatMap(([k, v]) => (v && typeof v === 'object' && !Array.isArray(v) ? keys(v, p + k + '.') : [p + k])).sort();
  assert.deepEqual(keys(ART_UI.vi), keys(ART_UI.en));
  for (const L of ['vi', 'en']) {
    assert.equal(new Set(ARTICLES.map((a) => a[L].slug)).size, ARTICLES.length, 'slug bài trùng ' + L);
    assert.equal(new Set(TOPICS.map((t) => t.slug[L])).size, TOPICS.length, 'slug chủ đề trùng ' + L);
  }
  assert.equal(new Set(ARTICLES.map((a) => a.id)).size, ARTICLES.length, 'id trùng');
  const slugs = new Set(DATA.rules.map((r) => r.slug));
  for (const t of TOPICS) assert.ok(ARTICLES.some((a) => a.topic === t.id), 'chủ đề trống ' + t.id);
  for (const a of ARTICLES) {
    assert.ok(TOPICS.some((t) => t.id === a.topic), a.id + ' chủ đề');
    for (const r of a.rel) assert.ok(r !== a.id && ARTICLES.some((x) => x.id === r), a.id + ' rel ' + r);
    for (const r of a.rules) assert.ok(slugs.has(r), a.id + ' rules ' + r);
    assert.notEqual(a.vi.slug, a.en.slug, a.id);
    for (const L of ['vi', 'en']) {
      const c = a[L];
      assert.match(c.slug, /^[a-z0-9]+(-[a-z0-9]+)*$/, a.id);
      assert.ok(c.name && c.lead && c.cta, a.id + ' ' + L);
      assert.ok(c.title.length <= 70, `${a.id} ${L} tiêu đề ${c.title.length}`);
      assert.ok(c.desc.length >= 90 && c.desc.length <= 165, `${a.id} ${L} mô tả ${c.desc.length}`);
      assert.ok(c.s.length >= 3 && c.faq.length >= 2, a.id + ' ' + L);
    }
    assert.equal(a.vi.s.length, a.en.s.length, a.id + ' số phần vi / en');
    assert.equal(a.vi.faq.length, a.en.faq.length, a.id + ' hỏi đáp vi / en');
    // AIO: "Trả lời nhanh" có thì đủ hai ngôn ngữ, ngắn gọn để trợ lý AI trích nguyên câu
    assert.equal(!!a.vi.ans, !!a.en.ans, a.id + ' ans vi / en');
    for (const L of ['vi', 'en']) if (a[L].ans) assert.ok(a[L].ans.length >= 40 && a[L].ans.length <= 320, `${a.id} ${L} ans ${a[L].ans.length}`);
  }
});

test('blog AIO: bài có ans hiện ô Trả lời nhanh + JSON-LD abstract / speakable', async () => {
  const a = ARTICLES.find((x) => x.vi.ans);
  assert.ok(a, 'chưa có bài nào có ans');
  for (const L of ['vi', 'en']) {
    const h = await (await get(artPath(L, a))).text();
    assert.ok(h.includes('class="box ans"'), L);
    assert.ok(h.includes('"abstract"') && h.includes('SpeakableSpecification'), L);
  }
});

test('blog: trang Blog, chuyên mục, bài – 200, JSON-LD, canonical; slug ngôn ngữ kia 301; lạ 404', async () => {
  const a = ARTICLES[0], tp = TOPICS[0];
  for (const L of ['vi', 'en']) {
    for (const p of [artPath(L), topicPath(L, tp), artPath(L, a)]) {
      const r = await get(p);
      assert.equal(r.status, 200, p);
      const h = await r.text();
      assert.ok(h.includes(`<link rel="canonical" href="${ORIGIN}${p}">`), p);
      assert.match(h, /aria-current="page">[\s\S]*?Blog<\/a>/);
    }
    const h = await (await get(artPath(L, a))).text();
    const ld = JSON.parse(/<script type="application\/ld\+json">(.*?)<\/script>/s.exec(h)[1]);
    for (const t of ['TechArticle', 'FAQPage', 'BreadcrumbList']) assert.ok(ld['@graph'].some((x) => x['@type'] === t), t);
    assert.match(h, /og:type" content="article"/);
    assert.ok(h.includes('href="/don-dep/') || h.includes('href="/en/clean/'), 'liên kết cẩm nang');
  }
  let r = await get('/blog/' + a.en.slug);
  assert.equal(r.status, 301);
  assert.equal(r.headers.get('location'), ORIGIN + artPath('vi', a));
  assert.equal(topicPath('vi', tp), '/blog/cat/' + tp.slug.vi);
  for (const [p, to] of [['/en/blog/cat/' + tp.slug.vi, topicPath('en', tp)], ['/blog/chuyen-muc/' + tp.slug.vi, topicPath('vi', tp)],
    ['/en/blog/category/' + tp.slug.en, topicPath('en', tp)], ['/blog/category/' + tp.slug.vi, topicPath('vi', tp)]]) {
    r = await get(p);
    assert.equal(r.status, 301, p);
    assert.equal(r.headers.get('location'), ORIGIN + to, p);
  }
  for (const p of ['/blog/khong-co-bai-nay', '/en/blog/nope', '/blog/cat/khong-co', '/blog/cat', '/blog/chuyen-muc']) assert.equal((await get(p)).status, 404, p);
  assert.equal(route('/en/blog').kind, 'hub');
  const home = await (await get('/')).text();
  assert.ok(home.includes('href="' + artPath('vi') + '"') && home.includes('id="bai-viet"'));
  const pages = allPages().map((x) => x.vi);
  assert.ok(pages.includes(artPath('vi')) && ARTICLES.every((x) => pages.includes(artPath('vi', x))) && TOPICS.every((t) => pages.includes(topicPath('vi', t))));
  const rule = await (await get('/don-dep/' + a.rules[0])).text();
  assert.ok(rule.includes('href="' + artPath('vi', a) + '"'), 'trang cẩm nang liên kết bài');
});

test('riêng tư: trang Quét thư mục không chèn mã quản trị / quảng cáo, CSP chặt', async () => {
  const cfg = { basic: { headCode: '<script src="https://pagead2.googlesyndication.com/x.js"></script>', bodyCode: '<i id="x-body"></i>' }, zones: { top: '<div id="x-zone"></div>' } };
  for (const p of ['/quet', '/en/scan']) {
    const r = await get(p, {}, cfg);
    const h = await r.text();
    assert.ok(!h.includes('googlesyndication') && !h.includes('x-body') && !h.includes('x-zone'), p);
    assert.ok(!/googlesyndication/.test(r.headers.get('content-security-policy') || ''), p + ' CSP');
  }
  assert.ok((await (await get('/', {}, cfg)).text()).includes('x-body'), 'trang khác vẫn có mã quản trị');
});

test('AIO: /llms.txt dạng liên kết markdown, /llms-full.txt kèm Trả lời nhanh', async () => {
  const a = await (await get('/llms.txt')).text();
  assert.match(a, /^# tCleanKit/); assert.match(a, /\n- \[[^\]]+\]\(https:\/\/tcleankit\.tinsoftware\.net\/blog\//);
  const f = await get('/llms-full.txt');
  assert.equal(f.status, 200); assert.ok((await f.text()).includes('Quick answer:'));
});
