#!/usr/bin/env python3
"""tCleanKit – kiểm thử chương trình nhận của extension trình duyệt "tKit tinsoftware" (Native Messaging, tck_nativehost).

  python3 scripts/test_nativehost.py <tckcli> <thư mục tạm>

Trình duyệt chạy bản dòng lệnh với tham số chrome-extension://<id>/ – khung tin = 4 byte độ dài (little-endian) + JSON UTF-8.
HOME / TCK_DATA / XDG_* trỏ vào thư mục tạm (không lẫn sổ app của máy). "Bản giao diện" là script giả (ghi lại tham số được gọi)
qua ManualPath của tKit Link (TKIT_APPS_INI) – không mở cửa sổ thật.
Kiểm tra: tkit.hello (pages, actions), tck.clean / tck.browsers / tkit.open mở đúng --page, lỗi bad_params / unknown_method,
tkit.status đọc runs.json + settings.json, tck.scan quét chỉ đọc (tệp rác giả vẫn còn), Firefox (tham số 2 = tkit@tinsoftware.net)."""
import json, os, struct, subprocess, sys, time

CLI, T = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
EXT = 'chrome-extension://nijjajgpikhdjfnophlofihfamkgcmfd/'
fails = 0


def check(name, cond, info=''):
    global fails
    print(('OK   ' if cond else 'LỖI ') + name + ('' if cond else '  ' + str(info)[:600]))
    if not cond:
        fails += 1


def enc(o):
    b = json.dumps(o, ensure_ascii=False).encode()
    return struct.pack('<I', len(b)) + b


def run(msgs, env, args=None):
    p = subprocess.run([CLI] + (args or [EXT]), input=b''.join(enc(m) for m in msgs), capture_output=True, timeout=90, env=env)
    out, prog, d, i = {}, [], p.stdout, 0
    while i + 4 <= len(d):
        n = struct.unpack('<I', d[i:i + 4])[0]
        o = json.loads(d[i + 4:i + 4 + n].decode())
        if 'progress' in o:
            prog.append(o)
        else:
            out[o.get('id')] = o
        i += 4 + n
    check('khung tin đọc hết (không lẫn chữ khác trong stdout)', i == len(d) and len(d) > 0, d[i:i + 80])
    return out, prog


def wait_launch(f):
    for _ in range(50):
        if os.path.exists(f) and open(f, encoding='utf-8').read().count('\n') >= 2:
            time.sleep(0.05)
            return open(f, encoding='utf-8').read().splitlines()
        time.sleep(0.1)
    return []


home, data, fake = os.path.join(T, 'home'), os.path.join(T, 'data'), os.path.join(T, 'gui')
for d in (home, data, fake):
    os.makedirs(d, exist_ok=True)
launched = os.path.join(T, 'launched.txt')
gui = os.path.join(fake, 'tCleanKit')
with open(gui, 'w') as f:
    f.write('#!/bin/sh\nprintf "%%s\\n" "$@" > "%s"\n' % launched)
os.chmod(gui, 0o755)
apps = os.path.join(T, 'apps.ini')
with open(apps, 'w', encoding='utf-8') as f:
    f.write('[tCleanKit]\nManualPath=%s\n' % gui)
# rác giả (quy tắc lin.thumbs, mặc định được chọn) – tck.scan phải thấy mà KHÔNG xoá
junk = os.path.join(home, '.cache', 'thumbnails', 'large', 'a.png')
os.makedirs(os.path.dirname(junk), exist_ok=True)
with open(junk, 'wb') as f:
    f.write(os.urandom(300000))
old = time.time() - 10 * 86400
os.utime(junk, (old, old))
env = dict(os.environ, HOME=home, TCK_DATA=data, TKIT_APPS_INI=apps, XDG_CACHE_HOME=os.path.join(home, '.cache'),
           XDG_DATA_HOME=os.path.join(home, '.local', 'share'), XDG_CONFIG_HOME='', LANG='C.UTF-8')

r, _ = run([{'id': 1, 'method': 'tkit.hello', 'lang': 'vi'},
            {'id': 2, 'method': 'tck.clean', 'lang': 'vi'}], env)
h = r.get(1, {}).get('result', {})
check('tkit.hello: key tck, app tCleanKit, protocol 1', h.get('key') == 'tck' and h.get('app') == 'tCleanKit' and h.get('protocol') == 1, h)
pages = {p['id']: p['label'] for p in h.get('pages', [])}
check('tkit.hello: 8 trang (clean … settings), nhãn tiếng Việt',
      list(pages) == ['clean', 'details', 'storage', 'ai', 'apps', 'software', 'history', 'settings'] and pages['clean'] == 'Dọn dẹp', pages)
