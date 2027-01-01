#!/usr/bin/env python3
"""tCleanKit – sinh tài nguyên nhúng vào exe (theo khuôn tFolderAudit / tVideoAuto).
- Biểu tượng Lucide (gói npm lucide-static) → PNG nhiều cỡ, nhiều màu.
- Logo tck-logo.svg → PNG 64/256 và tck.ico (16…256) cho exe.
- Danh sách tài nguyên cho lazres → assets/tck_assets.res
Cách chạy: scripts/build-assets.sh (tự tải lucide-static, cần python3 + cairosvg + pillow)."""
import os, re, sys, io
import cairosvg
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ASSETS = os.path.join(ROOT, 'assets')
OUT = os.path.join(ASSETS, 'gen')
LUCIDE = sys.argv[1]  # thư mục icons/ của lucide-static
os.makedirs(OUT, exist_ok=True)

COLORS = {'O': '#15803D', 'W': '#FFFFFF', 'D': '#334155', 'G': '#D99A00', 'R': '#DC2626', 'M': '#64748B', 'B': '#2563EB', 'L': '#B4BDC9'}
SIZES = [16, 20, 24, 32, 40]
ICONS = {
    'W': 'rotate-cw play square download file-down refresh-cw copy external-link check x plus pencil trash-2 save search scan-search power terminal monitor globe wrench shield-check zap book-open settings-2 languages a-large-small cloud-download info folder-open file-text list lock bot clipboard-copy upload server hard-drive cpu box circle-help laptop key shopping-cart link sparkles brush-cleaning list-checks message-circle app-window package history undo-2 archive-restore calendar-clock layers arrow-right-left eraser triangle-alert shield-alert gauge funnel folder-plus folder-minus tag plug clapperboard gamepad-2 folder-input shrink expand monitor-cog package-minus rocket store memory-stick clock rotate-ccw activity circle-x clipboard clipboard-x life-buoy usb trending-down building-2 puzzle shield',
    'D': 'square-terminal badge-check play square download file-down refresh-cw copy external-link check x plus pencil trash-2 save search scan-search power terminal monitor globe wrench shield-check zap book-open settings-2 languages a-large-small cloud-download info folder-open file-text list lock bot clipboard-copy upload server hard-drive cpu box circle-help laptop key shopping-cart link sparkles brush-cleaning list-checks message-circle app-window package history undo-2 archive-restore calendar-clock layers arrow-right-left eraser triangle-alert shield-alert gauge funnel folder-plus folder-minus tag rotate-ccw chevrons-up-down chevrons-down-up plug clapperboard gamepad-2 folder-input shrink expand monitor-cog package-minus rocket store memory-stick clock activity circle-x clipboard clipboard-x eye eye-off life-buoy archive cloud usb trending-down building-2 puzzle shield',
    'M': 'folder-code chevron-down chevron-right chevron-up minus plus sparkles list-checks bot app-window package history settings monitor globe message-circle terminal server search star hard-drive folder-input shrink monitor-cog package-minus rocket lock circle-help activity life-buoy usb trending-down building-2 gauge puzzle shield shield-check store scan-search external-link',
    'B': 'code-xml folder-code badge-check check sparkles list-checks bot app-window package history settings settings-2 book-open terminal monitor globe message-circle server calendar-clock link key star refresh-cw undo-2 hard-drive folder-input shrink monitor-cog package-minus rocket activity life-buoy usb trending-down building-2 gauge puzzle shield shield-check store scan-search external-link',
    'G': 'shield-check triangle-alert circle-alert memory-stick clock clipboard',
    'R': 'heart trash-2 triangle-alert shield-alert',
    'O': 'shield-check circle-check',
}

entries = []  # (file, resname)

def render_icon(name, ckey, size):
    svg = open(os.path.join(LUCIDE, name + '.svg'), encoding='utf-8').read()
    svg = svg.replace('stroke="currentColor"', 'stroke="%s"' % COLORS[ckey])
    # nét 2px ở cỡ 24 → giữ độ dày trực quan ổn ở 16
    if size <= 16:
        svg = re.sub(r'stroke-width="[\d.]+"', 'stroke-width="2.25"', svg)
    png = cairosvg.svg2png(bytestring=svg.encode(), output_width=size, output_height=size)
    res = 'I_%s_%s_%d' % (name.upper().replace('-', '_'), ckey, size)
    fn = os.path.join(OUT, res.lower() + '.png')
    open(fn, 'wb').write(png)
    entries.append((fn, res))

for ckey, names in ICONS.items():
    for n in names.split():
        for s in SIZES:
            render_icon(n, ckey, s)

logo = os.path.join(ASSETS, 'brand', 'tck-logo.svg')
for s in (32, 64, 128, 256):
    fn = os.path.join(OUT, 'logo_%d.png' % s)
    cairosvg.svg2png(url=logo, write_to=fn, output_width=s, output_height=s)
    entries.append((fn, 'LOGO_%d' % s))
