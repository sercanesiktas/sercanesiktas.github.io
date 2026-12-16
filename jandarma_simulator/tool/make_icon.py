"""Özgün uygulama ikonu: lacivert zemin, altın kalkan ve yıldız (resmî amblem değil)."""
import math
from PIL import Image, ImageDraw

S, K = 1024, 4  # çıktı boyutu, süper-örnekleme katsayısı
NAVY, GOLD, DARK = (11, 31, 58), (232, 184, 74), (20, 52, 92)


def star(cx, cy, r_out, r_in, pts=5):
    out = []
    for i in range(pts * 2):
        a = -math.pi / 2 + i * math.pi / pts
        r = r_out if i % 2 == 0 else r_in
        out.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return out


def shield(cx, top, w, h):
    l, r = cx - w / 2, cx + w / 2
    pts = [(l, top), (r, top), (r, top + h * 0.55)]
    for t in range(0, 21):  # sağ alt eğri
        x = r - (w / 2) * (t / 20)
        y = top + h * 0.55 + (h * 0.45) * math.sin(t / 20 * math.pi / 2)
        pts.append((x, y))
    for u in range(20, -1, -1):  # sol alt eğri: alt ortadan sol-orta noktaya
        x = l + (w / 2) * (u / 20)
        y = top + h * 0.55 + (h * 0.45) * math.sin(u / 20 * math.pi / 2)
        pts.append((x, y))
    return pts


def draw_mark(size, bg):
    n = size * K
    im = Image.new("RGBA", (n, n), bg)
    d = ImageDraw.Draw(im)
    c = n / 2
    d.polygon(shield(c, n * 0.20, n * 0.50, n * 0.60), fill=GOLD)
    d.polygon(shield(c, n * 0.24, n * 0.42, n * 0.52), fill=DARK)
    d.polygon(star(c, n * 0.46, n * 0.15, n * 0.06), fill=GOLD)
    return im.resize((size, size), Image.LANCZOS)


draw_mark(S, NAVY + (255,)).convert("RGB").save("assets/icon/icon.png")
draw_mark(S, (0, 0, 0, 0)).save("assets/icon/icon_fg.png")
print("ok")
