#!/usr/bin/env python3
"""Generate ATTILA / عين الشمس PWA icons: SVG (text, publishable through the
text-only GitHub route) + PNG at every size (real files for CI/Android/iOS,
and base64-embedded into the service worker by tool/publish_web.py).

Design: navy rounded square, orange sun with rays over a tilted solar panel,
ATTILA wordmark. Maskable variant is full-bleed with art in the safe zone.
Run from the project root:  python3 tool/make_icons.py
"""
import math, pathlib
from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
ICONS = ROOT / "web" / "icons"
ICONS.mkdir(parents=True, exist_ok=True)
S = 512  # design canvas


def svg(maskable: bool) -> str:
    scale = 0.78 if maskable else 1.0
    off = (S - S * scale) / 2
    rays = []
    for i in range(12):
        a = math.radians(i * 30)
        x1, y1 = 256 + 102 * math.cos(a), 208 + 102 * math.sin(a)
        x2, y2 = 256 + 132 * math.cos(a), 208 + 132 * math.sin(a)
        rays.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}"/>')
    bg = ('<rect width="512" height="512" fill="url(#bg)"/>' if maskable else
          '<rect width="512" height="512" rx="96" fill="url(#bg)"/>')
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" role="img" aria-label="عين الشمس – ATTILA">
<defs>
<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
<stop offset="0" stop-color="#1E4066"/><stop offset=".55" stop-color="#10243A"/><stop offset="1" stop-color="#0B1A2C"/>
</linearGradient>
<radialGradient id="sun" cx=".5" cy=".42" r=".65">
<stop offset="0" stop-color="#FDE68A"/><stop offset=".55" stop-color="#F59E0B"/><stop offset="1" stop-color="#EA580C"/>
</radialGradient>
<linearGradient id="panel" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#2563EB"/><stop offset="1" stop-color="#1E3A5F"/>
</linearGradient>
</defs>
{bg}
<g transform="translate({off:.1f} {off:.1f}) scale({scale})">
<g stroke="#F59E0B" stroke-width="17" stroke-linecap="round">{''.join(rays)}</g>
<circle cx="256" cy="208" r="80" fill="url(#sun)"/>
<circle cx="256" cy="208" r="80" fill="none" stroke="#FBBF24" stroke-width="5" opacity=".65"/>
<polygon points="118,352 394,352 438,428 74,428" fill="url(#panel)" stroke="#7DD3FC" stroke-width="6" stroke-linejoin="round"/>
<g stroke="#7DD3FC" stroke-width="4" opacity=".75">
<line x1="187" y1="352" x2="165" y2="428"/><line x1="256" y1="352" x2="256" y2="428"/><line x1="325" y1="352" x2="347" y2="428"/>
<line x1="96" y1="390" x2="416" y2="390"/>
</g>
<text x="256" y="482" text-anchor="middle" font-family="Arial, Helvetica, sans-serif" font-size="40" font-weight="700" letter-spacing="14" fill="#FFFFFF">ATTILA</text>
</g>
</svg>
'''


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def draw_png(size: int, maskable: bool) -> Image.Image:
    ss = 4  # supersample
    n = size * ss
    k = n / S
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # background gradient (diagonal)
    top, mid, bot = (30, 64, 102), (16, 36, 58), (11, 26, 44)
    for y in range(n):
        t = y / n
        c = lerp(top, mid, t * 2) if t < .5 else lerp(mid, bot, (t - .5) * 2)
        d.line([(0, y), (n, y)], fill=c + (255,))
    if not maskable:  # rounded corners
        mask = Image.new("L", (n, n), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, n - 1, n - 1], radius=96 * k, fill=255)
        img.putalpha(mask)
        d = ImageDraw.Draw(img)
    scale = 0.78 if maskable else 1.0
    off = (S - S * scale) / 2

    def P(x, y):
        return ((off + x * scale) * k, (off + y * scale) * k)

    def W(v):
        return max(1, round(v * scale * k))

    for i in range(12):
        a = math.radians(i * 30)
        d.line([P(256 + 102 * math.cos(a), 208 + 102 * math.sin(a)),
                P(256 + 132 * math.cos(a), 208 + 132 * math.sin(a))],
               fill=(245, 158, 11, 255), width=W(17))
        for r in (102, 132):  # round caps
            cx, cy = P(256 + r * math.cos(a), 208 + r * math.sin(a))
            rr = W(17) / 2
            d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(245, 158, 11, 255))
    # sun disc with radial-ish gradient rings
    cx, cy = P(256, 208)
    for r in range(80, 0, -2):
        t = r / 80
        c = lerp((253, 230, 138), (234, 88, 12), t ** 1.4)
        rr = r * scale * k
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=c + (255,))
    # solar panel
    pts = [P(118, 352), P(394, 352), P(438, 428), P(74, 428)]
    d.polygon(pts, fill=(30, 64, 110, 255), outline=(125, 211, 252, 255), width=W(6))
    for x1, x2 in [(187, 165), (256, 256), (325, 347)]:
        d.line([P(x1, 352), P(x2, 428)], fill=(125, 211, 252, 200), width=W(4))
    d.line([P(96, 390), P(416, 390)], fill=(125, 211, 252, 200), width=W(4))
    # wordmark
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                                  round(40 * scale * k))
        text = "A T T I L A"
        tw = d.textlength(text, font=font)
        tx, ty = P(256, 482)
        d.text((tx - tw / 2, ty - 40 * scale * k), text, font=font, fill=(255, 255, 255, 255))
    except OSError:
        pass
    return img.resize((size, size), Image.LANCZOS)


def main():
    (ICONS / "icon.svg").write_text(svg(False))
    (ICONS / "icon-maskable.svg").write_text(svg(True))
    for size in (72, 96, 128, 144, 152, 180, 192, 384, 512):
        draw_png(size, False).save(ICONS / f"Icon-{size}.png", optimize=True)
    for size in (192, 512):
        draw_png(size, True).save(ICONS / f"Icon-maskable-{size}.png", optimize=True)
    draw_png(180, False).save(ICONS / "apple-touch-icon.png", optimize=True)
    draw_png(32, False).save(ROOT / "web" / "favicon.png", optimize=True)
    for p in sorted(ICONS.iterdir()):
        print(p.name, p.stat().st_size)


if __name__ == "__main__":
    main()