acts = {a['id']: a for a in h.get('actions', [])}
check('tkit.hello: tck.clean · tck.browsers (popup · action) · tck.scan (popup · read)',
      acts.get('tck.clean', {}).get('contexts') == ['popup'] and acts['tck.clean']['kind'] == 'action'
      and acts.get('tck.browsers', {}).get('contexts') == ['popup'] and acts['tck.browsers']['kind'] == 'action'
      and acts.get('tck.scan', {}).get('contexts') == ['popup'] and acts['tck.scan']['kind'] == 'read', acts)
check('tkit.hello: pro / update / page', 'pro' in h and 'update' in h and h.get('page') == 'https://tinsoftware.net/app/tcleankit', h)
res = r.get(2, {}).get('result', {})
check('tck.clean: "Đã mở trong tCleanKit"', res.get('summary') == 'Đã mở trong tCleanKit' and res.get('level') == 'ok', r.get(2))
a = wait_launch(launched)
check('tck.clean: mở bản giao diện --page clean', a == ['--page', 'clean'], a)

os.remove(launched)
r, _ = run([{'id': 3, 'method': 'tck.browsers', 'lang': 'en'}], env)
check('tck.browsers (en): "Opened in tCleanKit"', r.get(3, {}).get('result', {}).get('summary') == 'Opened in tCleanKit', r.get(3))
a = wait_launch(launched)
check('tck.browsers: --page browser', a == ['--page', 'browser'], a)

os.remove(launched)
r, _ = run([{'id': 4, 'method': 'tkit.open', 'params': {'page': 'history'}}], env)
check('tkit.open history: ok', r.get(4, {}).get('result', {}).get('ok') is True, r.get(4))
a = wait_launch(launched)
check('tkit.open: --page history', a == ['--page', 'history'], a)

# lịch sử giả: 2 lần dọn (lần sau đã hoàn tác) + lần quét gần nhất
with open(os.path.join(data, 'runs.json'), 'w', encoding='utf-8') as f:
    json.dump([{'id': '20261220-100000', 'at': 46376.4166, 'source': 'gui', 'bytes': 1572864000, 'files': 10},
               {'id': '20261221-100000', 'at': 46377.4166, 'source': 'gui', 'bytes': 5, 'undone': True}], f)
with open(os.path.join(data, 'settings.json'), 'w', encoding='utf-8') as f:
    json.dump({'lastScanBytes': 2147483648, 'lastScanAt': 46378.5}, f)
r, prog = run([{'id': 5, 'method': 'tkit.open', 'params': {'page': 'khong-co'}},
               {'id': 6, 'method': 'khong.co'},
               {'id': 7, 'method': 'tkit.status', 'lang': 'vi'},
               {'id': 8, 'method': 'tck.scan', 'lang': 'vi'}], env)
err = lambda k: r.get(k, {}).get('error', {}).get('code')
check('tkit.open trang lạ → bad_params', err(5) == 'bad_params', r.get(5))
check('lệnh lạ → unknown_method', err(6) == 'unknown_method', r.get(6))
ln = r.get(7, {}).get('result', {}).get('lines', [])
txt = ' | '.join(x.get('text', '') for x in ln)
check('tkit.status: lần dọn gần nhất (bỏ lần đã hoàn tác) + lần quét gần nhất',
      len(ln) == 2 and txt.startswith('Lần dọn gần nhất: 20/12/2026') and '1.46 GB' in txt.replace(',', '.') and '2.00 GB' in txt.replace(',', '.')
      and ln[1].get('level') == 'warn', ln)
sc = r.get(8, {}).get('result', {})
check('tck.scan: thấy rác giả (≥ 300 KB), bảng nhiều cột, nút tkit.open clean',
      sc.get('bytes', 0) >= 300000 and sc.get('table', {}).get('cols', [None])[0] == 'Nhóm rác' and sc.get('partial') is False
      and any(b.get('method') == 'tkit.open' and b.get('params', {}).get('page') == 'clean' for b in sc.get('buttons', [])), sc)
check('tck.scan: có tin tiến độ', len(prog) > 0 or sc.get('summary', '').endswith('0 giây'), prog[:2])
check('tck.scan: chỉ đọc – tệp rác giả vẫn còn', os.path.exists(junk))
check('tck.scan / tkit.status: không ghi runs.json / settings.json',
      json.load(open(os.path.join(data, 'settings.json'))).get('lastScanBytes') == 2147483648)

# Firefox: <tệp khai báo> tkit@tinsoftware.net
r, _ = run([{'id': 9, 'method': 'tkit.hello'}], env, [os.path.join(T, 'net.tinsoftware.tck.json'), 'tkit@tinsoftware.net'])
check('Firefox: tkit.hello', r.get(9, {}).get('result', {}).get('key') == 'tck', r.get(9))

print('== TẤT CẢ ĐẠT' if fails == 0 else '== CÓ %d LỖI' % fails)
sys.exit(1 if fails else 0)
