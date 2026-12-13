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


def pupila(g, x0, y0, w=3, h=3, brillo=True, iris=True):
    g.rect(x0, y0, x0 + w - 1, y0 + h - 1, NEGRO)
    if iris and w >= 3 and h >= 3:
        g.rect(x0 + 1, y0 + h - 1, x0 + w - 2, y0 + h - 1, IRIS)
    if brillo:
        g.set(x0 + w - 2, y0, BLANCO)


ESTRELLA = ["  y  ", " yyy ", "yyyyy", " yyy ", " y y "]


# ---------------------------------------------------------------- tipos de OJOS
# Cada función dibuja el ojo IZQUIERDO en una rejilla 16x16 (centro x=8, y≈9; "hacia la nariz" = +x).
# "lado" = -1 izquierdo, 1 derecho (el derecho se dibuja igual y luego se refleja).
def ojo(tipo, lado):
    g = Rejilla(16, 16)
    if tipo == "redondo":
        g.elipse(8, 9, 5, 5)
        pupila(g, 8, 8, 3, 4)
    elif tipo == "grande":
        g.elipse(8, 9, 6, 6)
        pupila(g, 7, 8, 4, 4)
        g.set(7, 11, BLANCO)
    elif tipo == "brillante":
        g.elipse(8, 9, 5.5, 5.5)
        g.elipse(8.5, 9.5, 3.6, 3.6, NEGRO, None)
        g.rect(7, 11, 9, 12, IRIS)
        g.rect(8, 7, 9, 8, BLANCO)
        g.set(6, 11, BLANCO)
    elif tipo == "cuadrado":  # ojo cuadrado blanco con pupila cuadrada
        g.caja(4, 6, 11, 13)
        g.rect(7, 8, 9, 10, NEGRO)
        g.set(9, 8, BLANCO)
    elif tipo == "puntos":  # ojitos negros rectangulares con brillo
        g.rect(6, 6, 9, 11, NEGRO)
        g.set(8, 7, BLANCO)
    elif tipo == "dormilon":
        g.elipse(8, 9, 5, 5)
        pupila(g, 7, 10, 3, 3, brillo=False)
        g.borrar_arriba(lambda x: 9)
        g.rect(2, 9, 13, 10, NEGRO)
    elif tipo == "lado":  # aburrida, mirando de reojo (los dos ojos al mismo lado)
        g.caja(3, 7, 12, 13)
        px = 9 if lado < 0 else 4
        g.rect(px, 9, px + 2, 12, NEGRO)
        g.rect(2, 7, 13, 8, NEGRO)
    elif tipo in ("enojado", "decidido"):
        g.elipse(8, 9.5, 5, 5)
        pupila(g, 8, 9, 3, 3)
        y0, y1 = (3, 8) if tipo == "enojado" else (4, 6)
        f = lambda x: y0 + (y1 - y0) * (x - 2) / 11
        g.borrar_arriba(lambda x: f(x) + 1)
        g.linea([(2, y0), (13, y1)], NEGRO, 2)
    elif tipo == "fiero":  # ojo de dragón: iris dorado con pupila de rendija
        g.elipse(8, 10, 6, 4.5)
        g.elipse(8.5, 10, 3, 3.5, ORO, ORO2)
        g.rect(8, 8, 8, 12, NEGRO)
        g.set(10, 8, BLANCO)
        g.borrar_arriba(lambda x: 5 + 4 * (x - 1) / 13 + 1)
        g.linea([(1, 5), (14, 9)], NEGRO, 2)
    elif tipo == "sospecha":  # un ojo entrecerrado y una ceja levantada
        if lado < 0:
            g.elipse(8, 9, 5, 5)
            pupila(g, 9, 10, 3, 3, brillo=False)
            g.borrar_arriba(lambda x: 9)
            g.rect(2, 8, 13, 9, NEGRO)
        else:
            g.elipse(8, 9.5, 5, 5)
            pupila(g, 9, 8, 3, 4)
            g.linea([(3, 3), (5, 1), (10, 1), (12, 2)], NEGRO, 2)
    elif tipo == "pestanas":
        g.elipse(8, 9.5, 4.5, 5)
        pupila(g, 7, 8, 4, 4)
        for (x, y) in ((4, 4), (2, 5), (6, 3)):
            g.rect(x, y, x, y + 1, NEGRO)
        g.set(3, 4, NEGRO)
        g.set(1, 5, NEGRO)
        g.set(5, 3, NEGRO)
    elif tipo == "curioso":  # ojo cuadradito con ceja arqueada
        g.caja(4, 6, 11, 13)
        pupila(g, 7, 8, 3, 3)
        g.ascii(["  kkkkkk  ", " k      k ", "k        k"], 3, 1)
    elif tipo == "loco":  # uno grande redondo y uno chico cuadrado
        if lado < 0:
            g.elipse(8, 9, 6, 6)
            g.rect(5, 6, 6, 7, NEGRO)
        else:
            g.caja(5, 8, 11, 14)
            g.rect(8, 11, 9, 12, NEGRO)
    elif tipo == "susto":
        g.elipse(8, 9.5, 6, 6)
        g.rect(7, 9, 8, 10, NEGRO)
        g.linea([(4, 2), (6, 1), (10, 1), (12, 2)], NEGRO, 1)
    elif tipo == "feliz":  # ^ ^
        g.ascii([
            "     kkkk     ",
            "    kk  kk    ",
            "   kk    kk   ",
            "  kk      kk  ",
            "  k        k  ",
        ], 1, 7)
    elif tipo == "cerrado":  # dormido: ‿
        g.ascii([
            "  k        k  ",
            "  kk      kk  ",
            "   kkkkkkkk   ",
        ], 1, 9)
    elif tipo == "estrellas":
        g.elipse(8, 9.5, 5.5, 5.5)
        g.ascii(ESTRELLA, 6, 7)
        g.set(11, 7, BLANCO)
    elif tipo == "mareado":  # espiral cuadrada
        g.elipse(8, 9.5, 5.5, 5.5)
        g.ascii([
            "kkkkkk",
            "k    k",
            "k kk k",
            "k  k k",
            "kkkk k",
        ], 5, 7)
    else:
        raise ValueError(tipo)
    return g.espejo() if lado > 0 else g


