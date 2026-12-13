"""
Biblioteca de CARAS (ojos y bocas) para todos los animales. Son imágenes PNG transparentes que el juego
pone como Decal delante de la cabeza y cambia según la animación (expresiones).

  ojos_<tipo>.png  512x256: los DOS ojos (centros en x=25% y 75%, y=59%)
  boca_<tipo>.png  256x128: la boca centrada

Estilo PIXEL: se dibujan con cuadraditos (rejilla) y se agrandan sin suavizar.
Uso: python3 caras.py <carpeta_salida>
"""
import json
import os
import sys

from PIL import Image

NEGRO = (22, 20, 28, 255)
BLANCO = (255, 255, 255, 255)
IRIS = (70, 84, 130, 255)
BOCA = (110, 30, 52, 255)
LENGUA = (255, 112, 138, 255)
DIENTE = (255, 255, 248, 255)
ORO = (255, 200, 40, 255)
ORO2 = (225, 130, 20, 255)
NADA = (0, 0, 0, 0)
COL = {".": NADA, "k": NEGRO, "w": BLANCO, "i": IRIS, "m": BOCA, "l": LENGUA, "t": DIENTE, "y": ORO, "o": ORO2}

# Estilo PIXEL (como los juegos de bloques): cada ojo es una rejilla de 16x16 cuadraditos, la boca 16x8.
# Se dibuja en la rejilla y se agranda sin suavizar (cada cuadradito = 16x16 px).
CEL = 16


class Rejilla:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.c = [[NADA] * w for _ in range(h)]

    def set(self, x, y, col):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.c[y][x] = col

    def get(self, x, y):
        return self.c[y][x] if 0 <= x < self.w and 0 <= y < self.h else NADA

    def rect(self, x0, y0, x1, y1, col):  # inclusivo
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, col)

    def elipse(self, cx, cy, rx, ry, col=BLANCO, borde=NEGRO):
        dentro = set()
        for y in range(self.h):
            for x in range(self.w):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                    dentro.add((x, y))
        for x, y in dentro:
            fuera = any((x + dx, y + dy) not in dentro for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            self.set(x, y, borde if (borde and fuera) else col)

    def caja(self, x0, y0, x1, y1, col=BLANCO, borde=NEGRO):
        self.rect(x0, y0, x1, y1, borde)
        self.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, col)

    def linea(self, pts, col=NEGRO, g=1):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
            for k in range(n + 1):
                x = round(x0 + (x1 - x0) * k / n)
                y = round(y0 + (y1 - y0) * k / n)
                self.rect(x, y, x + g - 1, y + g - 1, col)

    def borrar_arriba(self, f):
        for x in range(self.w):
            for y in range(self.h):
                if y < f(x):
                    self.c[y][x] = NADA

    def ascii(self, filas, x0=0, y0=0):
        for j, fila in enumerate(filas):
            for i, ch in enumerate(fila):
                if ch != " ":
                    self.set(x0 + i, y0 + j, COL[ch])

    def espejo(self):
        r = Rejilla(self.w, self.h)
        r.c = [fila[::-1] for fila in self.c]
        return r

    def imagen(self):
        img = Image.new("RGBA", (self.w, self.h))
        img.putdata([p for fila in self.c for p in fila])
        return img.resize((self.w * CEL, self.h * CEL), Image.NEAREST)


