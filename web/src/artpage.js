// tCleanKit web – Blog (/blog, /en/blog), chuyên mục (/blog/cat/<chủ đề>, /en/blog/cat/<topic>) và từng bài
// (/blog/<slug>, /en/blog/<slug>) – cùng kiểu đường dẫn blog tFolderAudit. Nội dung ở articles.js; khung (head, thanh đầu, khối bản
// máy tính, chân trang, mã chèn quản trị, khu vực chèn) dùng chung shell() của page.js.
import { ic } from '../public/icons.js';
import { T, SITE, INTRO_URL, INTRO_URL_EN, PATHS, esc, shell, crumbsLd, artCard, ruleBySlug, ruleName, ruleUrl } from './page.js';
import { TOPICS, ARTICLES, ART_UI, ART_DATE, articleById, artPath, topicPath, topicById } from './articles.js';

const fmtDate = (d, L) => { const [y, m, dd] = d.split('-'); return L === 'en' ? `${y}-${m}-${dd}` : `${dd}/${m}/${y}`; };
const ORG_ID = 'https://www.tinsoftware.net/#org';
const zone = (zones, k) => (zones && zones[k] ? `<div class="zone zone-${k}">${zones[k]}</div>` : '');

/** một khối nội dung: chuỗi = đoạn · mảng = danh sách · { ol } · { code } · { tip } */
function block(b) {
  if (typeof b === 'string') return `<p>${esc(b)}</p>`;
  if (Array.isArray(b)) return `<ul>${b.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>`;
  if (b.ol) return `<ol class="steps">${b.ol.map((x) => `<li>${esc(x)}</li>`).join('')}</ol>`;
  if (b.code) return `<pre class="code"><code>${esc(b.code)}</code></pre>`;
  if (b.tip) return `<p class="tip">${ic('info')}<span>${esc(b.tip)}</span></p>`;
  return '';
}
const sectionHtml = ([h, ...blocks], i) => `<section class="asec" id="m${i + 1}"><h2>${esc(h)}</h2>${blocks.map(block).join('')}</section>`;
const topicName = (id, L) => (topicById(id) || TOPICS[0])[L][0];
const chips = (L, cur = null) => `<nav class="tchips">${TOPICS.map((tp) => `<a href="${topicPath(L, tp)}"${tp === cur ? ' aria-current="page"' : ''}>${ic(tp.icon)}<span>${esc(tp[L][0])}</span></a>`).join('')}</nav>`;
const listLd = (canon, name, desc, L, list) => ({ '@type': 'CollectionPage', '@id': canon + '#page', url: canon, name, description: desc, inLanguage: L, publisher: { '@id': ORG_ID },
  mainEntity: { '@type': 'ItemList', itemListElement: list.map((a, i) => ({ '@type': 'ListItem', position: i + 1, url: SITE + artPath(L, a), name: a[L].title })) } });
const crumbsNav = (L, items) => `<nav class="crumbs"><a href="${PATHS[L].home}">${esc(T[L].crumbs)}</a>${items.map(([n, h]) => ` › ${h ? `<a href="${h}">${esc(n)}</a>` : `<span>${esc(n)}</span>`}`).join('')}</nav>`;

/** trang Blog: các chuyên mục, mỗi chuyên mục lưới thẻ bài */
export function renderHub(lang, basic = {}, zones = null) {
  const L = lang === 'en' ? 'en' : 'vi', u = ART_UI[L];
  const canon = SITE + artPath(L);
  const topics = TOPICS.map((tp) => `<section class="atopic" id="${tp.id}"><h2>${ic(tp.icon)}<a href="${topicPath(L, tp)}">${esc(tp[L][0])}</a></h2><p class="note">${esc(tp[L][1])}</p>
<div class="agrid">${ARTICLES.filter((a) => a.topic === tp.id).map((a) => artCard(a, L)).join('')}</div></section>`).join('');
  const body = `<div class="art">${crumbsNav(L, [[u.hub]])}<h1>${esc(u.hubH1)}</h1><p class="lead">${esc(u.hubLead)}</p>
${chips(L)}${zone(zones, 'top')}${topics}</div>`;
  const ld = [listLd(canon, u.hubTitle, u.hubDesc, L, ARTICLES), crumbsLd(L, [{ name: u.hub, item: canon }])];
  return shell({ lang: L, basic, zones, title: u.hubTitle, desc: u.hubDesc, canon, alt: { vi: SITE + artPath('vi'), en: SITE + artPath('en') }, ld, body, nav: 'blog' });
}

/** trang chuyên mục: các bài của một chủ đề */
export function renderTopic(lang, tp, basic = {}, zones = null) {
  const L = lang === 'en' ? 'en' : 'vi', u = ART_UI[L];
  const canon = SITE + topicPath(L, tp);
  const list = ARTICLES.filter((a) => a.topic === tp.id);
  const title = u.topicTitle.replace('{t}', tp[L][0]);
  let desc = `${tp[L][1]} ${list.map((a) => a[L].name).join(' · ')}`;
  if (desc.length > 165) desc = desc.slice(0, 162).replace(/\s+\S*$/, '') + '…';
  const body = `<div class="art">${crumbsNav(L, [[u.hub, artPath(L)], [tp[L][0]]])}<h1>${esc(tp[L][0])}</h1><p class="lead">${esc(tp[L][1])}</p>${zone(zones, 'top')}
<div class="agrid">${list.map((a) => artCard(a, L)).join('')}</div>
<section class="arel"><h2>${esc(u.others)}</h2>${chips(L, tp)}</section></div>`;
  const ld = [listLd(canon, title, desc, L, list), crumbsLd(L, [{ name: u.hub, item: SITE + artPath(L) }, { name: tp[L][0], item: canon }])];
  return shell({ lang: L, basic, zones, title, desc, canon, alt: { vi: SITE + topicPath('vi', tp), en: SITE + topicPath('en', tp) }, ld, body, nav: 'blog' });
}

