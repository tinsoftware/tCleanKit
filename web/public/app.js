// tCleanKit web – phần chạy trên trình duyệt: sáng / tối, tìm nhanh + lọc hệ điều hành ở trang chủ, nút chép lệnh.
// Trang dựng sẵn trên Worker (src/page.js); chữ lấy từ <script type="application/json" id="cfg">.
// Trang Quét thư mục (/quet · /en/scan) nạp thêm ./scan.js.
import { ic } from './icons.js';

const C = JSON.parse(document.getElementById('cfg').textContent);
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const fold = (s) => String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D').toLowerCase();

// ── sáng / tối: cookie ts_theme dùng chung *.tinsoftware.net (đọc ở theme.js trước khi vẽ) ──
const th = $('#th');
const setTh = () => { th.innerHTML = ic(document.documentElement.dataset.theme === 'dark' ? 'moon' : 'sun'); };
setTh();
th.onclick = () => {
  const d = document.documentElement, n = d.dataset.theme === 'dark' ? 'light' : 'dark';
  d.dataset.theme = n;
  const dom = location.hostname.endsWith('tinsoftware.net') ? '; domain=.tinsoftware.net' : '';
  document.cookie = `ts_theme=${n}; path=/; max-age=31536000; SameSite=Lax${location.protocol === 'https:' ? '; Secure' : ''}${dom}`;
  setTh();
};

// ── tìm nhanh (bỏ dấu, mọi từ phải khớp) + lọc hệ điều hành – nhớ trong địa chỉ ?q=…&os=… ──
const q = $('#q'), seg = $('#os');
if (q && seg) {
  let os = '';
  const apply = () => {
    const words = fold(q.value).split(/\s+/).filter(Boolean);
    let any = false;
    for (const it of $$('.items .item')) {
      const okOs = !os || (it.dataset.os || '').split(' ').includes(os);
      const okQ = words.every((w) => (it.dataset.k || '').includes(w));
      it.hidden = !(okOs && okQ);
      any = any || !it.hidden;
    }
    for (const g of $$('.grp')) g.hidden = !$$('.item', g).some((it) => !it.hidden);
    // chỉ các phần có nhóm cẩm nang – khối Blog (#bai-viet) không có .grp, không được ẩn theo bộ lọc
    for (const pt of $$('.part')) if ($$('.grp', pt).length) pt.hidden = !$$('.grp', pt).some((g) => !g.hidden);
    $('#nohit').hidden = any;
    const u = new URL(location.href);
    if (q.value.trim()) u.searchParams.set('q', q.value.trim()); else u.searchParams.delete('q');
    if (os) u.searchParams.set('os', os); else u.searchParams.delete('os');
    history.replaceState(null, '', u);
  };
  const setOs = (v) => { os = v; for (const b of $$('button', seg)) b.classList.toggle('on', b.dataset.os === os); };
  seg.onclick = (e) => { const b = e.target.closest('button'); if (b) { setOs(b.dataset.os); apply(); } };
  q.oninput = apply;
  const p = new URLSearchParams(location.search);
  if (p.get('q')) q.value = p.get('q');
  if (['win', 'mac', 'linux'].includes(p.get('os'))) setOs(p.get('os'));
  if (p.get('q') || p.get('os')) apply();
}

// ── nút chép cho khối lệnh ──
for (const pre of $$('pre.code')) {
  const b = document.createElement('button');
  b.type = 'button';
  b.className = 'cp';
  b.innerHTML = ic('copy') + '<span>' + C.copy + '</span>';
  b.onclick = async () => {
    try {
      await navigator.clipboard.writeText(pre.querySelector('code').textContent);
      b.lastChild.textContent = C.copied;
      setTimeout(() => { b.lastChild.textContent = C.copy; }, 1500);
    } catch { /* trình duyệt chặn */ }
  };
  pre.appendChild(b);
}

// ── trang Quét thư mục ──
if (document.getElementById('scan')) import('./scan.js');