def ojos(tipo):
    """Los DOS ojos: 512x256 (32x16 cuadraditos), centros en x=25% y 75%."""
    img = Image.new("RGBA", (512, 256), NADA)
    img.alpha_composite(ojo(tipo, -1).imagen(), (0, 0))
    img.alpha_composite(ojo(tipo, 1).imagen(), (256, 0))
    return img


# ---------------------------------------------------------------- tipos de BOCA (16x8 cuadraditos)
BOCAS_PX = {
    "sonrisa": [
        "                ",
        "                ",
        "   k        k   ",
        "   kk      kk   ",
        "    kkkkkkkk    ",
    ],
    "plana": [
        "                ",
        "                ",
        "                ",
        "    kkkkkkkk    ",
    ],
    "mueca": [
        "                ",
        "                ",
        "           kk   ",
        "        kkk     ",
        "   kkkkk        ",
    ],
    "abierta": [
        "                ",
        "                ",
        "   kkkkkkkkkk   ",
        "   kttttttttk   ",
        "   kmmmmmmmmk   ",
        "    kmmllmmk    ",
        "     kllllk     ",
        "      kkkk      ",
    ],
    "sonrisa_grande": [
        "                ",
        "                ",
        " kkkkkkkkkkkkkk ",
        " kttkttkkttkttk ",
        "  kmmmmmmmmmmk  ",
        "   kmmmllmmmk   ",
        "    kkkkkkkk    ",
    ],
    "dientes": [  # dientes de conejo
        "                ",
        "   k        k   ",
        "    kkkkkkkk    ",
        "     kttkttk    ",
        "     kttkttk    ",
        "     kkkkkkk    ",
    ],
    "colmillos": [
        "                ",
        "                ",
        "  k          k  ",
        "   kkkkkkkkkk   ",
        "    tk    kt    ",
        "    t      t    ",
    ],
    "grito": [
        "                ",
        "      kkkk      ",
        "     kmmmmk     ",
        "    kmmmmmmk    ",
        "    kmmmmmmk    ",
        "    kmllllmk    ",
        "     kllllk     ",
        "      kkkk      ",
    ],
    "mastica": [
        "                ",
        "                ",
        "   k   kk   k   ",
        "    k k  k k    ",
        "     k    k     ",
    ],
    "dormido": [
        "                ",
        "                ",
        "       kk       ",
        "      kmmk      ",
        "       kk       ",
    ],
    "lengua": [
        "                ",
        "   k        k   ",
        "   kk      kk   ",
        "    kkkkkkkk    ",
        "         kllk   ",
        "         kllk   ",
        "          kk    ",
    ],
}


def boca(tipo):
    """256x128 (16x8 cuadraditos), la línea de la boca cerca del 35% de alto."""
    g = Rejilla(16, 8)
    g.ascii(BOCAS_PX[tipo])
    return g.imagen()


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
    hoja = Image.new("RGBA", (512 * 4, 256 * 5 + 128 * 2), (240, 190, 120, 255))
    for i, t in enumerate(OJOS):
        hoja.alpha_composite(ojos(t), ((i % 4) * 512, (i // 4) * 256))
    for i, t in enumerate(BOCAS):
        hoja.alpha_composite(boca(t), ((i % 8) * 256, 256 * 5 + (i // 8) * 128))
    hoja.convert("RGB").save(os.path.join(out, "_muestra.png"))
    print(len(OJOS), "ojos,", len(BOCAS), "bocas")