/** trang một bài */
export function renderArticle(lang, a, basic = {}, zones = null) {
  const L = lang === 'en' ? 'en' : 'vi', u = ART_UI[L], c = a[L];
  const canon = SITE + artPath(L, a);
  const intro = L === 'en' ? INTRO_URL_EN : INTRO_URL;
  const tp = topicById(a.topic);
  const date = a.date || ART_DATE, upd = a.upd || date;
  const rel = (a.rel || []).map(articleById).filter(Boolean);
  const more = ARTICLES.filter((x) => x.topic === a.topic && x !== a && !rel.includes(x));
  const rules = (a.rules || []).map(ruleBySlug).filter(Boolean);
  const btns = `${a.web ? `<a class="btn pri" href="${PATHS[L].scan}">${ic('folder-search')}<span>${esc(u.tryWeb)}</span></a>` : ''}<a class="btn${a.web ? '' : ' pri'}" href="${intro}">${ic('download')}<span>${esc(u.desk)}</span></a>`;
  const body = `<div class="art">${crumbsNav(L, [[u.hub, artPath(L)], [tp[L][0], topicPath(L, tp)]])}
<article><h1>${esc(c.title)}</h1><p class="lead">${esc(c.lead)}</p>
${c.ans ? `<div class="box ans" id="tra-loi-nhanh"><b>${ic('sparkles')}${esc(u.ans)}</b><p>${esc(c.ans)}</p></div>` : ''}
<p class="ameta">${ic('calendar')}<span>${esc(u.upd)} <time datetime="${upd}">${fmtDate(upd, L)}</time></span><span class="tag">${esc(a.web ? u.web : u.pc)}</span></p>${zone(zones, 'top')}
<nav class="toc box"><b>${esc(u.toc)}</b><ol>${c.s.map(([h], i) => `<li><a href="#m${i + 1}">${esc(h)}</a></li>`).join('')}<li><a href="#hoi-dap">${esc(u.faq)}</a></li></ol></nav>
${c.s.map(sectionHtml).join('')}
<aside class="box cta"><h2>${ic('brush-cleaning')}${esc(u.doH)}</h2><p>${esc(c.cta)}</p><p class="note">${esc(a.web ? u.webOk : u.deskOnly)}</p><div class="row">${btns}</div></aside>
${rules.length ? `<section class="arel"><h2>${ic('list-checks')}${esc(u.rules)}</h2><ul>${rules.map((r) => `<li><a href="${ruleUrl(r, L)}">${esc(ruleName(r, L))}</a></li>`).join('')}</ul></section>` : ''}
<section class="faq" id="hoi-dap"><h2>${esc(u.faq)}</h2>${c.faq.map(([q, x]) => `<details class="box" open><summary>${esc(q)}</summary><p>${esc(x)}</p></details>`).join('')}</section></article>
${rel.length ? `<section class="arel"><h2>${esc(u.related)}</h2><div class="agrid">${rel.map((x) => artCard(x, L)).join('')}</div></section>` : ''}
${more.length ? `<section class="arel"><h2>${esc(u.more)}</h2><ul>${more.map((x) => `<li><a href="${artPath(L, x)}">${esc(x[L].name)}</a></li>`).join('')}</ul></section>` : ''}
<p><a class="btn sm" href="${artPath(L)}">${ic('book-open')}<span>${esc(u.all)}</span></a></p></div>`;
  const ld = [
    { '@type': 'TechArticle', '@id': canon + '#article', headline: c.title, name: c.name, description: c.desc, inLanguage: L, url: canon, image: SITE + '/og-' + L + '.png',
      datePublished: date, dateModified: upd, author: { '@id': ORG_ID }, publisher: { '@id': ORG_ID }, mainEntityOfPage: canon, articleSection: tp[L][0],
      // AIO: câu trả lời ngắn cho trợ lý AI / AI Overviews trích dẫn; speakable chỉ vùng tiêu đề + trả lời nhanh
      ...(c.ans ? { abstract: c.ans, speakable: { '@type': 'SpeakableSpecification', cssSelector: ['h1', '.ans p'] } } : {}),
      about: { '@type': 'SoftwareApplication', name: 'tCleanKit', url: intro, applicationCategory: 'UtilitiesApplication', operatingSystem: 'Windows, macOS, Linux' } },
    { '@type': 'FAQPage', '@id': canon + '#faq', mainEntity: c.faq.map(([q, x]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: x } })) },
    crumbsLd(L, [{ name: u.hub, item: SITE + artPath(L) }, { name: tp[L][0], item: SITE + topicPath(L, tp) }, { name: c.name, item: canon }]),
  ];
  return shell({ lang: L, basic, zones, title: c.title.length <= 58 ? `${c.title} | tCleanKit` : c.title, desc: c.desc, canon,
    alt: { vi: SITE + artPath('vi', a), en: SITE + artPath('en', a) }, ld, body, nav: 'blog', ogType: 'article' });
}
