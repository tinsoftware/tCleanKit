// tCleanKit web – trang Quét thư mục (/quet · /en/scan). Chọn thư mục: File System Access API (Chrome / Edge / Opera máy tính)
// hoặc <input webkitdirectory> (Firefox, Safari). CHỈ ĐỌC tên, cỡ, ngày sửa – không mở nội dung, không xoá, không gửi đi đâu.
// Phân loại: ./junk.js (dùng chung kiểm thử).
import { ic } from './icons.js';
import { analyze, toCsv, fmtSize, SKIP_DIRS } from './junk.js';

const C = JSON.parse(document.getElementById('cfg').textContent), L = C.lang;
const $ = (s, r = document) => r.querySelector(s);
const h = (x) => String(x == null ? '' : x).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const tr = (k, o = {}) => String(C[k] || k).replace(/\{(\w+)\}/g, (_, x) => (o[x] != null ? o[x] : ''));
const N = (n) => String(n).replace(/\B(?=(\d{3})+(?!\d))/g, L === 'en' ? ',' : '.');
const S = (n) => fmtSize(n, L);
const NF = (n) => tr(n === 1 ? 'nFile' : 'nFiles', { n: N(n) });
const D = (ms) => { if (!ms) return C.never; const d = new Date(ms), z = (x) => String(x).padStart(2, '0'); return `${d.getFullYear()}-${z(d.getMonth() + 1)}-${z(d.getDate())}`; };
const nm = (r) => (L === 'en' ? r.en : r.vi), hw = (r) => (L === 'en' ? r.how_en : r.how_vi);
const RISK_IC = ['shield-check', 'triangle-alert'];
const badge = (risk) => `<span class="badge r${risk}">${ic(RISK_IC[risk])}${h(C.risk[risk])}</span>`;
const MAX = 100;

const root = $('#scan'), res = $('#res', root), pickBtn = $('#pick', root), inp = $('#inp', root);
let files = null, rootName = '', lastDir = null, busy = false, stop = false, errs = 0, stopped = false, months = 6, result = null;
const full = (p) => (p ? rootName + '/' + p : rootName);

// ── đọc thư mục ──
async function walkHandle(dir) {
  const out = [], stack = [{ d: dir, p: '' }];
  let last = 0;
  while (stack.length && !stop) {
    const { d, p } = stack.pop(), pend = [];
    try {
      for await (const [name, e] of d.entries()) {
        if (e.kind === 'directory') { if (!SKIP_DIRS.includes(name)) stack.push({ d: e, p: p ? p + '/' + name : name }); }
        else pend.push([name, e]);
      }
    } catch { errs++; continue; }
    for (let i = 0; i < pend.length && !stop; i += 64) {
      await Promise.all(pend.slice(i, i + 64).map(async ([name, e]) => {
        try { const f = await e.getFile(); out.push({ p: p ? p + '/' + name : name, s: f.size, m: f.lastModified }); } catch { errs++; }
      }));
    }
    if (performance.now() - last > 250) { last = performance.now(); progress(out.length); }
  }
  return out;
}
function fromInput(list) {
  const out = [];
  for (const f of list) {
    const rp = f.webkitRelativePath || f.name, cut = rp.indexOf('/');
    if (!rootName) rootName = cut > 0 ? rp.slice(0, cut) : C.root;
    const p = cut > 0 ? rp.slice(cut + 1) : rp;
    if (p.split('/').some((x) => SKIP_DIRS.includes(x))) continue;
    out.push({ p, s: f.size, m: f.lastModified });
  }
  return out;
}
function progress(n) {
  res.innerHTML = `<div class="prog">${ic('loader-circle', 'ic spin')}<b>${h(C.reading)}: ${h(tr('nFiles', { n: N(n) }))}</b><button type="button" class="btn sm" id="stop">${ic('square')}<span>${h(C.stop)}</span></button></div>`;
  $('#stop', res).onclick = () => { stop = true; };
}
async function scanDir(dir) {
  if (busy) return;
  busy = true; stop = false; errs = 0; rootName = dir.name || C.root; lastDir = dir; progress(0);
  try { files = await walkHandle(dir); } finally { busy = false; }
  stopped = stop; show();
}
async function pick() {
  if (busy) return;
  if (!window.showDirectoryPicker) { inp.click(); return; }
  let dir;
  try { dir = await window.showDirectoryPicker({ id: 'tck-web', mode: 'read' }); } catch { return; /* huỷ */ }
  await scanDir(dir);
}

