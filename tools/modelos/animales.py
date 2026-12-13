"""
Animales de Bubble Panic en ESTILO STUD: bloques de plástico con studs (relieve tipo pieza de construcción),
proporciones gruesas y exageradas, colores saturados y CARAS pintadas con actitud (cada animal distinta).

6 FAMILIAS (cada una con piezas de nombre fijo, así una sola animación sirve para toda la familia):
  cuadrupedo : Cuerpo, Cabeza, OrejaI/OrejaD, PataDI/PataDD/PataTI/PataTD, Cola
  ave        : Cuerpo, Cabeza, AlaI/AlaD, PataI/PataD, Cola
  reptil     : Cuerpo, Cuello, Cabeza, PataDI..PataTD (+ "2" = rodilla), Cola1..3, AlaI/AlaD (opcional)
  bipedo     : Cuerpo, Cabeza, BrazoI/BrazoD, PataI/PataD
  pez        : Cuerpo, Cola, AletaI/AletaD, AletaArriba
  flotante   : Cuerpo, Tentaculo1..N

Salida por animal (en <carpeta>/<Nombre>/):
  <Nombre>.glb           una malla por pieza, con su pivote (para importar en Studio)
  <Nombre>_textura.png   textura (una sola por animal)
  <Nombre>_rig.json      familia, pivote/padre de cada pieza, centro y tamaño de su malla,
                         y las cajas (para el respaldo de bloques si aún no hay IDs de malla)

Uso:  python3 animales.py <carpeta_salida> [Nombre ...]
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxlib import Model, shade, hexc  # noqa: E402

PX = 64       # pixeles de textura por stud de tamaño
ESTILO = "studs"  # relieve: "tablas" (rectángulos de tamaños distintos) o "studs"
PITCH = 20    # un stud cada 20 px (~0,31 studs): studs GRANDES, pocos por cara
STUD3D = False  # (prueba descartada) studs como bloquecitos 3D
STUD_ALTO = 0.035
VOXEL = None  # (None = bloques/tablas con textura de studs) o p.ej. 0.1 = el modelo se arma con cubitos de 0,08 studs; cada cubito lleva un stud en la textura

OUT = (28, 22, 34)        # contorno de ojos y bocas
WHITE = (252, 252, 250)
MOUTH = (90, 24, 40)
TONGUE = (255, 110, 130)
TOOTH = (255, 255, 246)


# ===================================================================== dibujo básico
def disc(c, cx, cy, rx, ry, col, solo=None):
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1:
                if solo is None or (0 <= x < c.w and 0 <= y < c.h and c.get(x, y) == solo):
                    c.px(x, y, col)


def line(c, x0, y0, x1, y1, col, t=2):
    n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
    for i in range(n + 1):
        f = i / n
        x, y = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f
        for dy in range(t):
            for dx in range(t):
                c.px(int(x - t / 2 + dx + 0.5), int(y - t / 2 + dy + 0.5), col)


def rect(c, x, y, w, h, col):
    c.rect(int(round(x)), int(round(y)), int(round(w)), int(round(h)), col)


# ===================================================================== OJOS (cada animal elige uno)
def ojo(c, cx, cy, r, tipo, lado, piel):
    """lado = -1 ojo de la izquierda del lienzo, +1 de la derecha. 'adentro' = hacia el centro de la cara."""
    ad = -lado  # dirección hacia el centro
    if tipo == "feliz":  # ^ ^
        pts = [(cx + r * math.cos(a), cy + r * 0.25 - r * 0.85 * math.sin(a)) for a in [i * math.pi / 10 for i in range(11)]]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            line(c, x0, y0, x1, y1, OUT, 3)
        return
    rx, ry = (r * 1.15, r * 0.8) if tipo == "fiero" else (r, r * 1.08)
    disc(c, cx, cy, rx + 2.2, ry + 2.2, OUT)
    disc(c, cx, cy, rx, ry, WHITE)
    pr = {"sorpresa": 0.46, "fiero": 0.5, "loco": 0.55}.get(tipo, 0.66) * r
    pcx = cx + ad * r * (0.22 if tipo in ("fiero", "enojado") else 0.12)
    if tipo == "loco":
        pcx = cx + lado * r * 0.35
    disc(c, pcx, cy + r * 0.08, pr, pr * 1.05, OUT)
    # brillo
    sb = max(2, round(pr * 0.38))
    rect(c, pcx - pr * 0.6, cy + r * 0.08 - pr * 0.6, sb, sb, WHITE)
    if tipo == "dormilon":
        for y in range(int(cy - ry - 2), int(cy + 0.5)):
            for x in range(int(cx - rx - 2), int(cx + rx + 3)):
                if ((x + 0.5 - cx) / (rx + 1.5)) ** 2 + ((y + 0.5 - cy) / (ry + 1.5)) ** 2 <= 1:
                    c.px(x, y, shade(piel, -0.08))
        line(c, cx - rx - 1, cy, cx + rx + 1, cy, OUT, 2)
    if tipo in ("enojado", "fiero"):
        # ceja gruesa: alta afuera, baja adentro (tapa la parte de arriba del ojo)
        line(c, cx - ad * r * 1.35, cy - r * 1.55, cx + ad * r * 1.1, cy - r * 0.55, OUT, 3 if r > 4 else 2)
        for y in range(int(cy - ry - 2), int(cy)):
            for x in range(int(cx - rx - 2), int(cx + rx + 3)):
                # por encima de la ceja: piel
                f = (x - (cx - ad * r * 1.35)) / ((cx + ad * r * 1.1) - (cx - ad * r * 1.35) + 1e-6)
                yb = (cy - r * 1.55) + f * (r * 1.0) - 1.6
                if y < yb and ((x + 0.5 - cx) / (rx + 1.5)) ** 2 + ((y + 0.5 - cy) / (ry + 1.5)) ** 2 <= 1:
                    c.px(x, y, piel)
    if tipo == "pestanas":
        for k in range(3):
            a = math.radians(110 + k * 25) if lado > 0 else math.radians(70 - k * 25)
            line(c, cx + math.cos(a) * (rx + 1), cy - math.sin(a) * (ry + 1), cx + math.cos(a) * (rx + 3.5),
                 cy - math.sin(a) * (ry + 3.5), OUT, 2)


# ===================================================================== BOCAS
def boca(c, cx, cy, w, tipo):
    if tipo == "sonrisa":
        h = max(2, w * 0.35)
        for x in range(int(-w), int(w) + 1):
            y = cy + h * (1 - (x / w) ** 2)
            line(c, cx + x, y, cx + x + 1, y, OUT, 2)
    elif tipo in ("abierta", "dientes_grandes"):
        H = w * (0.8 if tipo == "abierta" else 0.7)
        for x in range(int(-w), int(w) + 1):
            yb = cy + H * math.sqrt(max(0, 1 - (x / w) ** 2))
            for y in range(int(cy), int(yb) + 1):
                c.px(int(cx + x), y, MOUTH)
        disc(c, cx, cy + H * 0.8, w * 0.5, H * 0.35, TONGUE, solo=MOUTH)
        tw = 3 if tipo == "abierta" else 4
        for x in range(int(-w * 0.85), int(w * 0.85) + 1):
            if (x + 100) % (tw + 1) != tw:
                rect(c, cx + x, cy, 1, 2 if tipo == "abierta" else 3, TOOTH)
        for x in range(int(-w) - 1, int(w) + 2):  # contorno de arriba
            c.px(int(cx + x), int(cy) - 1, OUT)
    elif tipo == "dientes":  # dientes de conejo
        line(c, cx - w, cy, cx + w, cy, OUT, 2)
        line(c, cx - w, cy, cx - w - 1, cy - 2, OUT, 2)
        line(c, cx + w, cy, cx + w + 1, cy - 2, OUT, 2)
        tw, th = max(3, round(w * 0.45)), max(5, round(w * 0.75))
        for sx in (-1, 1):
            x0 = cx + (1 if sx > 0 else -tw - 1)
            rect(c, x0 - 1, cy + 1, tw + 2, th + 1, OUT)
            rect(c, x0, cy + 1, tw, th, TOOTH)
    elif tipo == "colmillos":
        line(c, cx - w, cy, cx + w, cy, OUT, 2)
        line(c, cx - w, cy, cx - w - 2, cy - 2, OUT, 2)
        line(c, cx + w, cy, cx + w + 2, cy - 2, OUT, 2)
        for sx in (-1, 1):
            x = cx + sx * w * 0.55
            for k in range(5):
                rect(c, x - (4 - k) / 2, cy + 1 + k, max(1, 4 - k), 1, TOOTH)
    elif tipo == "grito":
        disc(c, cx, cy + w * 0.5, w * 0.55 + 1.2, w * 0.7 + 1.2, OUT)
        disc(c, cx, cy + w * 0.5, w * 0.55, w * 0.7, MOUTH)
        disc(c, cx, cy + w * 0.9, w * 0.4, w * 0.3, TONGUE, solo=MOUTH)
    elif tipo == "mueca":
        line(c, cx - w, cy + 1, cx + w * 0.6, cy - 1, OUT, 2)
        line(c, cx + w * 0.6, cy - 1, cx + w, cy - 3, OUT, 2)
    elif tipo == "lengua":
        boca(c, cx, cy, w, "sonrisa")
        rect(c, cx + w * 0.1, cy + w * 0.3, w * 0.55, w * 0.6, OUT)
        rect(c, cx + w * 0.1 + 1, cy + w * 0.3, w * 0.55 - 2, w * 0.6 - 1, TONGUE)


class Cara:
    """La cara NO se pinta en la textura: se guarda dónde van los ojos y la boca (Decals que el juego cambia
    según la animación). ojos/boca = tipo por defecto (la "personalidad" del animal), ver caras.py.
    El frente de la cabeza va LISO (sin studs)."""
    sin_studs = True

    def __init__(self, ojos="redondo", ojo_y=0.4, sep=0.25, boca=None, boca_y=0.78, boca_w=0.2, fondo=None):
        self.ojos, self.ojo_y, self.sep = ojos, ojo_y, sep
        self.boca, self.boca_y, self.boca_w = boca, boca_y, boca_w
        self.fondo = fondo  # algo que sí va pintado en la textura (ej. antifaz del pingüino)

    def __call__(self, c):
        if self.fondo:
            self.fondo(c)


class Hocico:
    """Hocico: la nariz se pinta en la textura; la boca (si tiene) va como Decal. El frente va liso (sin studs)."""
    sin_studs = True

    def __init__(self, piel, nariz=True, boca=None, boca_y=0.62, boca_w=0.28, fosas="redondas", extra=None):
        self.piel, self.nariz, self.fosas, self.extra = piel, nariz, fosas, extra
        self.boca, self.boca_y, self.boca_w = boca, boca_y, boca_w

    def __call__(self, c):
        if self.nariz:
            oscuro = shade(self.piel, -0.5)
            for sx in (-1, 1):
                if self.fosas == "cerdo":
                    rect(c, c.w / 2 + sx * c.w * 0.17 - c.w * 0.06, c.h * 0.28, c.w * 0.12, c.h * 0.3, oscuro)
                elif self.fosas == "punto":
                    pass
                else:
                    rect(c, c.w / 2 + sx * c.w * 0.2 - max(2, c.w * 0.05), c.h * 0.2, max(4, c.w * 0.1), max(3, c.h * 0.12), oscuro)
        if self.extra:
            self.extra(c)


def pinta_cara(piel, ojos="redondo", ojo_y=0.4, sep=0.25, ojo_r=None, boca_t=None, boca_y=0.78, boca_w=0.2, extra=None):
    return Cara(ojos, ojo_y, sep, boca_t, boca_y, boca_w, extra)


def pinta_hocico(piel, nariz=True, boca_t=None, boca_y=0.62, boca_w=0.28, fosas="redondas", anillo=None):
    return Hocico(piel, nariz, boca_t, boca_y, boca_w, fosas)


# ===================================================================== pinturas de cuerpo (antes de los studs)
def p_manchas(rng, col, n=3, rmin=5, rmax=9):
    def f(c):
        for _ in range(n):
            cx, cy = rng.randrange(c.w), rng.randrange(c.h)
            r = rng.randint(rmin, rmax)
            for y in range(cy - r, cy + r + 1):
                for x in range(cx - r, cx + r + 1):
                    if (x - cx) ** 2 + ((y - cy) * 1.2) ** 2 <= r * r + rng.randint(-3, 3):
                        c.px(x, y, col)
    return f


def p_puntos(col, step=10, r=2):
    def f(c):
        for y in range(step // 2, c.h, step):
            for x in range(step // 2 + (y // step) % 2 * (step // 2), c.w, step):
                rect(c, x - r, y - r, 2 * r, 2 * r, col)
    return f


def p_franjas(cols, horizontal=True, ancho=5):
    def f(c):
        n = c.h if horizontal else c.w
        for i in range(n):
            col = cols[(i // ancho) % len(cols)]
            if horizontal:
                rect(c, 0, i, c.w, 1, col)
            else:
                rect(c, i, 0, 1, c.h, col)
    return f


def p_abajo(col, alto=5):
    """Franja inferior (pezuñas, zapatitos) en caras laterales."""
    def f(c):
        rect(c, 0, c.h - alto, c.w, alto, col)
    return f


def p_solido(col):
    def f(c):
        rect(c, 0, 0, c.w, c.h, col)
    return f


def p_dentro_oreja(col, margen=0.25):
    def f(c):
        m = max(2, int(c.w * margen))
        rect(c, m, int(c.h * 0.15), c.w - 2 * m, c.h - int(c.h * 0.15) - 2, col)
    return f


def lado(sx):
    return "I" if sx < 0 else "D"


# ===================================================================== FAMILIA: CUADRÚPEDO
def cuadrupedo(nombre, seed, *, color, cabeza_color=None, cuerpo=(1.1, 0.9, 1.4), pata_alto=0.5, pata_grueso=0.32,
               pata_color=None, pezuna=None, cabeza=(1.0, 0.9, 0.85), cuello_alto=0.0, hocico=None, hocico_color=None,
               cara=None, cara_hocico=None, orejas="puntiagudas", oreja_color=None, oreja_dentro=None, cola="corta",
               cola_color=None, cuerpo_pint=None, cabeza_pint=None, extras=None, patas_traseras_grandes=False):
    rng = random.Random(seed)
    cabeza_color = cabeza_color or color
    pata_color = pata_color or shade(color, -0.1)
    oreja_color = oreja_color or cabeza_color
    oreja_dentro = oreja_dentro or shade(oreja_color, -0.18)
    cola_color = cola_color or color
    W, H, L = cuerpo
    m = Model(nombre, seed=seed, px=PX, stud_pitch=PITCH, stud_geo=STUD3D, stud_alto=STUD_ALTO, voxel=VOXEL)
    yb = pata_alto + H / 2
    body = m.part("Cuerpo", (0, yb, 0))
    pint = {k: cuerpo_pint for k in ("py", "px", "nx", "pz", "nz")} if cuerpo_pint else {}
    body.box((W, H, L), (0, yb, 0), color, paint=pint)

    hw, hh, hd = cabeza
    zf = -L / 2 + 0.05
    hy = yb + H * 0.3 + cuello_alto + hh * 0.3
    hz = zf - hd * 0.3 - (0.18 if cuello_alto > 0 else 0)
    head = m.part("Cabeza", (0, yb + H * 0.3, zf + 0.1), "Cuerpo")
    if cuello_alto > 0:
        head.box((hw * 0.6, cuello_alto + hh * 0.5, hd * 0.65), (0, yb + H * 0.22 + cuello_alto * 0.5, zf - 0.08), color,
                 rot=("x", -15), paint=pint)
    front = hz - hd / 2
    cp = {k: cabeza_pint for k in ("py", "px", "nx", "pz")} if cabeza_pint else {}
    if hocico:
        sw, sh, sd = hocico
        hc = hocico_color or shade(cabeza_color, 0.15)
        cara_f = cara or Cara("redondo", ojo_y=0.3)
        head.box((hw, hh, hd), (0, hy, hz), cabeza_color, paint=cp, face={"nz": cara_f})
        head.box((sw, sh, sd), (0, hy - hh / 2 + sh / 2 + 0.02, front - sd / 2 + 0.05), hc,
                 face={"nz": cara_hocico or Hocico(hc)}, bevel=0.06)
    else:
        head.box((hw, hh, hd), (0, hy, hz), cabeza_color, paint=cp, face={"nz": cara or Cara("redondo")})

    for sx in (-1, 1):
        nm = "Oreja" + lado(sx)
        if orejas == "largas":
            e = m.part(nm, (sx * hw * 0.25, hy + hh / 2, hz + hd * 0.1), "Cabeza")
            e.box((0.26, 0.95, 0.16), (sx * hw * 0.27, hy + hh / 2 + 0.46, hz + hd * 0.1), oreja_color, rot=("z", -sx * 8),
                  face={"nz": p_dentro_oreja(oreja_dentro)}, bevel=0.06)
        elif orejas == "caidas":
            e = m.part(nm, (sx * hw / 2, hy + hh * 0.35, hz), "Cabeza")
            e.box((0.14, 0.44, 0.34), (sx * (hw / 2 + 0.08), hy + hh * 0.2, hz), oreja_color, rot=("z", sx * 30), bevel=0.05)
        elif orejas == "laterales":
            e = m.part(nm, (sx * hw / 2, hy + hh * 0.25, hz + 0.05), "Cabeza")
            e.box((0.42, 0.16, 0.26), (sx * (hw / 2 + 0.19), hy + hh * 0.25, hz + 0.05), oreja_color, rot=("z", -sx * 14),
                  face={"nz": p_dentro_oreja(oreja_dentro, 0.2)}, bevel=0.05)
        elif orejas == "redondas":
            e = m.part(nm, (sx * hw * 0.32, hy + hh / 2, hz + 0.05), "Cabeza")
            e.box((0.3, 0.28, 0.14), (sx * hw * 0.34, hy + hh / 2 + 0.12, hz + 0.05), oreja_color,
                  face={"nz": p_dentro_oreja(oreja_dentro, 0.3)}, bevel=0.05)
        else:  # puntiagudas
            e = m.part(nm, (sx * hw * 0.3, hy + hh / 2, hz + 0.05), "Cabeza")
            e.box((0.26, 0.34, 0.14), (sx * hw * 0.32, hy + hh / 2 + 0.15, hz + 0.05), oreja_color, rot=("z", -sx * 12),
                  face={"nz": p_dentro_oreja(oreja_dentro, 0.3)}, bevel=0.05)
            e.box((0.14, 0.16, 0.1), (sx * hw * 0.36, hy + hh / 2 + 0.37, hz + 0.05), oreja_color, rot=("z", -sx * 12),
                  bevel=0.03)

    for nm, sx, sz in (("PataDI", -1, -1), ("PataDD", 1, -1), ("PataTI", -1, 1), ("PataTD", 1, 1)):
        g = pata_grueso * (1.3 if (patas_traseras_grandes and sz > 0) else 1)
        x = sx * (W / 2 - g / 2 - 0.03)
        z = sz * (L / 2 - g / 2 - 0.06)
        p = m.part(nm, (x, pata_alto + 0.05, z), "Cuerpo")
        paint = {k: p_abajo(pezuna, 6) for k in ("px", "nx", "pz", "nz")} if pezuna else {}
        if pezuna:
            paint["ny"] = p_solido(pezuna)
        p.box((g, pata_alto + 0.14, g + 0.04), (x, (pata_alto + 0.14) / 2, z), pata_color, paint=paint, bevel=0.05)

    zb = L / 2
    t = m.part("Cola", (0, yb + H * 0.2, zb - 0.05), "Cuerpo")
    if cola == "pompon":
        t.box((0.4, 0.38, 0.3), (0, yb + H * 0.2, zb + 0.12), cola_color, bevel=0.12)
    elif cola == "rizada":
        t.box((0.12, 0.12, 0.22), (0, yb + H * 0.22, zb + 0.08), cola_color, bevel=0.03, studs=False)
        t.box((0.12, 0.22, 0.12), (0, yb + H * 0.22 + 0.12, zb + 0.2), cola_color, rot=("x", 30), bevel=0.03, studs=False)
        t.box((0.12, 0.12, 0.14), (0, yb + H * 0.22 + 0.24, zb + 0.12), cola_color, bevel=0.03, studs=False)
    elif cola == "borla":
        t.box((0.1, 0.6, 0.1), (0, yb + H * 0.2 - 0.25, zb + 0.08), cola_color, rot=("x", 15), bevel=0.02, studs=False)
        t.box((0.2, 0.24, 0.2), (0, yb + H * 0.2 - 0.58, zb + 0.16), shade(cola_color, -0.55), bevel=0.05)
    elif cola == "larga":
        t.box((0.32, 0.95, 0.3), (0, yb + H * 0.1 - 0.24, zb + 0.26), cola_color, rot=("x", 28), bevel=0.07,
              paint={"*": cuerpo_pint} if cuerpo_pint else None)
    else:  # corta
        t.box((0.22, 0.22, 0.32), (0, yb + H * 0.25, zb + 0.1), cola_color, rot=("x", -30), bevel=0.05)

    if extras:
        extras(dict(m=m, body=body, head=head, rng=rng, W=W, H=H, L=L, yb=yb, hy=hy, hz=hz, hw=hw, hh=hh, hd=hd,
                    front=front, pata_alto=pata_alto, zf=zf))
    return m


# ===================================================================== FAMILIA: AVE
def ave(nombre, seed, *, color, cuerpo=(0.95, 0.85, 1.0), cabeza=(0.9, 0.82, 0.8), cuello=0.0, pico_color=hexc("ff8a1f"),
        pico="corto", pico_abierto=False, pata_color=hexc("ff8a1f"), pata_alto=0.34, ala_color=None, cola_color=None,
        copete=None, panza=None, cara=None, extras=None):
    ala_color = ala_color or shade(color, -0.1)
    cola_color = cola_color or shade(color, -0.06)
    W, H, L = cuerpo
    m = Model(nombre, seed=seed, px=PX, stud_pitch=PITCH, stud_geo=STUD3D, stud_alto=STUD_ALTO, voxel=VOXEL)
    yb = pata_alto + H / 2
    body = m.part("Cuerpo", (0, yb, 0))
    body.box((W, H, L), (0, yb, 0.02), color)
    if panza:
        body.box((W * 0.72, H * 0.72, 0.12), (0, yb - 0.04, -L / 2 + 0.03), panza, bevel=0.05)

    hw, hh, hd = cabeza
    hy = yb + H / 2 + hh * 0.36 + cuello
    hz = -L * 0.18
    head = m.part("Cabeza", (0, yb + H * 0.35, hz), "Cuerpo")
    if cuello > 0:
        head.box((hw * 0.55, cuello + 0.24, hd * 0.55), (0, yb + H / 2 + cuello / 2 - 0.05, hz + 0.05), color, bevel=0.06)
    front = hz - hd / 2
    head.box((hw, hh, hd), (0, hy, hz), color, face={"nz": cara or Cara("redondo", ojo_y=0.36, sep=0.24)})
    by = hy - hh * 0.2
    if pico == "pato":
        head.box((0.6, 0.13, 0.36), (0, by + 0.04, front - 0.14), pico_color, bevel=0.05,
                 face={"py": lambda c: [disc(c, c.w / 2 + s * c.w * 0.15, c.h * 0.7, 1.5, 1.5, shade(pico_color, -0.4))
                                        for s in (-1, 1)]})
        head.box((0.54, 0.1, 0.3), (0, by - (0.14 if pico_abierto else 0.08), front - 0.12), shade(pico_color, -0.15),
                 rot=("x", -14 if pico_abierto else 0), bevel=0.04)
    else:
        head.box((0.3, 0.16, 0.24), (0, by + 0.04, front - 0.1), pico_color, bevel=0.05)
        head.box((0.26, 0.11, 0.18), (0, by - (0.13 if pico_abierto else 0.07), front - 0.08), shade(pico_color, -0.15),
                 rot=("x", -18 if pico_abierto else 0), bevel=0.04)
    if pico_abierto:
        head.box((0.24 if pico != "pato" else 0.46, 0.08, 0.06), (0, by - 0.05, front - 0.02), MOUTH, bevel=0, studs=False,
                 light=False, noise=0)
    if copete:
        for (dx, h, a) in ((-0.11, 0.26, 22), (0.0, 0.34, 0), (0.11, 0.24, -22)):
            head.box((0.1, h, 0.14), (dx, hy + hh / 2 + h / 2 - 0.03, hz - 0.05), copete, rot=("z", a), bevel=0.03, studs=False)

    for sx in (-1, 1):
        a = m.part("Ala" + lado(sx), (sx * W / 2, yb + H * 0.25, 0), "Cuerpo")
        a.box((0.16, H * 0.66, L * 0.66), (sx * (W / 2 + 0.06), yb, 0.06), ala_color, rot=("z", sx * 8), bevel=0.06)
        p = m.part("Pata" + lado(sx), (sx * W * 0.22, pata_alto + 0.04, 0.05), "Cuerpo")
        p.box((0.11, pata_alto, 0.11), (sx * W * 0.22, pata_alto / 2 + 0.04, 0.05), pata_color, bevel=0.02, studs=False)
        p.box((0.3, 0.08, 0.34), (sx * W * 0.22, 0.04, -0.03), pata_color, bevel=0.03, studs=False)
    t = m.part("Cola", (0, yb + H * 0.1, L / 2), "Cuerpo")
    t.box((W * 0.5, 0.18, 0.36), (0, yb + H * 0.25, L / 2 + 0.12), cola_color, rot=("x", -30), bevel=0.05)
    if extras:
        extras(dict(m=m, body=body, head=head, W=W, H=H, L=L, yb=yb, hy=hy, hz=hz, hw=hw, hh=hh, front=front))
    return m


# ===================================================================== FAMILIA: REPTIL (base: el rig del Dragoncito del piloto)
def reptil(nombre, seed, *, color, panza=hexc("ffd84a"), cuernos=hexc("fff0d0"), puas=hexc("ff9a1f"), alas=None,
           cara=None, cara_hocico=None):
    GREEN = color
    DARK = shade(GREEN, -0.3)
    LIGHT = shade(GREEN, 0.18)
    m = Model(nombre, seed=seed, px=PX, stud_pitch=PITCH, stud_geo=STUD3D, stud_alto=STUD_ALTO, voxel=VOXEL)
    body = m.part("Cuerpo", (0, 1.0, 0))
    body.box((1.1, 0.95, 1.5), (0, 1.05, 0.05), GREEN)
    body.box((0.84, 0.7, 0.22), (0, 0.98, -0.76), panza, paint={"*": p_franjas([panza, shade(panza, -0.12)], True, 6)},
             bevel=0.05, studs=False)
    for i, z in enumerate((-0.35, 0.05, 0.45)):
        s = 0.3 - i * 0.03
        body.box((0.14, s, s), (0, 1.55, z), puas, rot=("x", 45), bevel=0.03, studs=False)

    neck = m.part("Cuello", (0, 1.3, -0.55), "Cuerpo")
    neck.box((0.64, 0.66, 0.58), (0, 1.52, -0.82), GREEN, rot=("x", -18))

    head = m.part("Cabeza", (0, 1.78, -0.95), "Cuello")
    head.box((1.08, 0.9, 0.92), (0, 2.12, -1.1), GREEN,
             face={"nz": cara or Cara("fiero", ojo_y=0.27, sep=0.25)})
    head.box((0.82, 0.46, 0.6), (0, 1.88, -1.78), LIGHT,
             face={"nz": cara_hocico or Hocico(LIGHT, True, "colmillos", 0.55, 0.36)}, bevel=0.07)
    for sx in (-1, 1):
        if cuernos:
            head.box((0.18, 0.4, 0.18), (sx * 0.32, 2.66, -0.92), cuernos, rot=("x", 28), bevel=0.04, studs=False)
            head.box((0.12, 0.24, 0.12), (sx * 0.32, 2.9, -0.78), shade(cuernos, -0.1), rot=("x", 40), bevel=0.03, studs=False)
        head.box((0.1, 0.3, 0.34), (sx * 0.56, 2.32, -0.95), puas, rot=("z", -sx * 25), bevel=0.03, studs=False)

    for nm, sx, z, thick in (("PataDI", -1, -0.42, 0.34), ("PataDD", 1, -0.42, 0.34), ("PataTI", -1, 0.5, 0.4),
                             ("PataTD", 1, 0.5, 0.4)):
        up = m.part(nm, (sx * 0.42, 0.92, z), "Cuerpo")
        up.box((thick, 0.5, thick + 0.08), (sx * 0.44, 0.72, z), GREEN)
        low = m.part(nm + "2", (sx * 0.44, 0.5, z), nm)
        low.box((thick - 0.06, 0.42, thick - 0.04), (sx * 0.44, 0.3, z + 0.02), shade(GREEN, -0.1))
        low.box((thick + 0.04, 0.14, thick + 0.18), (sx * 0.44, 0.07, z - 0.06), DARK,
                face={"nz": lambda c: [rect(c, x, c.h - 4, 2, 4, cuernos or WHITE) for x in range(1, c.w - 1, 4)]}, bevel=0.03)

    t1 = m.part("Cola1", (0, 1.05, 0.72), "Cuerpo")
    t1.box((0.56, 0.5, 0.66), (0, 1.06, 0.98), GREEN, rot=("x", 10))
    t2 = m.part("Cola2", (0, 0.98, 1.27), "Cola1")
    t2.box((0.4, 0.38, 0.6), (0, 1.06, 1.53), shade(GREEN, -0.04), rot=("x", 16))
    t3 = m.part("Cola3", (0, 0.95, 1.8), "Cola2")
    t3.box((0.28, 0.28, 0.52), (0, 1.17, 2.02), shade(GREEN, -0.08), rot=("x", 24))
    t3.box((0.12, 0.42, 0.42), (0, 1.34, 2.36), puas, rot=("x", 45), bevel=0.04, studs=False)

    if alas:
        for nm, sx in (("AlaI", -1), ("AlaD", 1)):
            w = m.part(nm, (sx * 0.5, 1.45, -0.2), "Cuerpo")
            w.box((1.0, 0.16, 0.16), (sx * 0.9, 1.78, -0.2), GREEN, rot=("z", sx * 32), bevel=0.04, studs=False)
            w.box((0.16, 0.16, 0.74), (sx * 1.3, 2.03, 0.07), GREEN, rot=("x", -15), bevel=0.04, studs=False)
            w.box((0.95, 0.08, 0.66), (sx * 0.9, 1.68, 0.18), alas, rot=("z", sx * 32), bevel=0.02,
                  paint={"py": p_franjas([alas, shade(alas, -0.2)], False, 8), "ny": p_franjas([alas, shade(alas, -0.2)], False, 8)})
            w.box((0.64, 0.08, 0.44), (sx * 1.05, 1.78, 0.64), shade(alas, 0.12), rot=("z", sx * 32), bevel=0.02)
    return m


# ===================================================================== FAMILIA: BÍPEDO
def bipedo(nombre, seed, *, color, panza=WHITE, cuerpo=(1.0, 1.15, 0.85), cabeza=(0.95, 0.85, 0.85), pico_color=hexc("ffa51f"),
           pata_color=hexc("ffa51f"), brazo_color=None, cara=None, extras=None):
    brazo_color = brazo_color or shade(color, -0.05)
    W, H, L = cuerpo
    m = Model(nombre, seed=seed, px=PX, stud_pitch=PITCH, stud_geo=STUD3D, stud_alto=STUD_ALTO, voxel=VOXEL)
    pata_alto = 0.24
    yb = pata_alto + H / 2
    body = m.part("Cuerpo", (0, yb, 0))
    body.box((W, H, L), (0, yb, 0), color)
    body.box((W * 0.72, H * 0.8, 0.12), (0, yb - 0.05, -L / 2 + 0.03), panza, bevel=0.06)
    hw, hh, hd = cabeza
    hy = yb + H / 2 + hh / 2 - 0.06
    head = m.part("Cabeza", (0, yb + H / 2 - 0.06, 0), "Cuerpo")

    antifaz = lambda c: disc(c, c.w / 2, c.h * 0.55, c.w * 0.4, c.h * 0.42, panza)  # noqa: E731
    head.box((hw, hh, hd), (0, hy, 0), color, paint={"nz": antifaz}, face={"nz": cara or Cara("curioso", ojo_y=0.42, sep=0.22)})
    front = -hd / 2
    head.box((0.3, 0.16, 0.26), (0, hy - hh * 0.18, front - 0.1), pico_color, bevel=0.05)
    for sx in (-1, 1):
        b = m.part("Brazo" + lado(sx), (sx * W / 2, yb + H * 0.3, 0), "Cuerpo")
        b.box((0.16, H * 0.72, 0.42), (sx * (W / 2 + 0.07), yb - 0.02, 0.02), brazo_color, rot=("z", sx * 10), bevel=0.05)
        p = m.part("Pata" + lado(sx), (sx * W * 0.24, pata_alto + 0.05, 0), "Cuerpo")
        p.box((0.32, pata_alto + 0.06, 0.48), (sx * W * 0.24, (pata_alto + 0.06) / 2, -0.07), pata_color, bevel=0.05)
    if extras:
        extras(dict(m=m, body=body, head=head))
    return m


# ===================================================================== FAMILIA: PEZ
def pez(nombre, seed, *, color, aleta_color=None, cuerpo=(1.05, 1.0, 1.1), puas=None, panza=None, altura=1.3, cara=None):
    aleta_color = aleta_color or shade(color, -0.15)
    W, H, L = cuerpo
    m = Model(nombre, seed=seed, px=PX, stud_pitch=PITCH, stud_geo=STUD3D, stud_alto=STUD_ALTO, voxel=VOXEL)
    yb = altura
    body = m.part("Cuerpo", (0, yb, 0))
    body.box((W, H, L), (0, yb, 0), color, bevel=0.2,
             face={"nz": cara or Cara("grande", ojo_y=0.36, sep=0.24, boca="grito", boca_y=0.66, boca_w=0.14)})
    if panza:
        body.box((W * 0.8, 0.12, L * 0.7), (0, yb - H / 2 + 0.02, 0), panza, bevel=0.05)
    if puas:
        for (y, x) in ((1, 0), (-1, 0), (0, 1), (0, -1), (0.7, 0.7), (-0.7, 0.7), (0.7, -0.7), (-0.7, -0.7)):
            for z in (-0.25, 0.22):
                body.box((0.12, 0.3, 0.12), (x * (W / 2 + 0.04), yb + y * (H / 2 + 0.04), z), puas,
                         rot=("z", -math.degrees(math.atan2(x, y))), bevel=0.03, studs=False)
    t = m.part("Cola", (0, yb, L / 2), "Cuerpo")
    t.box((0.12, 0.7, 0.46), (0, yb, L / 2 + 0.22), aleta_color, bevel=0.03)
    for sx in (-1, 1):
        a = m.part("Aleta" + lado(sx), (sx * W / 2, yb - 0.05, 0), "Cuerpo")
        a.box((0.36, 0.08, 0.3), (sx * (W / 2 + 0.16), yb - 0.08, 0.04), aleta_color, rot=("z", -sx * 20), bevel=0.02, studs=False)
    top = m.part("AletaArriba", (0, yb + H / 2, 0), "Cuerpo")
    top.box((0.08, 0.3, 0.46), (0, yb + H / 2 + 0.12, 0.08), aleta_color, bevel=0.02, studs=False)
    return m


# ===================================================================== FAMILIA: FLOTANTE
def flotante(nombre, seed, *, color, tentaculos=6, cuerpo=(1.2, 0.85, 1.2), altura=1.9, cara=None):
    W, H, L = cuerpo
    m = Model(nombre, seed=seed, px=PX, stud_pitch=PITCH, stud_geo=STUD3D, stud_alto=STUD_ALTO, voxel=VOXEL)
    yb = altura
    body = m.part("Cuerpo", (0, yb, 0))
    body.box((W, H, L), (0, yb, 0), color, bevel=0.22,
             face={"nz": cara or Cara("brillante", ojo_y=0.42, sep=0.22, boca="abierta", boca_y=0.7, boca_w=0.16)})
    body.box((W * 1.14, 0.16, L * 1.14), (0, yb - H / 2 + 0.06, 0), shade(color, -0.15), bevel=0.05)
    for i in range(tentaculos):
        a = i / tentaculos * math.tau
        x, z = math.sin(a) * W * 0.32, math.cos(a) * L * 0.32
        t = m.part("Tentaculo%d" % (i + 1), (x, yb - H / 2, z), "Cuerpo")
        for k in range(3):
            t.box((0.14, 0.28, 0.14), (x, yb - H / 2 - 0.14 - k * 0.28, z), shade(color, 0.08 * k), bevel=0.03, studs=False)
    return m


# ===================================================================== LOS ANIMALES (cada uno con su cara)
def Pollito():
    c = hexc("ffd21a")
    return "ave", ave("Pollito", 21, color=c, cuerpo=(0.9, 0.82, 0.92), cabeza=(0.92, 0.86, 0.82), pico_abierto=True,
                      copete=hexc("ff8a1f"), ala_color=hexc("ffb80f"),
                      cara=Cara("grande", ojo_y=0.36, sep=0.25))


def Patito():
    c = WHITE
    return "ave", ave("Patito", 22, color=c, cuerpo=(0.95, 0.8, 1.15), cabeza=(0.82, 0.78, 0.8), cuello=0.14,
                      pico="pato", pico_color=hexc("ff8a1f"), ala_color=hexc("d9e2ee"), cola_color=hexc("d9e2ee"),
                      cara=Cara("sospecha", ojo_y=0.38, sep=0.25))


def Conejito():
    c = hexc("f4f0ec")
    hc = WHITE
    return "cuadrupedo", cuadrupedo(
        "Conejito", 31, color=c, cuerpo=(0.92, 0.82, 1.05), pata_alto=0.28, pata_grueso=0.3, cabeza=(0.98, 0.86, 0.82),
        orejas="largas", oreja_dentro=hexc("ff9fbd"), cola="pompon", cola_color=WHITE, patas_traseras_grandes=True,
        hocico=(0.48, 0.3, 0.16), hocico_color=hc,
        cara=Cara("dormilon", ojo_y=0.34, sep=0.25),
        cara_hocico=Hocico(hc, False, "dientes", 0.42, 0.3, extra=lambda cv: rect(cv, cv.w / 2 - 6, 1, 12, 8, hexc("ff7fa6"))))


def Cerdito():
    pink = hexc("ff8fb4")
    snout = hexc("ff6f9f")
    return "cuadrupedo", cuadrupedo(
        "Cerdito", 41, color=pink, cuerpo=(1.15, 0.95, 1.3), pata_alto=0.34, pata_grueso=0.34, pezuna=hexc("c7476f"),
        cabeza=(1.1, 0.98, 0.9), hocico=(0.6, 0.42, 0.2), hocico_color=snout,
        cara=Cara("puntos", ojo_y=0.3, sep=0.22),
        cara_hocico=pinta_hocico(snout, True, None, fosas="cerdo"),
        orejas="caidas", oreja_color=hexc("ff79a6"), cola="rizada",
        extras=lambda k: k["head"].box((0.4, 0.06, 0.05), (0, k["hy"] - k["hh"] / 2 + 0.06, k["front"] - 0.02), OUT,
                                       bevel=0, studs=False, light=False, noise=0))


def Ovejita():
    face = hexc("3d3238")
    wool = hexc("fbf7ee")

    def extra(k):
        top = k["yb"] + k["H"] / 2
        for (x, y, z, s) in ((-0.3, 0.06, -0.4, 0.54), (0.3, 0.08, -0.32, 0.54), (0, 0.13, 0.05, 0.62), (-0.32, 0.06, 0.44, 0.54),
                             (0.32, 0.08, 0.42, 0.54), (0, 0.04, 0.7, 0.48)):
            k["body"].box((s, s * 0.6, s), (x, top + y - 0.1, z), shade(wool, -0.02), bevel=0.14)
        for sx in (-1, 1):
            for z in (-0.32, 0.32):
                k["body"].box((0.22, 0.56, 0.54), (sx * (k["W"] / 2 + 0.05), k["yb"] + 0.05, z), wool, bevel=0.1)
        k["head"].box((0.62, 0.28, 0.5), (0, k["hy"] + k["hh"] / 2 + 0.07, k["hz"] + 0.05), wool, bevel=0.1)
    return "cuadrupedo", cuadrupedo(
        "Ovejita", 51, color=wool, cuerpo=(1.2, 0.95, 1.4), pata_alto=0.42, pata_grueso=0.24, pata_color=face,
        cabeza=(0.78, 0.76, 0.72), cabeza_color=face, orejas="laterales", oreja_color=face, oreja_dentro=hexc("ff8fae"),
        cola="pompon", cola_color=wool,
        cara=Cara("lado", ojo_y=0.42, sep=0.24, boca="plana", boca_y=0.8, boca_w=0.14),
        extras=extra)


def Vaquita():
    rng = random.Random(61)
    black = hexc("26232b")
    snout = hexc("ffa3b8")

    def extra(k):
        for sx in (-1, 1):
            k["head"].box((0.12, 0.24, 0.12), (sx * 0.34, k["hy"] + k["hh"] / 2 + 0.1, k["hz"] + 0.1), hexc("fff0d0"),
                          rot=("z", -sx * 22), bevel=0.03, studs=False)
        # campana
        k["body"].box((0.24, 0.26, 0.16), (0, k["yb"] - 0.16, -k["L"] / 2 - 0.09), hexc("ffc61a"), bevel=0.06, studs=False)
        # aro en la nariz
        k["head"].box((0.16, 0.12, 0.05), (0, k["hy"] - k["hh"] / 2 + 0.08, k["front"] - 0.27), hexc("ffd84a"), bevel=0.02,
                      studs=False)
    return "cuadrupedo", cuadrupedo(
        "Vaquita", 61, color=WHITE, cuerpo=(1.25, 1.0, 1.5), pata_alto=0.46, pata_grueso=0.32, pezuna=black,
        cabeza=(1.0, 0.9, 0.86), hocico=(0.74, 0.38, 0.22), hocico_color=snout,
        cara=Cara("cuadrado", ojo_y=0.3, sep=0.2), cara_hocico=Hocico(snout, True, None, fosas="cerdo"),
        orejas="laterales", oreja_color=WHITE, oreja_dentro=hexc("ffa3b8"), cola="borla", cola_color=WHITE,
        cuerpo_pint=p_manchas(rng, black, 2, 6, 11), cabeza_pint=p_manchas(rng, black, 1, 5, 8), extras=extra)


def Erizo():
    rng = random.Random(71)
    spike = hexc("6b4426")
    face = hexc("f0cf9a")

    def extra(k):
        for i in range(5):
            for j in range(4):
                x = (j - 1.5) * 0.25
                z = -0.36 + i * 0.19
                y = k["yb"] + k["H"] / 2 - 0.02 - abs(x) * 0.25
                k["body"].box((0.13, 0.38, 0.13), (x, y, z), shade(spike, rng.uniform(-0.15, 0.05)), rot=("x", 40), bevel=0.03,
                              studs=False)
    return "cuadrupedo", cuadrupedo(
        "Erizo", 71, color=hexc("8a5a36"), cuerpo=(0.95, 0.62, 1.05), pata_alto=0.18, pata_grueso=0.24, pata_color=face,
        cabeza=(0.8, 0.66, 0.62), cabeza_color=face, hocico=(0.3, 0.24, 0.24), hocico_color=face,
        cara=Cara("enojado", ojo_y=0.4, sep=0.25),
        cara_hocico=Hocico(face, False, "mueca", 0.6, 0.45, extra=lambda c: rect(c, c.w / 2 - 6, 0, 12, 8, OUT)),
        orejas="redondas", oreja_color=face, cola="corta", extras=extra)


def Ciervo():
    antler = hexc("f0d9a8")
    c = hexc("c47a3c")
    snout = hexc("f5e3c8")

    def extra(k):
        for sx in (-1, 1):
            x = sx * 0.24
            y = k["hy"] + k["hh"] / 2
            k["head"].box((0.1, 0.5, 0.1), (x, y + 0.23, k["hz"] + 0.08), antler, rot=("z", -sx * 15), bevel=0.02, studs=False)
            k["head"].box((0.1, 0.32, 0.1), (x + sx * 0.2, y + 0.42, k["hz"] + 0.08), antler, rot=("z", -sx * 55), bevel=0.02, studs=False)
            k["head"].box((0.1, 0.26, 0.1), (x + sx * 0.03, y + 0.6, k["hz"] - 0.02), antler, rot=("x", 25), bevel=0.02, studs=False)
    return "cuadrupedo", cuadrupedo(
        "Ciervo", 81, color=c, cuerpo=(1.0, 0.88, 1.55), pata_alto=0.8, pata_grueso=0.24, pezuna=hexc("3e2a1e"),
        cabeza=(0.78, 0.74, 0.8), cuello_alto=0.44, hocico=(0.46, 0.32, 0.24), hocico_color=snout,
        cara=Cara("pestanas", ojo_y=0.36, sep=0.25),
        cara_hocico=pinta_hocico(snout, True, "sonrisa", 0.65, 0.18),
        orejas="laterales", oreja_color=c, cola="corta", cola_color=hexc("fff4e0"),
        cuerpo_pint=p_puntos(hexc("fff1d8"), 12, 2), extras=extra)


def CaballoBrillo():
    c = hexc("b98cff")
    snout = hexc("e6d6ff")
    mane = [hexc("ff4fb0"), hexc("ffd21a"), hexc("3fd4ff"), hexc("7cff6f"), hexc("ff4fb0")]

    def extra(k):
        y0, z0 = k["hy"] + k["hh"] * 0.5, k["hz"] + k["hd"] * 0.45
        y1, z1 = k["yb"] + k["H"] * 0.5 + 0.08, -k["L"] / 2 + 0.32
        for i, col in enumerate(mane):
            f = i / (len(mane) - 1)
            k["head"].box((0.24, 0.34, 0.3), (0, y0 + (y1 - y0) * f, z0 + (z1 - z0) * f + 0.1), col, rot=("x", -35), bevel=0.05)
        for i, col in enumerate(mane[:3]):
            k["head"].box((0.24, 0.1, 0.16), ((i - 1) * 0.14, k["hy"] + k["hh"] / 2 + 0.03, k["front"] + 0.14), col,
                          rot=("x", 20), bevel=0.02, studs=False)
    return "cuadrupedo", cuadrupedo(
        "CaballoBrillo", 91, color=c, cuerpo=(1.05, 0.98, 1.7), pata_alto=0.86, pata_grueso=0.28, pezuna=hexc("ffd21a"),
        cabeza=(0.74, 0.76, 0.96), cuello_alto=0.52, hocico=(0.6, 0.42, 0.3), hocico_color=snout,
        cara=Cara("loco", ojo_y=0.34, sep=0.25),
        cara_hocico=Hocico(snout, True, "sonrisa_grande", 0.5, 0.36),
        orejas="puntiagudas", oreja_color=c, oreja_dentro=hexc("ff9fe0"), cola="larga", cola_color=mane[0],
        cuerpo_pint=p_puntos(hexc("d8c2ff"), 12, 2), extras=extra)


def Dragoncito():
    return "reptil", reptil("Dragoncito", 7, color=hexc("2fc24a"), alas=hexc("8af0a0"))


# --- muestras de las otras familias (se usarán en zonas futuras)
def Pinguino():
    return "bipedo", bipedo("Pinguino", 101, color=hexc("24324f"), panza=WHITE)


def PezGlobo():
    return "pez", pez("PezGlobo", 111, color=hexc("ffc21a"), aleta_color=hexc("ff7a1f"), puas=hexc("e85a1f"),
                      panza=hexc("fff0c8"))


def Medusa():
    return "flotante", flotante("Medusa", 121, color=hexc("ff6fd0"), tentaculos=6)


TODOS = [Pollito, Conejito, Patito, Cerdito, Ovejita, Vaquita, Erizo, Ciervo, CaballoBrillo, Dragoncito,
         Pinguino, PezGlobo, Medusa]


# ===================================================================== exportar
# Expresiones: qué ojos/boca hacen falta además de los de cada animal (ver caras.EXPRESIONES).
OJOS_EXTRA = ["decidido", "susto", "feliz", "cerrado", "estrellas"]
BOCAS_EXTRA = ["abierta", "grito", "mastica", "plana", "dormido", "sonrisa"]


def frente_vox(b):
    """z de la cara de adelante de una caja ya hecha cubitos (rejilla de VOXEL)."""
    if not VOXEL:
        return float(b.center[2] - b.size[2] / 2)
    z = float(b.center[2] - max(b.size[2] / 2, VOXEL * 0.5))
    return math.ceil(z / VOXEL - 0.5) * VOXEL


GROSOR_CARA = 0.015  # ojos y boca: casi pegados a la cara (no sobresalen)


def poner_cubos(m, nombre, padre, pivot, grid, ancho, centro, frente, capas):
    """Agrega una pieza hecha de cubitos a partir de una rejilla de colores (ojos o boca)."""
    W, H = len(grid[0]), len(grid)
    lado = ancho / W
    vacio = lambda x, y: not (0 <= x < W and 0 <= y < H) or grid[y][x][3] == 0
    cub = {}
    for y in range(H):
        for x in range(W):
            if vacio(x, y):
                continue
            col = tuple(grid[y][x][:3])
            cub[(x, y, 0)] = col
            if VOXEL and capas(grid, x, y, vacio):
                cub[(x, y, 1)] = col
    if not cub:
        return None
    # ejes: columnas hacia -X (la derecha de quien mira de frente), filas hacia abajo, capas hacia el frente (-Z)
    origen = (centro[0] + ancho / 2, centro[1] + H * lado / 2, frente)
    p = m.part(nombre, pivot, padre)
    if VOXEL:
        p.cubos = (lado, cub, origen, ((-1, 0, 0), (0, -1, 0), (0, 0, -1)))
        return p
    # modo bloques: juntar cuadraditos seguidos del mismo color (por fila y capa) en un solo bloque liso
    for k in (0, 1):
        for y in range(H):
            x = 0
            while x < W:
                col = cub.get((x, y, k))
                if col is None:
                    x += 1
                    continue
                x1 = x
                while cub.get((x1 + 1, y, k)) == col:
                    x1 += 1
                n = x1 - x + 1
                cen = (origen[0] - (x + n / 2) * lado, origen[1] - (y + 0.5) * lado, origen[2] - GROSOR_CARA / 2)
                p.box((n * lado, lado, GROSOR_CARA), cen, col, bevel=0, studs=False, noise=0, light=False).cubito = True
                x = x1 + 1
    return p


def capas_ojo(grid, x, y, vacio):
    """Sobresale un cubito más: la pupila (oscura y rodeada) y el brillo que está pegado a ella."""
    col = tuple(grid[y][x][:3])
    rodeado = all(not vacio(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    if not rodeado:
        return False
    oscuro = lambda c: sum(c[:3]) < 330
    if oscuro(col):
        return True
    vec = [tuple(grid[y + dy][x + dx][:3]) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    return col == (255, 255, 255) and sum(oscuro(v) for v in vec) >= 2


def capas_boca(grid, x, y, vacio):
    return tuple(grid[y][x][:3]) == (255, 255, 248)  # los dientes sobresalen


# Tamaño de cada animal (no todos iguales)
ESCALA = {"Pollito": 0.7, "Conejito": 0.8, "Patito": 0.75, "Cerdito": 1.0, "Ovejita": 1.05, "Vaquita": 1.35, "Erizo": 0.8,
          "Ciervo": 1.2, "CaballoBrillo": 1.3, "Dragoncito": 1.6, "Pinguino": 0.9, "PezGlobo": 0.9, "Medusa": 1.0}

# Forma con TABLAS: las cajas grandes se arman con un núcleo y tablas encimadas arriba y abajo, cada una de otro
# tamaño (más angosta y más corta), así la forma se redondea con rectángulos pegados en vez de ser una caja.
TABLAS = [(0.92, 0.86, 0.12), (0.74, 0.64, 0.10)]  # (ancho, fondo, alto) relativos, de adentro hacia afuera (arriba)
TABLAS_ABAJO = [(0.94, 0.9, 0.12), (0.8, 0.74, 0.10)]


class Liso:
    """Cara sin studs (para las tablas que tapan el frente de la cabeza)."""
    sin_studs = True

    def __call__(self, c):
        pass


def escalar(m, k):
    for p in m.parts:
        p.pivot = p.pivot * k
        for b in p.boxes:
            b.center = b.center * k
            b.size = b.size * k
            b.bevel *= k


def tablear(m):
    for p in m.parts:
        nuevas = []
        for b in p.boxes:
            W, H, D = (float(x) for x in b.size)
            if b.rot or min(W, H, D) < 0.4 or getattr(b, "cubito", False):
                continue
            core = 1 - sum(t[2] for t in TABLAS) - sum(t[2] for t in TABLAS_ABAJO)
            cy = float(b.center[1]) - H / 2 + H * sum(t[2] for t in TABLAS_ABAJO) + H * core / 2
            arriba, abajo = cy + H * core / 2, cy - H * core / 2
            pint = {k: v for k, v in b.paint.items()}
            liso = {"nz": Liso()} if getattr(b.face.get("nz"), "sin_studs", False) else None
            for lista, sg in ((TABLAS, 1), (TABLAS_ABAJO, -1)):
                y = arriba if sg > 0 else abajo
                for fw, fd, fh in lista:
                    h = H * fh
                    c = (b.center[0], y + sg * h / 2, b.center[2] + D * (1 - fd) * 0.12)  # un poco hacia atrás
                    nb = type(b)((W * fw, h, D * fd), c, b.color, bevel=b.bevel, paint=pint, noise=b.noise,
                                 border=b.border, light=b.light, studs=b.studs, face=liso)
                    nuevas.append(nb)
                    y += sg * h
            b.size = b.size.copy()
            b.size[1] = H * core
            b.center = b.center.copy()
            b.center[1] = cy
        p.boxes.extend(nuevas)


def exportar(fn, out):
    import caras
    familia, m = fn()
    m.estilo = ESTILO
    escalar(m, ESCALA.get(m.name, 1.0))
    for p in m.parts:  # plástico: casi sin ruido
        for b in p.boxes:
            b.noise = min(b.noise, 0.015)
            if not VOXEL and b.bevel <= 0.08:  # los redondeos grandes a propósito (medusa, pez, lana) se quedan
                b.bevel = min(b.bevel, 0.012)  # esquinas casi rectas
            b.border = max(b.border, -0.08) if b.border else b.border
    nombre = m.name
    carpeta = os.path.join(out, nombre)
    os.makedirs(carpeta, exist_ok=True)

    # ---- la cara: ojos y boca hechos de cubitos (una pieza por expresión; el juego muestra una)
    cara = None
    for part in list(m.parts):
        for b in part.boxes:
            f = b.face.get("nz")
            if isinstance(f, Cara):
                hw, hh = float(b.size[0]), float(b.size[1])
                top = float(b.center[1] + hh / 2)
                Wo = 4 * f.sep * hw
                oy = top - f.ojo_y * hh - 0.09 * Wo / 2
                cara = {"pieza": part.name, "defecto": {"ojos": f.ojos, "boca": f.boca}, "modelada": True,
                        "ojos": {"c": [round(float(b.center[0]), 4), round(oy, 4), round(frente_vox(b), 4)],
                                 "t": [round(Wo, 4), round(Wo / 2, 4)]}, "boca": None, "variantes": {"ojos": [], "boca": []}}
                if f.boca:
                    Wm = f.boca_w * hw / 0.36
                    by = top - f.boca_y * hh - 0.15 * Wm / 2
                    cara["boca"] = {"c": [round(float(b.center[0]), 4), round(by, 4), round(frente_vox(b), 4)],
                                    "t": [round(Wm, 4), round(Wm / 2, 4)]}
                cara_part = part
    if cara:
        for part in m.parts:
            for b in part.boxes:
                f = b.face.get("nz")
                if isinstance(f, Hocico) and f.boca:
                    sw, sh = float(b.size[0]), float(b.size[1])
                    Wm = f.boca_w * sw / 0.36
                    by = float(b.center[1] + sh / 2) - f.boca_y * sh - 0.15 * Wm / 2
                    cara["defecto"]["boca"] = f.boca
                    cara["boca"] = {"c": [round(float(b.center[0]), 4), round(by, 4), round(frente_vox(b), 4)],
                                    "t": [round(Wm, 4), round(Wm / 2, 4)]}
        a = cara["ojos"]
        for t in dict.fromkeys([cara["defecto"]["ojos"]] + OJOS_EXTRA):
            if poner_cubos(m, "Ojos_" + t, cara_part.name, cara_part.pivot, caras.rejilla_ojos(t), a["t"][0], a["c"], a["c"][2], capas_ojo):
                cara["variantes"]["ojos"].append(t)
        if cara["boca"]:
            a = cara["boca"]
            for t in dict.fromkeys(([cara["defecto"]["boca"]] if cara["defecto"]["boca"] else []) + BOCAS_EXTRA):
                if poner_cubos(m, "Boca_" + t, cara_part.name, cara_part.pivot, caras.rejilla_boca(t), a["t"][0], a["c"], a["c"][2], capas_boca):
                    cara["variantes"]["boca"].append(t)

    if not VOXEL:
        tablear(m)
    meshes = m.build(os.path.join(carpeta, nombre + ".glb"), os.path.join(carpeta, nombre + "_textura.png"))
    piezas = {}
    tris = 0
    for part, V, N, UV, I in meshes:
        tris += len(I) // 3
        if len(V) == 0:
            continue
        lo, hi = V.min(0), V.max(0)
        centro = part.pivot + (lo + hi) / 2
        cajas = [{"t": [round(float(x), 4) for x in b.size], "c": [round(float(x), 4) for x in b.center],
                  "r": list(b.rot) if b.rot else None, "col": list(b.color)} for b in part.boxes]
        piezas[part.name] = {
            "pivot": [round(float(x), 4) for x in part.pivot],
            "parent": part.parent,
            "centro": [round(float(x), 4) for x in centro],
            "tamano": [round(float(x), 4) for x in (hi - lo)],
            "cajas": cajas,
        }
    orden = []
    while len(orden) < len(piezas):
        for n, p in piezas.items():
            if n not in orden and (p["parent"] is None or p["parent"] in orden):
                orden.append(n)
    alto = max(p["centro"][1] + p["tamano"][1] / 2 for p in piezas.values())
    rig = {"nombre": nombre, "familia": familia, "cara": cara, "alto": round(alto, 3), "triangulos": tris, "textura_px": m.atlas.size[0],
           "orden": orden, "piezas": piezas}
    with open(os.path.join(carpeta, nombre + "_rig.json"), "w") as f:
        json.dump(rig, f, indent=1)
    return rig


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "salida"
    pedidos = set(sys.argv[2:])
    for fn in TODOS:
        if pedidos and fn.__name__ not in pedidos:
            continue
        r = exportar(fn, out)
        print(f"{r['nombre']:14s} {r['familia']:11s} piezas={len(r['orden']):2d} tris={r['triangulos']:5d} "
              f"alto={r['alto']} textura={r['textura_px']}")