# logo các app tinsoftware khác (ô giới thiệu ở thanh trạng thái – tck_promo): assets/brand/apps/<khoá>.svg → APP_<KHOÁ>_<cỡ>
APPS = os.path.join(ASSETS, 'brand', 'apps')
for f in sorted(os.listdir(APPS)):
    if f.endswith('.svg'):
        key = f[:-4].upper()
        for s in (16, 20, 24, 32, 40):
            fn = os.path.join(OUT, 'app_%s_%d.png' % (key.lower(), s))
            cairosvg.svg2png(url=os.path.join(APPS, f), write_to=fn, output_width=s, output_height=s)
            entries.append((fn, 'APP_%s_%d' % (key, s)))
        # lục giác app tKit hai bên màn hình lớn thẻ Dọn dẹp (tck_stage – tự thu phóng mượt)
        fn = os.path.join(OUT, 'st_kit_%s.png' % key.lower())
        cairosvg.svg2png(url=os.path.join(APPS, f), write_to=fn, output_width=192, output_height=192)
        entries.append((fn, 'ST_KIT_%s' % key))
# thẻ Dọn dẹp (tck_stage): hình tự vẽ assets/stage/*.svg → ST_<TÊN> (cỡ cố định, app tự thu phóng mượt)
STAGE = os.path.join(ASSETS, 'stage')
ST_SIZE = {'monitor': (1600, 1152), 'beam': (1024, 80), 'robot': (240, 240), 'bin': (192, 192), 'sparkle': (96, 96), 'puff': (96, 96)}
for f in sorted(os.listdir(STAGE)):
    if f.endswith('.svg'):
        k = f[:-4]
        w, h = ST_SIZE.get(k, (320, 320) if k.startswith('btn_') else (160, 160))
        fn = os.path.join(OUT, 'st_%s.png' % k)
        cairosvg.svg2png(url=os.path.join(STAGE, f), write_to=fn, output_width=w, output_height=h)
        entries.append((fn, 'ST_%s' % k.upper()))
# icon exe: cỡ nhỏ dạng BMP 32-bit (tương thích mọi loader, kể cả LCL), 256 dạng PNG
def write_ico(path, src_svg, sizes):
    import io, struct
    frames = []
    for s in sizes:
        png = cairosvg.svg2png(url=src_svg, output_width=s, output_height=s)
        if s >= 256:
            frames.append((s, png))
            continue
        im = Image.open(io.BytesIO(png)).convert('RGBA')
        px = im.load()
        xor = bytearray()
        for y in range(s - 1, -1, -1):
            for x in range(s):
                r, g, b, a = px[x, y]
                xor += bytes((b, g, r, a))
        row = ((s + 31) // 32) * 4
        andm = bytes(row * s)
        hdr = struct.pack('<IiiHHIIiiII', 40, s, s * 2, 1, 32, 0, len(xor) + len(andm), 0, 0, 0, 0)
        frames.append((s, hdr + bytes(xor) + andm))
    out = struct.pack('<HHH', 0, 1, len(frames))
    off = 6 + 16 * len(frames)
    body = b''
    for s, data in frames:
        out += struct.pack('<BBBBHHII', s % 256, s % 256, 0, 0, 1, 32, len(data), off)
        off += len(data)
        body += data
    open(path, 'wb').write(out + body)

write_ico(os.path.join(ASSETS, 'brand', 'tck.ico'), logo, [16, 20, 24, 32, 40, 48, 64, 128, 256])
# Lazarus lấy icon exe từ <tên dự án>.ico cạnh tck.lpi (Icon Value="0") → chép ra gốc repo
import shutil
shutil.copyfile(os.path.join(ASSETS, 'brand', 'tck.ico'), os.path.join(ASSETS, '..', 'tck.ico'))
# icon .app macOS
im1024 = Image.open(__import__('io').BytesIO(cairosvg.svg2png(url=logo, output_width=1024, output_height=1024))).convert('RGBA')
im1024.save(os.path.join(ASSETS, 'brand', 'tck.icns'), sizes=[(16, 16), (32, 32), (64, 64), (128, 128), (256, 256), (512, 512), (1024, 1024)])

fonts = os.path.join(ASSETS, 'fonts')
for f, r in (('Exo2-Regular.ttf', 'FONT_EXO2_R'), ('Exo2-Bold.ttf', 'FONT_EXO2_B'),
             ('ChakraPetch-SemiBold.ttf', 'FONT_CHAKRA_SB'), ('ChakraPetch-Bold.ttf', 'FONT_CHAKRA_B')):
    entries.append((os.path.join(fonts, f), r))

with open(os.path.join(OUT, 'reslist.txt'), 'w') as fh:
    for fn, res in entries:
        fh.write('%s=%s\n' % (fn, res))
print(len(entries), 'tài nguyên')
