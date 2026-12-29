// tCleanKit web – Cloudflare Worker (tcleankit.tinsoftware.net). Cẩm nang tự dọn máy tính + "có nên gỡ" ứng dụng Windows cài sẵn,
// mọi trang dựng sẵn ở đây (src/page.js), dữ liệu src/data.js (tự sinh từ ../data/*.json – dùng chung với bản máy tính).
// Cấu hình quản trị: tVietCalendar › Quản trị › tCleanKit › Thiết lập (SEO, mã chèn, khu vực chèn, ads.txt) – đọc
// GET https://tvietcalendar.tinsoftware.net/api/site?id=tck (nhớ đệm 60 giây; lỗi mạng / chưa có mục → mặc định).
// Công khai: PUBLIC = true trong page.js (noindex theo Quản trị).
// Đường dẫn: / · /en · /quet · /en/scan · /don-dep/<slug> · /co-nen-go/<id> · /en/clean/<slug> · /en/should-i-remove/<id> · /robots.txt · /sitemap.xml
// · /blog · /blog/<slug> · /blog/cat/<chủ đề> · /en/blog · /en/blog/<slug> · /en/blog/cat/<topic> (cũ /chuyen-muc/, /category/ → 301) (src/artpage.js, bài ở src/articles.js)
// · /ads.txt · /llms.txt · /api/v1/status · /privacy /terms → trang tCleanKit trên tinsoftware.net.
import { renderHome, renderScan, renderRule, renderApp, robotsTxt, sitemapXml, llmsTxt, cspFor, noindexOf, ruleBySlug, appById, INTRO_URL, VERSION } from './page.js';
import { DATA } from './data.js';
import { renderHub, renderTopic, renderArticle } from './artpage.js';
import { articleBySlug, topicBySlug, artPath, topicPath } from './articles.js';

const SEC = {
  'X-Content-Type-Options': 'nosniff',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
  'X-Frame-Options': 'DENY',
  'Permissions-Policy': 'camera=(), microphone=(), geolocation=()',
};
const BASIC_URL = 'https://tvietcalendar.tinsoftware.net/api/site?id=tck';
const TTL = 60_000;
let cache = { at: 0, v: null };