# ---------------------------------------------------------------- OJOS (8x8 cuadraditos por ojo)
# Se dibuja el ojo IZQUIERDO (el lado derecho del dibujo mira hacia la nariz); el derecho es su reflejo.
# Si un tipo tiene "tipo|d", ese es el dibujo del ojo derecho (antes de reflejarlo).
# k negro · w blanco · i iris · y dorado · o naranja
OJOS_PX = {
    "redondo": ["", "", "  kkkk", " kwwwwk", " kwkkwk", " kwkkwk", " kwwwwk", "  kkkk"],
    "grande": ["  kkkk", " kwwwwk", "kwwwwwwk", "kwwkkwwk", "kwwkkkwk", "kwwkkkwk", " kwwwwk", "  kkkk"],
    "brillante": ["", "  kkkk", " kwwwwk", " kkkwkk", " kkkkkk", " kwkkik", " kwiiwk", "  kkkk"],
    "cuadrado": ["", "", " kkkkkk", " kwwwwk", " kwkkwk", " kwkkwk", " kwwwwk", " kkkkkk"],
    "puntos": ["", "", "", "   kw", "   kk", "   kk"],
    "dormilon": ["", "", "", "", "kkkkkkkk", " kwkkwk", "  kkkk"],
    "lado": ["", "", "", "", "kkkkkkkk", " kwwkkk", " kwwkkk", " kkkkkk"],
    "lado|d": ["", "", "", "", "kkkkkkkk", " kkkwwk", " kkkwwk", " kkkkkk"],
    "enojado": ["", "kk", " kkkk", " kwwkkkk", " kwkkwk", " kwkkwk", " kwwwwk", "  kkkk"],
    "decidido": ["", "", "kkkkk", " kkkkkkk", " kwkkwk", " kwkkwk", " kwwwwk", "  kkkk"],
    "fiero": ["", "", "kk", "kkkkk", " kkkkkkk", " kyykyk", " kyykyk", "  kkkk"],
    "sospecha": ["", "", "", "", "kkkkkkkk", " kwwkkk", "  kkkk"],
    "sospecha|d": ["  kkkk", " k    k", "  kkkk", " kwwwwk", " kwkkwk", " kwkkwk", " kwwwwk", "  kkkk"],
    "pestanas": ["", "k k", " kkkkk", "kkwwwwk", " kwkkwk", " kwkkwk", " kwwwwk", "  kkkk"],
    "curioso": ["  kkkk", " k    k", "", " kkkkkk", " kwwwwk", " kwkkwk", " kwkkwk", " kkkkkk"],
    "loco": ["  kkkk", " kwwwwk", "kkkwwwwk", "kkkwwwwk", "kwwwwwwk", "kwwwwwwk", " kwwwwk", "  kkkk"],
    "loco|d": ["", "", "", "  kkkk", "  kwwk", "  kwkk", "  kkkk"],
    "susto": ["  kkkk", "", "  kkkk", " kwwwwk", "kwwwwwwk", "kwwwkwwk", " kwwwwk", "  kkkk"],
    "feliz": ["", "", "", "  kkkk", " k    k", "k      k"],
    "cerrado": ["", "", "", "", "k      k", " k    k", "  kkkk"],
    "estrellas": ["", "  kkkk", " kwwwwk", "kwwyywwk", "kwyyyywk", "kwwyywwk", " kywwyk", "  kkkk"],
    "mareado": ["", "  kkkk", " kwwwwk", "kwkkkkwk", "kwkwwkwk", "kwkwkkwk", " kwwwwk", "  kkkk"],
}

# ---------------------------------------------------------------- BOCAS (10x5 cuadraditos)
# k negro · m boca · l lengua · t diente
BOCAS_PX = {
    "sonrisa": ["", " k      k", "  kkkkkk"],
    "plana": ["", "", "  kkkkkk"],
    "mueca": ["", "       kk", "  kkkkk"],
    "abierta": [" kkkkkkkk", " kttttttk", " kmmmmmmk", "  kmllmk", "   kkkk"],
    "sonrisa_grande": ["kkkkkkkkkk", "kttttttttk", " kmmllmmk", "  kkkkkk"],
    "dientes": [" k      k", "  kkkkkk", "  kttttk", "  kttttk", "  kkkkkk"],
    "colmillos": [" k      k", "  kkkkkk", "  t    t"],
    "grito": ["   kkkk", "  kmmmmk", "  kmmmmk", "  kmllmk", "   kkkk"],
    "mastica": ["", " k  kk  k", "  kk  kk"],
    "dormido": ["", "    kk", "   kmmk", "    kk"],
    "lengua": [" k      k", "  kkkkkk", "     kllk", "      kk"],
}