// ── kết quả ──
function show() {
  result = analyze(files, { staleDays: months * 30 });
  const r = result;
  const stats = `<div class="stats"><div><small>${h(C.stFiles)}</small><b>${h(NF(r.files))}</b></div><div><small>${h(C.stSize)}</small><b>${S(r.bytes)}</b></div>
<div class="ok"><small>${h(C.stSafe)}</small><b>${S(r.safe)}</b></div><div class="warn"><small>${h(C.stConsider)}</small><b>${S(r.consider)}</b></div></div>`;
  const notes = [stopped ? C.stopped : '', errs ? tr('unread', { n: N(errs) }) : ''].filter(Boolean).map((x) => `<p class="note">${h(x)}</p>`).join('');
  const tools = `<div class="row"><b class="rname">${ic('folder-open')}${h(rootName)}</b><span class="grow"></span>${r.projects.length || r.groups.length ? `<button type="button" class="btn sm" id="csv">${ic('file-spreadsheet')}<span>${h(C.csv)}</span></button>` : ''}<button type="button" class="btn sm" id="rescan">${ic('rotate-ccw')}<span>${h(C.rescan)}</span></button></div>`;
  let body = '';
  if (r.projects.length) {
    const sel = `<label class="note">${h(C.staleSel)} <select id="months">${[3, 6, 12, 24].map((m) => `<option value="${m}"${m === months ? ' selected' : ''}>${h(tr('months', { n: m }))}</option>`).join('')}</select></label>`;
    body += `<section class="res-part"><h3>${ic('code')}${h(C.projH)} <small>${N(r.projects.length)}</small></h3><p class="note">${h(C.projLead)}</p>${sel}
${r.projects.slice(0, MAX).map((pr) => `<details class="jp${pr.stale ? ' stale' : ''}"><summary><span class="jp-h"><b class="path">${h(full(pr.root))}</b>${pr.stale ? `<span class="badge l-consider">${ic('clock')}${h(C.stale)}</span>` : ''}${pr.types.map((x) => `<span class="tag">${h(x)}</span>`).join('')}</span><span class="jp-s"><b>${S(pr.bytes)}</b><small>${h(C.lastEdit)}: ${D(pr.last)}</small></span></summary>
<ul class="arts">${pr.artifacts.map((a) => `<li><div class="jp-h"><code>${h(a.path.slice(a.root ? a.root.length + 1 : 0))}</code>${badge(a.rule.risk)}<span class="grow"></span><b>${S(a.bytes)}</b><small>${h(NF(a.files))}</small></div><p class="note">${h(nm(a.rule))} – ${h(hw(a.rule))}</p>${a.rule.cmd ? `<pre class="code"><code>${h(a.rule.cmd)}</code></pre>` : ''}</li>`).join('')}</ul></details>`).join('')}
${r.projects.length > MAX ? `<p class="note">${h(tr('more', { n: N(r.projects.length - MAX) }))}</p>` : ''}</section>`;
  }
  for (const g of r.groups) {
    body += `<section class="res-part"><details class="jg"><summary><span class="jp-h">${ic(g.rule.icon)}<b>${h(nm(g.rule))}</b>${badge(g.rule.risk)}<small>${h(NF(g.items.length))}</small></span><span class="jp-s"><b>${S(g.bytes)}</b></span></summary>
<p class="note">${h(hw(g.rule))}</p><div class="scroll"><table><thead><tr><th>${h(C.colPath)}</th><th class="r">${h(C.colSize)}</th><th class="r">${h(C.colDate)}</th></tr></thead><tbody>
${g.items.slice(0, MAX).map((f) => `<tr><td class="path">${h(full(f.p))}</td><td class="r">${S(f.s)}</td><td class="r">${D(f.m)}</td></tr>`).join('')}</tbody></table></div>
${g.items.length > MAX ? `<p class="note">${h(tr('more', { n: N(g.items.length - MAX) }))}</p>` : ''}</details></section>`;
  }
  if (!body) body = `<p class="tidy">${ic('sparkles')}<b>${h(C.noJunk)}</b></p>`;
  res.innerHTML = tools + stats + notes + body + `<p class="note del">${ic('info')}<span>${h(C.delNote)}</span></p>`;
  bind();
}
function bind() {
  const rs = $('#rescan', res); if (rs) rs.onclick = () => { if (lastDir) void scanDir(lastDir); else void pick(); };
  const ms = $('#months', res); if (ms) ms.onchange = () => { months = Number(ms.value); show(); };
  const cv = $('#csv', res); if (cv) cv.onclick = csv;
  for (const pre of res.querySelectorAll('pre.code')) {
    const b = document.createElement('button');
    b.type = 'button'; b.className = 'cp'; b.innerHTML = ic('copy') + '<span>' + h(C.copy) + '</span>';
    b.onclick = async () => { try { await navigator.clipboard.writeText(pre.querySelector('code').textContent); b.lastChild.textContent = C.copied; setTimeout(() => { b.lastChild.textContent = C.copy; }, 1500); } catch { /* bị chặn */ } };
    pre.appendChild(b);
  }
}
function csv() {
  const r = result, rows = [];
  for (const pr of r.projects) for (const a of pr.artifacts) rows.push([nm(a.rule), C.risk[a.rule.risk], full(a.path), a.bytes, D(pr.last), full(pr.root), pr.stale ? C.stale : '']);
  for (const g of r.groups) for (const f of g.items) rows.push([nm(g.rule), C.risk[g.rule.risk], full(f.p), f.s, D(f.m), '', '']);
  const head = L === 'en' ? ['Kind', 'Level', 'Path', 'Bytes', 'Modified / last edited', 'Project', 'Stale'] : ['Loại', 'Mức', 'Đường dẫn', 'Byte', 'Ngày sửa / sửa lần cuối', 'Dự án', 'Ít dùng'];
  const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob([toCsv(head, rows)], { type: 'text/csv;charset=utf-8' }));
  a.download = (L === 'en' ? 'junk-' : 'rac-') + rootName.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[^\w.-]+/g, '-') + '.csv';
  a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 2000);
}

// ── khởi động ──
const canPick = !!window.showDirectoryPicker || 'webkitdirectory' in document.createElement('input');
if (canPick) {
  pickBtn.disabled = false;
  pickBtn.onclick = () => void pick();
  inp.onchange = () => {
    const l = inp.files; if (!l || !l.length) return;
    rootName = ''; lastDir = null; errs = 0; stopped = false;
    files = fromInput(l); inp.value = ''; show();
  };
} else res.innerHTML = `<p class="note">${h(C.noPick)}</p>`;