const text = (body, type) => new Response(body, { headers: { 'Content-Type': type + '; charset=utf-8', 'Cache-Control': 'public, max-age=300', ...SEC } });
const json = (o, status = 200) => new Response(JSON.stringify(o), { status, headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store', ...SEC } });

/** cấu hình quản trị { basic, zones } – env.TCK_BASIC (kiểm thử) dùng thẳng; env.TVIET (service binding, tuỳ chọn) hoặc fetch */
async function admin(env) {
  if (env.TCK_BASIC) return env.TCK_BASIC;
  if (cache.v && Date.now() - cache.at < TTL) return cache.v;
  try {
    const req = new Request(BASIC_URL, { headers: { accept: 'application/json' } });
    const r = env.TVIET ? await env.TVIET.fetch(req) : await fetch(req, { cf: { cacheTtl: 60, cacheEverything: true } });
    if (!r.ok) throw new Error('HTTP ' + r.status);
    const j = await r.json();
    cache = { at: Date.now(), v: { basic: j.basic && typeof j.basic === 'object' ? j.basic : {}, zones: j.zones || null } };
  } catch (e) {
    console.log('sitebasic', String(e && e.message));
    if (!cache.v) cache = { at: Date.now() - TTL + 10_000, v: { basic: {}, zones: null } }; // thử lại sau 10 giây
  }
  return cache.v;
}

/** đường dẫn → { lang, kind, item } của một trang HTML; null nếu không phải trang */
export function route(p) {
  if (p === '/') return { lang: 'vi', kind: 'home' };
  if (p === '/en') return { lang: 'en', kind: 'home' };
  if (p === '/quet') return { lang: 'vi', kind: 'scan' };
  if (p === '/en/scan') return { lang: 'en', kind: 'scan' };
  let m;
  if ((m = /^\/don-dep\/([a-z0-9-]+)$/.exec(p))) return { lang: 'vi', kind: 'rule', item: ruleBySlug(m[1]) };
  if ((m = /^\/en\/clean\/([a-z0-9-]+)$/.exec(p))) return { lang: 'en', kind: 'rule', item: ruleBySlug(m[1]) };
  if ((m = /^\/co-nen-go\/([a-z0-9-]+)$/.exec(p))) return { lang: 'vi', kind: 'app', item: appById(m[1]) };
  if ((m = /^\/en\/should-i-remove\/([a-z0-9-]+)$/.exec(p))) return { lang: 'en', kind: 'app', item: appById(m[1]) };
  // blog (TS-SKILL mục 5): chuyên mục /cat/; /chuyen-muc/ · /category/ cũ và slug của ngôn ngữ kia → 301 sang đúng chỗ; không có → 404
  if ((m = /^(\/en)?\/blog(?:\/(cat|chuyen-muc|category))?(?:\/([a-z0-9-]+))?$/.exec(p))) {
    const L = m[1] ? 'en' : 'vi', O = L === 'en' ? 'vi' : 'en', cat = m[2], s = m[3];
    if (!s) return cat ? { lang: L, kind: 'gone' } : { lang: L, kind: 'hub' };
    if (cat) {
      const tp = topicBySlug(L, s);
      if (tp) return cat === 'cat' ? { lang: L, kind: 'topic', item: tp } : { lang: L, kind: 'moved', to: topicPath(L, tp) };
      const o = topicBySlug(O, s);
      return o ? { lang: L, kind: 'moved', to: topicPath(L, o) } : { lang: L, kind: 'gone' };
    }
    const a = articleBySlug(L, s);
    if (a) return { lang: L, kind: 'article', item: a };
    const o = articleBySlug(O, s);
    return o ? { lang: L, kind: 'moved', to: artPath(L, o) } : { lang: L, kind: 'gone' };
  }
  return null;
}

export default {
  async fetch(req, env = {}) {
    const url = new URL(req.url);
    const p = url.pathname.replace(/\/+$/, '') || '/';
    if (p === '/api/v1/status') {
      const a = await admin(env);
      return json({ ok: true, version: VERSION, index: !noindexOf(a.basic), rules: DATA.rules.length, apps: DATA.apps.length, rulesDate: DATA.rulesDate });
    }
    if (p.startsWith('/api/')) return json({ ok: false, code: 'notfound' }, 404);
    if (p === '/privacy' || p === '/terms') return Response.redirect(INTRO_URL + p, 302);
    if (p === '/robots.txt') return text(robotsTxt((await admin(env)).basic), 'text/plain');
    if (p === '/sitemap.xml') return text(sitemapXml((await admin(env)).basic), 'application/xml');
    if (p === '/llms.txt') return text(llmsTxt(), 'text/plain');
    if (p === '/llms-full.txt') return text(llmsTxt(true), 'text/plain');
    if (p === '/ads.txt') {
      const a = (await admin(env)).basic.adsTxt;
      return a ? text(String(a).trim() + '\n', 'text/plain') : new Response('Not found', { status: 404 });
    }
    const r = route(p);
    if (r) {
      if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Method not allowed', { status: 405 });
      if (r.kind === 'moved') return Response.redirect(url.origin + r.to, 301);
      const { basic, zones } = await admin(env);
      // trang quét: CSP chặt (không mã / quảng cáo bên thứ ba – tên tệp của người dùng hiện trên trang)
      const h = { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'public, max-age=300', 'Content-Security-Policy': r.kind === 'scan' ? cspFor({}, null) : cspFor(basic, zones), ...SEC };
      if (noindexOf(basic)) h['X-Robots-Tag'] = 'noindex, nofollow';
      // mục không còn (đổi tên / bỏ khỏi bộ quy tắc) → 404 thật (không chuyển hướng mềm), trang gợi ý cùng ngôn ngữ
      if ((r.kind === 'rule' || r.kind === 'app') && !r.item) {
        h['X-Robots-Tag'] = 'noindex';
        return new Response(renderHome(r.lang, basic, zones), { status: 404, headers: h });
      }
      if (r.kind === 'gone') {
        h['X-Robots-Tag'] = 'noindex';
        return new Response(renderHub(r.lang, basic, zones), { status: 404, headers: h });
      }
      const html = r.kind === 'home' ? renderHome(r.lang, basic, zones) : r.kind === 'scan' ? renderScan(r.lang, basic, zones)
        : r.kind === 'rule' ? renderRule(r.lang, r.item, basic, zones) : r.kind === 'app' ? renderApp(r.lang, r.item, basic, zones)
        : r.kind === 'hub' ? renderHub(r.lang, basic, zones) : r.kind === 'topic' ? renderTopic(r.lang, r.item, basic, zones)
        : renderArticle(r.lang, r.item, basic, zones);
      return new Response(html, { headers: h });
    }
    if (p.startsWith('/en/')) {
      const { basic, zones } = await admin(env);
      return new Response(renderHub('en', basic, zones), { status: 404, headers: { 'Content-Type': 'text/html; charset=utf-8', 'X-Robots-Tag': 'noindex', 'Content-Security-Policy': cspFor(basic, zones), ...SEC } });
    }
    if (env.ASSETS) return env.ASSETS.fetch(req);
    return new Response('Not found', { status: 404 });
  },
};
