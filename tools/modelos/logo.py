"""
Compone el logo / icono con los renders 3D (fondo transparente) y el título.
Uso: python3 logo.py <carpeta_renders> <fuente.ttf> <carpeta_salida> "LÍNEA 1" "LÍNEA 2"
"""
import math
import random
import sys
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

SH, FONT, OUT, L1, L2 = sys.argv[1:6]
os.makedirs(OUT, exist_ok=True)
rng = random.Random(4)


def load(n, h):
    im = Image.open(os.path.join(SH, n + ".png")).convert("RGBA")
    im = im.crop(im.split()[-1].getbbox())
    return im.resize((int(im.width * h / im.height), h), Image.LANCZOS)


def outline_sticker(im, px, col=(30, 30, 50, 255)):
    """Contorno grueso alrededor del render (estilo pegatina)."""
    a = im.split()[-1]
    big = Image.new("L", (im.width + px * 2, im.height + px * 2), 0)
    big.paste(a, (px, px))
    big = big.filter(ImageFilter.MaxFilter(px * 2 + 1))
    out = Image.new("RGBA", big.size, col)
    out.putalpha(big)
    out.alpha_composite(im, (px, px))
    return out


def shadow(im, off, blur, alpha=110):
    a = im.split()[-1].point(lambda v: v * alpha // 255)
    s = Image.new("RGBA", (im.width + blur * 4, im.height + blur * 4), (0, 0, 0, 0))
    sh = Image.new("RGBA", im.size, (20, 30, 60, 255))
    sh.putalpha(a)
    s.alpha_composite(sh, (blur * 2, blur * 2))
    return s.filter(ImageFilter.GaussianBlur(blur)), (off[0] - blur * 2, off[1] - blur * 2)


def background(W, H):
    bg = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(bg)
    cx, cy = W * 0.55, H * 0.42
    for y in range(H):
        t = y / H
        r, g, b = int(90 + 80 * t), int(190 + 40 * t), int(255)
        d.line([(0, y), (W, y)], fill=(r, g, b, 255))
    # rayos de sol
    rays = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rays)
    for i in range(18):
        a0 = i / 18 * math.tau
        a1 = a0 + math.tau / 36
        R = W * 1.2
        rd.polygon([(cx, cy), (cx + math.cos(a0) * R, cy + math.sin(a0) * R), (cx + math.cos(a1) * R, cy + math.sin(a1) * R)],
                   fill=(255, 255, 255, 38))
    bg.alpha_composite(rays)
    # nubes de bloques
    for (x, y, s) in ((0.08, 0.30, 1.0), (0.78, 0.16, 0.8), (0.86, 0.52, 0.7), (0.30, 0.08, 0.6)):
        u = int(W * 0.035 * s)
        X, Y = int(W * x), int(H * y)
        for (a, b, w, h) in ((0, 1, 5, 2), (1, 0, 3, 1), (3, 0, 1, 1)):
            d.rectangle([X + a * u, Y + b * u, X + (a + w) * u, Y + (b + h) * u], fill=(255, 255, 255, 235))
            d.rectangle([X + a * u, Y + (b + h) * u - u // 3, X + (a + w) * u, Y + (b + h) * u], fill=(220, 235, 255, 235))
    # suelo de bloques con studs
    gy = int(H * 0.80)
    bw = W // 8
    for i in range(9):
        x0 = i * bw - bw // 3
        top = gy + (i % 2) * int(H * 0.025)
        g = (86, 200, 70) if i % 2 == 0 else (98, 214, 80)
        d.rectangle([x0, top, x0 + bw, top + int(H * 0.05)], fill=g + (255,))
        d.rectangle([x0, top + int(H * 0.05), x0 + bw, H], fill=(150, 98, 60, 255))
        for yy in range(top + int(H * 0.05), H, int(H * 0.035)):
            for xx in range(x0, x0 + bw, int(W * 0.035)):
                if rng.random() < 0.35:
                    d.rectangle([xx, yy, xx + int(W * 0.035), yy + int(H * 0.035)], fill=(130, 84, 50, 255))
        d.rectangle([x0, top, x0 + 3, H], fill=(60, 40, 30, 120))
        for k in range(2):
            sx = x0 + bw * (0.3 + 0.4 * k)
            r = bw * 0.11
            d.ellipse([sx - r, top - r * 0.5, sx + r, top + r * 0.5], fill=(120, 230, 100, 255))
    return bg


def title(text, size, fill_top=(255, 236, 80), fill_bot=(255, 150, 30), stroke=(40, 30, 60), sw=None):
    f = ImageFont.truetype(FONT, size)
    sw = sw or max(6, size // 9)
    l, t, r, b = f.getbbox(text, stroke_width=sw)
    W, H = r - l + sw * 2, b - t + sw * 3
    base = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    # sombra 3D
    for k in range(sw // 2, 0, -1):
        d.text((sw - l, sw - t + k * 2), text, font=f, fill=(30, 20, 50, 255), stroke_width=sw, stroke_fill=(30, 20, 50, 255))
    d.text((sw - l, sw - t), text, font=f, fill=stroke + (255,), stroke_width=sw, stroke_fill=stroke + (255,))
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).text((sw - l, sw - t), text, font=f, fill=255)
    grad = Image.new("RGBA", (W, H))
    gd = ImageDraw.Draw(grad)
    for y in range(H):
        u = min(1, max(0, (y - sw) / max(1, H - sw * 3)))
        c = tuple(int(fill_top[i] + (fill_bot[i] - fill_top[i]) * u) for i in range(3))
        gd.line([(0, y), (W, y)], fill=c + (255,))
    # brillo arriba
    hl = Image.new("L", (W, H), 0)
    ImageDraw.Draw(hl).rectangle([0, 0, W, int(H * 0.42)], fill=70)
    white = Image.new("RGBA", (W, H), (255, 255, 255, 255))
    grad = Image.composite(Image.blend(grad, white, 0.35), grad, hl)
    base.paste(grad, (0, 0), mask)
    return base


def arc(img, p0, p1, h, w, col=(255, 214, 40)):
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(41):
        t = i / 40
        x = p0[0] + (p1[0] - p0[0]) * t
        y = p0[1] + (p1[1] - p0[1]) * t - h * 4 * t * (1 - t)
        pts.append((x, y))
    d.line(pts, fill=(150, 90, 10, 255), width=w + 8, joint="curve")
    d.line(pts, fill=col + (255,), width=w, joint="curve")
    d.line([(x, y - w * 0.25) for x, y in pts], fill=(255, 250, 200, 255), width=max(2, w // 4), joint="curve")


def icon(S=1024):
    img = background(S, S)
    dragon = outline_sticker(load("L_dragon", int(S * 0.62)), 7)
    egg = outline_sticker(load("L_huevo", int(S * 0.34)), 6)
    apple = outline_sticker(load("L_manzana", int(S * 0.15)), 5)
    arc(img, (S * 0.10, S * 0.66), (S * 0.27, S * 0.49), S * 0.10, int(S * 0.018))
    for im, pos in ((egg, (int(S * 0.04), int(S * 0.56))), (dragon, (int(S * 0.36), int(S * 0.30)))):
        sh, sp = shadow(im, (pos[0] + 10, pos[1] + 14), 10)
        img.alpha_composite(sh, (max(0, sp[0]), max(0, sp[1])))
        img.alpha_composite(im, pos)
    img.alpha_composite(apple.rotate(-15, expand=True, resample=Image.BICUBIC), (int(S * 0.20), int(S * 0.40)))
    t1 = title(L1, int(S * 0.15)).rotate(4, expand=True, resample=Image.BICUBIC)
    t2 = title(L2, int(S * 0.19)).rotate(4, expand=True, resample=Image.BICUBIC)
    img.alpha_composite(t1, ((S - t1.width) // 2 - int(S * 0.05), int(S * 0.02)))
    img.alpha_composite(t2, ((S - t2.width) // 2 + int(S * 0.02), int(S * 0.02) + int(t1.height * 0.72)))
    # esquinas redondeadas tipo app
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, S - 1, S - 1], radius=int(S * 0.16), fill=255)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(img, (0, 0), m)
    img.convert("RGB").save(os.path.join(OUT, "icono_1024.png"))
    out.save(os.path.join(OUT, "icono_redondeado_1024.png"))
    img.convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, "icono_512_roblox.png"))


def wordmark():
    W, H = 1900, 1150
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dragon = outline_sticker(load("L_dragon", 560), 8)
    egg = outline_sticker(load("L_huevo", 300), 7)
    apple = outline_sticker(load("L_manzana", 130), 5)
    t1 = title(L1, 210).rotate(3, expand=True, resample=Image.BICUBIC)
    t2 = title(L2, 290).rotate(3, expand=True, resample=Image.BICUBIC)
    img.alpha_composite(dragon, (W - dragon.width - 120, 0))
    arc(img, (260, 560), (900, 300), 160, 22)
    img.alpha_composite(apple.rotate(-15, expand=True, resample=Image.BICUBIC), (840, 230))
    img.alpha_composite(egg, (40, H - egg.height - 40))
    y1 = 430
    img.alpha_composite(t1, (330, y1))
    img.alpha_composite(t2, (250, y1 + int(t1.height * 0.70)))
    img = img.crop(img.split()[-1].getbbox())
    img.save(os.path.join(OUT, "logo_transparente.png"))


icon()
wordmark()
print("ok")
