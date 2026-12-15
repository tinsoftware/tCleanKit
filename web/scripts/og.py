#!/usr/bin/env python3
"""Ảnh chia sẻ (Open Graph) 1200×630 cho bản web: public/og-vi.png, public/og-en.png.
Chạy từ thư mục web/: python3 scripts/og.py (cần Pillow + cairosvg; phông ở ../assets/fonts)."""
import io, os
import cairosvg
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, '..', 'assets', 'fonts')
LOGO = os.path.join(ROOT, '..', 'assets', 'brand', 'tck-logo.svg')
F = lambda n, s: ImageFont.truetype(os.path.join(FONTS, n), s)
TXT = {
    'vi': ('Cẩm nang tự dọn máy tính', 'Rác nằm ở đâu, có xoá được không, dọn bằng công cụ có sẵn – và ứng dụng Windows cài sẵn nào nên gỡ.', 'Windows · macOS · Linux  ·  miễn phí, không cần cài'),
    'en': ('Clean your PC yourself', 'Where junk lives, whether it is safe to delete, how to clean it with built-in tools – and which preinstalled Windows apps to remove.', 'Windows · macOS · Linux  ·  free, nothing to install'),
}

def wrap(d, text, font, width):
    lines, cur = [], ''
    for w in text.split():
        t = (cur + ' ' + w).strip()
        if d.textlength(t, font=font) <= width: cur = t
        else: lines.append(cur); cur = w
    return lines + [cur]

for lang, (h, sub, foot) in TXT.items():
    im = Image.new('RGB', (1200, 630), '#0b1220')
    d = ImageDraw.Draw(im)
    for y in range(630):  # nền chuyển màu nhẹ
        d.line([(0, y), (1200, y)], fill=(11 + y // 30, 18 + y // 22, 32 + y // 12))
    logo = Image.open(io.BytesIO(cairosvg.svg2png(url=LOGO, output_width=120, output_height=120))).convert('RGBA')
    im.paste(logo, (80, 70), logo)
    fb = F('ChakraPetch-Bold.ttf', 64)
    d.text((222, 82), 't', font=fb, fill='#FDE047')
    d.text((222 + d.textlength('t', font=fb), 82), 'CleanKit', font=fb, fill='#3d9bff')
    d.text((224, 156), 'tinsoftware', font=F('Exo2-Regular.ttf', 26), fill='#9aa6b8')
    fh = F('ChakraPetch-Bold.ttf', 70)
    y = 250
    for ln in wrap(d, h, fh, 1040):
        d.text((80, y), ln, font=fh, fill='#e6ecf5'); y += 84
    fs = F('Exo2-Regular.ttf', 32)
    y += 6
    for ln in wrap(d, sub, fs, 1040):
        d.text((80, y), ln, font=fs, fill='#c3ccda'); y += 44
    d.rounded_rectangle([80, 540, 80 + d.textlength(foot, font=F('Exo2-Bold.ttf', 26)) + 40, 590], 25, fill='#2563eb')
    d.text((100, 548), foot, font=F('Exo2-Bold.ttf', 26), fill='#ffffff')
    im.save(os.path.join(ROOT, 'public', f'og-{lang}.png'), optimize=True)
    print('og-' + lang + '.png')