def _rejilla(filas, w, h):
    g = Rejilla(w, h)
    g.ascii([f.ljust(w)[:w] for f in filas])
    return g


def rejilla_ojos(tipo):
    """Los dos ojos como rejilla de 18x8 colores (RGBA), para armarlos con cubitos."""
    izq = _rejilla(OJOS_PX[tipo], 8, 8)
    der = _rejilla(OJOS_PX.get(tipo + "|d", OJOS_PX[tipo]), 8, 8).espejo()
    # en la rejilla, x=0 es el lado IZQUIERDO de la imagen = ojo derecho del animal (mirándolo de frente)
    hueco = [(0, 0, 0, 0)] * 2  # 2 cuadraditos entre los ojos
    return [izq.c[y] + hueco + der.c[y] for y in range(8)]


def rejilla_boca(tipo):
    return _rejilla(BOCAS_PX[tipo], 10, 5).c


def _img(grid, cel):
    h, w = len(grid), len(grid[0])
    img = Image.new("RGBA", (w, h))
    img.putdata([p for fila in grid for p in fila])
    return img.resize((w * cel, h * cel), Image.NEAREST)


def ojos(tipo):
    return _img(rejilla_ojos(tipo), 28)  # 504x224


def boca(tipo):
    return _img(rejilla_boca(tipo), 25)  # 250x125


OJOS = ["redondo", "grande", "brillante", "cuadrado", "puntos", "dormilon", "lado", "enojado", "fiero", "decidido", "sospecha", "pestanas",
        "curioso", "loco", "susto", "feliz", "cerrado", "estrellas", "mareado"]
BOCAS = ["sonrisa", "plana", "mueca", "abierta", "sonrisa_grande", "dientes", "colmillos", "grito", "mastica", "dormido",
         "lengua"]

# Qué cara pone cada animación. "defecto" = la mirada propia de cada animal (está en su rig.json).
# La misma tabla está en src/client/Animador.lua: si cambias una, cambia la otra.
EXPRESIONES = {
    "reposo": {"ojos": "defecto", "boca": "defecto"},
    "caminar": {"ojos": "defecto", "boca": "defecto"},
    "correr": {"ojos": "decidido", "boca": "abierta"},
    "susto": {"ojos": "susto", "boca": "grito"},
    "feliz": {"ojos": "feliz", "boca": "abierta"},
    "comer": {"ojos": "feliz", "boca": "mastica"},
    "dormir": {"ojos": "cerrado", "boca": "dormido"},
    "brazos": {"ojos": "estrellas", "boca": "sonrisa"},
}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "caras"
    os.makedirs(out, exist_ok=True)
    for t in OJOS:
        ojos(t).save(os.path.join(out, f"ojos_{t}.png"))
    for t in BOCAS:
        boca(t).save(os.path.join(out, f"boca_{t}.png"))
    with open(os.path.join(out, "expresiones.json"), "w") as f:
        json.dump(EXPRESIONES, f, indent=1, ensure_ascii=False)
    # hoja de muestra
    hoja = Image.new("RGBA", (512 * 4, 256 * 5 + 128 * 2 + 16), (240, 190, 120, 255))
    for i, t in enumerate(OJOS):
        hoja.alpha_composite(ojos(t), ((i % 4) * 512, (i // 4) * 256))
    for i, t in enumerate(BOCAS):
        hoja.alpha_composite(boca(t), ((i % 8) * 256, 256 * 5 + (i // 8) * 128))
    hoja.convert("RGB").save(os.path.join(out, "_muestra.png"))
    print(len(OJOS), "ojos,", len(BOCAS), "bocas")
