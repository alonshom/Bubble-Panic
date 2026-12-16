"""Textura STUD de Bubble Panic: 2x2 tacos cuadrados (sin bordes redondos) por cuadro.
Genera arte/texturas/stud_color.png (gris claro: Roblox lo tiñe con el color de cada pieza)
y arte/texturas/stud_normal.png (relieve, formato OpenGL: verde = arriba).
Uso: python3 tools/texturas/stud.py"""
import os
import numpy as np
from PIL import Image

T = 512          # pixeles del cuadro (2x2 tacos)
CELDA = T // 2   # un taco por celda
MARGEN = 40      # de la orilla de la celda al taco
BISEL = 22       # ancho del bisel del taco
RANURA = 5       # ranura oscura entre celdas
INCL = 0.75      # inclinación del bisel en el mapa normal

col = np.full((T, T), 0.90)
nx = np.zeros((T, T)); ny = np.zeros((T, T))
ys, xs = np.mgrid[0:T, 0:T]
cx = xs % CELDA; cy = ys % CELDA
# ranura entre celdas (borde de la placa)
ranura = (cx < RANURA) | (cx >= CELDA - RANURA) | (cy < RANURA) | (cy >= CELDA - RANURA)
col[ranura] = 0.70
# taco
a0, a1 = MARGEN, CELDA - MARGEN
dentro = (cx >= a0) & (cx < a1) & (cy >= a0) & (cy < a1)
dl = cx - a0; dr = a1 - 1 - cx; dt = cy - a0; db = a1 - 1 - cy
d = np.minimum(np.minimum(dl, dr), np.minimum(dt, db))
cara = dentro & (d >= BISEL)
col[cara] = 0.97
bisel = dentro & (d < BISEL)
lado = np.argmin(np.stack([dl, dr, dt, db]), axis=0)  # 0 izq, 1 der, 2 arriba, 3 abajo
luz = {0: 1.0, 1: 0.74, 2: 1.0, 3: 0.70}
for k, v in luz.items():
    m = bisel & (lado == k)
    col[m] = v
    if k == 0: nx[m] = -INCL
    if k == 1: nx[m] = INCL
    if k == 2: ny[m] = INCL   # arriba de la imagen = +Y (OpenGL)
    if k == 3: ny[m] = -INCL
# sombrita del taco sobre la placa (abajo y a la derecha)
sombra = (~dentro) & (~ranura) & (cx >= a0 + 6) & (cx < a1 + 8) & (cy >= a0 + 6) & (cy < a1 + 8)
col[sombra] *= 0.9
nz = np.sqrt(np.clip(1 - nx**2 - ny**2, 0, 1))
aqui = os.path.join(os.path.dirname(__file__), "..", "..", "arte", "texturas")
os.makedirs(aqui, exist_ok=True)
Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8), "L").convert("RGB").save(os.path.join(aqui, "stud_color.png"))
n = np.stack([(nx * 0.5 + 0.5), (ny * 0.5 + 0.5), (nz * 0.5 + 0.5)], axis=-1)
Image.fromarray((n * 255).astype(np.uint8), "RGB").save(os.path.join(aqui, "stud_normal.png"))
print("listo")
