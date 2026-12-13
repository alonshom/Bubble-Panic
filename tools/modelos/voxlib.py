"""
voxlib: genera modelos de "bloques biselados con textura pixelada" y los guarda en .glb.

Cada modelo se arma con piezas (Part). Cada pieza es una malla aparte con su
punto de giro (pivot) para poder animarla desde el juego (patas, cabeza, alas...).
Todas las piezas comparten UNA textura (atlas) para subir un solo archivo de imagen.

Convención: Y arriba, el frente del modelo mira hacia -Z (como en Roblox). Unidades = studs.
"""
import json
import math
import random
import struct

import numpy as np
from PIL import Image

PX = 16  # pixeles de textura por stud


def clamp8(v):
    return max(0, min(255, int(round(v))))


def shade(col, f):
    """f>0 aclara hacia blanco, f<0 oscurece hacia negro."""
    r, g, b = col
    if f >= 0:
        return (clamp8(r + (255 - r) * f), clamp8(g + (255 - g) * f), clamp8(b + (255 - b) * f))
    return (clamp8(r * (1 + f)), clamp8(g * (1 + f)), clamp8(b * (1 + f)))


def hexc(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


# ---------------------------------------------------------------- pintura de caras
class FaceCanvas:
    """Imagen pequeña de una cara de un bloque. (0,0) = arriba-izquierda mirando la cara desde fuera."""

    def __init__(self, w, h, base, rng, noise=0.05, border=-0.12):
        self.w, self.h = w, h
        self.img = Image.new("RGB", (w, h), base)
        p = self.img.load()
        for y in range(h):
            for x in range(w):
                n = rng.uniform(-noise, noise)
                p[x, y] = shade(base, n)
        if border and w > 2 and h > 2:
            for x in range(w):
                p[x, 0] = shade(p[x, 0], border)
                p[x, h - 1] = shade(p[x, h - 1], border)
            for y in range(h):
                p[0, y] = shade(p[0, y], border)
                p[w - 1, y] = shade(p[w - 1, y], border)
        self.p = p

    def px(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[int(x), int(y)] = col

    def rect(self, x, y, w, h, col):
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                self.px(xx, yy, col)

    def get(self, x, y):
        x = min(max(int(x), 0), self.w - 1)
        y = min(max(int(y), 0), self.h - 1)
        return self.p[x, y]


FACES = {
    # nombre: (normal, eje u, eje v)  u = derecha, v = abajo vistos desde fuera
    "px": ((1, 0, 0), (0, 0, 1), (0, -1, 0)),
    "nx": ((-1, 0, 0), (0, 0, -1), (0, -1, 0)),
    "py": ((0, 1, 0), (1, 0, 0), (0, 0, 1)),
    "ny": ((0, -1, 0), (1, 0, 0), (0, 0, -1)),
    "pz": ((0, 0, 1), (-1, 0, 0), (0, -1, 0)),   # atrás
    "nz": ((0, 0, -1), (1, 0, 0), (0, -1, 0)),   # frente
}


class Box:
    def __init__(self, size, center, color, bevel=0.06, paint=None, noise=0.05, border=-0.12, rot=None, light=True,
                 studs=None, face=None):
        self.size = np.array(size, float)
        self.center = np.array(center, float)
        self.color = color
        self.bevel = min(bevel, float(min(size)) * 0.3)
        self.paint = paint or {}  # nombre cara -> fn(canvas) ; "*" para todas
        self.noise = noise
        self.border = border
        self.rot = rot  # (eje 'x'|'y'|'z', grados) alrededor del centro
        self.light = light  # sombreado por cara (arriba claro, abajo oscuro)
        self.studs = studs  # None = lo que diga el modelo; True/False para forzar
        self.face = face or {}  # pintura que va ENCIMA de los studs (caras, ojos): nombre cara -> fn(canvas)


class Part:
    def __init__(self, name, pivot, parent=None):
        self.name = name
        self.pivot = np.array(pivot, float)
        self.parent = parent
        self.boxes = []
        self.cubos = None  # opcional: (lado, {(i,j,k): color}, origen, ejes) cubitos puestos a mano (ojos, boca)

    def box(self, *a, **k):
        b = Box(*a, **k)
        self.boxes.append(b)
        return b


def studs(c, pitch, size=None, geo=False):
    """Studs (estilo STUD). Con geo=True los studs son bloquecitos 3D de verdad (la malla los crea) y aquí
    solo se pinta una sombrita en su base; devuelve sus posiciones (s, t, ancho, alto) en 0..1 de la cara.
    Con geo=False se dibuja el relieve en la textura."""
    size = size or max(3, round(pitch * (0.66 if geo else 0.56)))
    nx, ny = (c.w - 2) // pitch, (c.h - 2) // pitch
    ox = (c.w - nx * pitch) // 2 + (pitch - size) // 2
    oy = (c.h - ny * pitch) // 2 + (pitch - size) // 2
    pos = []
    for j in range(ny):
        for i in range(nx):
            x0, y0 = ox + i * pitch, oy + j * pitch
            if geo:
                pos.append(((x0 + size / 2) / c.w, (y0 + size / 2) / c.h, size / c.w, size / c.h))
                for k in range(-1, size + 1):  # contorno oscuro en la base (oclusión)
                    for (xx, yy) in ((x0 + k, y0 - 1), (x0 + k, y0 + size), (x0 - 1, y0 + k), (x0 + size, y0 + k)):
                        if 0 <= xx < c.w and 0 <= yy < c.h:
                            c.px(xx, yy, shade(c.get(xx, yy), -0.16))
                continue
            for yy in range(size):
                for xx in range(size):
                    if yy == 0 or xx == 0:
                        f = 0.3
                    elif yy == size - 1 or xx == size - 1:
                        f = -0.24
                    else:
                        f = 0.07
                    c.px(x0 + xx, y0 + yy, shade(c.get(x0 + xx, y0 + yy), f))
            for k in range(1, size + 1):  # sombrita proyectada
                c.px(x0 + size, y0 + k, shade(c.get(x0 + size, y0 + k), -0.1))
                c.px(x0 + k, y0 + size, shade(c.get(x0 + k, y0 + size), -0.1))
    return pos


def celda_stud(col, n=32):
    """Un cuadrito de n x n px con UN stud en relieve (como la textura de studs de Roblox)."""
    img = Image.new("RGB", (n, n), col)
    p = img.load()
    a, b = n // 4, n - n // 4 - 1  # el stud ocupa la mitad central
    e = max(1, n // 16)
    for y in range(a, b + 1):
        for x in range(a, b + 1):
            if y < a + e or x < a + e:
                f = 0.3
            elif y > b - e or x > b - e:
                f = -0.26
            else:
                f = 0.05
            p[x, y] = shade(col, f)
    for k in range(a + 1, b + 2):  # sombra
        if b + 1 < n:
            p[b + 1, k] = shade(col, -0.12)
            p[k, b + 1] = shade(col, -0.12)
    return img


def tablas(c, pitch, rng, vacio=0.12):
    """Relieve de TABLAS: rectángulos en relieve de tamaños distintos (1x1 a 3x2 unidades), puestos al azar
    como piezas encajadas, con huecos. Se ve menos cuadriculado que una rejilla de studs."""
    nx, ny = max(1, c.w // pitch), max(1, c.h // pitch)
    ux, uy = c.w / nx, c.h / ny
    libre = [[True] * nx for _ in range(ny)]
    celdas = [(i, j) for j in range(ny) for i in range(nx)]
    rng.shuffle(celdas)
    m = max(2, round(pitch * 0.13))  # separación entre tablas
    e = max(1, round(pitch * 0.1))   # borde con luz/sombra
    for i, j in celdas:
        if not libre[j][i]:
            continue
        opciones = [(3, 1), (2, 1), (1, 2), (2, 2), (1, 1), (3, 2), (1, 3)]
        rng.shuffle(opciones)
        w = h = 1
        for (a, b) in opciones:
            if i + a <= nx and j + b <= ny and all(libre[j + y][i + x] for y in range(b) for x in range(a)):
                w, h = a, b
                break
        for y in range(h):
            for x in range(w):
                libre[j + y][i + x] = False
        if rng.random() < vacio:
            continue
        x0, y0 = round(i * ux) + m, round(j * uy) + m
        x1, y1 = round((i + w) * ux) - m - 1, round((j + h) * uy) - m - 1
        if x1 - x0 < 2 * e + 1 or y1 - y0 < 2 * e + 1:
            continue
        for yy in range(y0, y1 + 1):
            for xx in range(x0, x1 + 1):
                if yy < y0 + e or xx < x0 + e:
                    f = 0.24
                elif yy > y1 - e or xx > x1 - e:
                    f = -0.22
                else:
                    f = 0.05
                c.px(xx, yy, shade(c.get(xx, yy), f))
        for k in range(x0 + 1, x1 + 2):  # sombra abajo
            c.px(k, y1 + 1, shade(c.get(k, y1 + 1), -0.12))
        for k in range(y0 + 1, y1 + 2):  # sombra a la derecha
            c.px(x1 + 1, k, shade(c.get(x1 + 1, k), -0.12))


class Model:
    def __init__(self, name, seed=1, px=None, stud_pitch=None, stud_geo=False, stud_alto=0.035, voxel=None):
        self.name = name
        self.redondeo = 0.4  # en modo cubitos: cuánto se redondean las esquinas (0 = cajas)
        self.voxel = voxel  # si es un número: el modelo se arma con cubitos de ese tamaño (1 stud por cubito)
        self.stud_geo = stud_geo  # studs como geometría 3D (sobresalen de verdad)
        self.stud_alto = stud_alto  # cuánto sobresalen (studs)
        self.px = px or PX  # pixeles de textura por stud
        self.stud_pitch = stud_pitch  # None = sin studs; si no, cada cuántos pixeles va un stud
        self.parts = []
        self.rng = random.Random(seed)

    def part(self, name, pivot, parent=None):
        p = Part(name, pivot, parent)
        self.parts.append(p)
        return p

    # ------------------------------------------------------------ construcción
    def build(self, path_glb, path_png=None, upscale=None, atlas_size=None):
        if self.voxel:
            return self._build_vox(path_glb, path_png)
        faces = []  # (part, box, facename, canvas)
        for part in self.parts:
            for b in part.boxes:
                for fn, (n, u, v) in FACES.items():
                    au = int(np.argmax(np.abs(u)))
                    av = int(np.argmax(np.abs(v)))
                    w = max(2, int(round(b.size[au] * self.px)))
                    h = max(2, int(round(b.size[av] * self.px)))
                    base = b.color
                    if b.light:
                        base = shade(base, {"py": 0.10, "ny": -0.22, "px": -0.06, "nx": -0.06, "pz": -0.12, "nz": 0.0}[fn])
                    c = FaceCanvas(w, h, base, self.rng, b.noise, b.border)
                    fnp = b.paint.get(fn) or b.paint.get("*")
                    if fnp:
                        fnp(c)
                    if "*" in b.paint and fn in b.paint:
                        b.paint["*"](c)
                    usar = b.studs if b.studs is not None else (self.stud_pitch is not None)
                    if getattr(b.face.get(fn), "sin_studs", False):
                        usar = False
                    c.studs = []
                    if usar and self.stud_pitch and min(w, h) >= self.stud_pitch:
                        geo = self.stud_geo and fn != "ny"
                        if getattr(self, "estilo", "studs") == "tablas":
                            tablas(c, self.stud_pitch, self.rng)
                        else:
                            c.studs = studs(c, self.stud_pitch, geo=geo)
                    fpost = b.face.get(fn) or b.face.get("*")
                    if fpost:
                        fpost(c)
                    faces.append([part, b, fn, c])
        # empaquetado simple por estantes (con 1 px de margen repetido)
        faces_sorted = sorted(range(len(faces)), key=lambda i: -faces[i][3].h)
        size = atlas_size or 128
        while True:
            x = y = shelf = 0
            pos = {}
            ok = True
            for i in faces_sorted:
                c = faces[i][3]
                W, H = c.w + 2, c.h + 2
                if x + W > size:
                    x, y, shelf = 0, y + shelf, 0
                if y + H > size:
                    ok = False
                    break
                pos[i] = (x + 1, y + 1)
                x += W
                shelf = max(shelf, H)
            if ok:
                break
            size *= 2
        atlas = Image.new("RGB", (size, size), (255, 0, 255))
        for i, (px_, py_) in pos.items():
            c = faces[i][3]
            img = c.img
            # margen: repetir bordes para que el filtrado no mezcle colores
            pad = img.resize((c.w + 2, c.h + 2), Image.NEAREST)
            pad.paste(img, (1, 1))
            pad.paste(img.crop((0, 0, c.w, 1)), (1, 0))
            pad.paste(img.crop((0, c.h - 1, c.w, c.h)), (1, c.h + 1))
            pad.paste(pad.crop((1, 0, 2, c.h + 2)), (0, 0))
            pad.paste(pad.crop((c.w, 0, c.w + 1, c.h + 2)), (c.w + 1, 0))
            atlas.paste(pad, (px_ - 1, py_ - 1))
            faces[i].append((px_, py_))
        if upscale is None:
            upscale = max(1, 1024 // size)  # textura final de hasta 1024 (lo máximo que usa Roblox)
        big = atlas.resize((size * upscale, size * upscale), Image.NEAREST)
        self.atlas = big
        self.atlas_px = size

        # mallas por pieza
        meshes = {}
        for f in faces:
            part, b, fn, c, (ox, oy) = f
            meshes.setdefault(part.name, []).append((b, fn, c, ox, oy))
        out = []
        for part in self.parts:
            V, N, UV, I = [], [], [], []
            boxes = {}
            for b, fn, c, ox, oy in meshes.get(part.name, []):
                boxes.setdefault(id(b), (b, {}))[1][fn] = (c, ox, oy)
            for b, fmap in boxes.values():
                self._bevel_box(b, fmap, part.pivot, V, N, UV, I, size)
            out.append((part, np.array(V, np.float32), np.array(N, np.float32), np.array(UV, np.float32), np.array(I, np.uint32)))
        self._write_glb(path_glb, out, big)
        if path_png:
            big.save(path_png)
        return out

    # ------------------------------------------------------------ modo CUBITOS (voxel + textura de studs)
    def _lienzos(self, b):
        """Pinta las 6 caras de una caja (sin ruido, sin borde, sin studs) y las devuelve por nombre."""
        out = {}
        for fn, (n, u, v) in FACES.items():
            au, av = int(np.argmax(np.abs(u))), int(np.argmax(np.abs(v)))
            w = max(2, int(round(b.size[au] * self.px)))
            h = max(2, int(round(b.size[av] * self.px)))
            c = FaceCanvas(w, h, b.color, self.rng, 0, 0)
            fnp = b.paint.get(fn) or b.paint.get("*")
            if fnp:
                fnp(c)
            if "*" in b.paint and fn in b.paint:
                b.paint["*"](c)
            fpost = b.face.get(fn) or b.face.get("*")
            if fpost:
                fpost(c)
            out[fn] = c
        return out

    @staticmethod
    def _rot(b):
        R = np.eye(3)
        if b.rot:
            ax, deg = b.rot
            t = math.radians(deg)
            cs, sn = math.cos(t), math.sin(t)
            R = {"x": np.array([[1, 0, 0], [0, cs, -sn], [0, sn, cs]]),
                 "y": np.array([[cs, 0, sn], [0, 1, 0], [-sn, 0, cs]]),
                 "z": np.array([[cs, -sn, 0], [sn, cs, 0], [0, 0, 1]])}[ax]
        return R

    def _build_vox(self, path_glb, path_png):
        vs = float(self.voxel)
        CEL = 32
        luz = {"py": 0.05, "ny": -0.12, "px": -0.03, "nx": -0.03, "pz": -0.06, "nz": 0.0}
        celdas = {}  # (color, cara) -> índice
        piezas = []
        for part in self.parts:
            vox = {}
            for b in part.boxes:
                R = self._rot(b)
                hs = b.size / 2
                he = np.maximum(hs, vs * 0.5 + 1e-4)  # lo delgado queda de al menos 1 cubito
                r = min(max(float(b.bevel) * 1.6, float(he.min()) * self.redondeo), float(he.min()) * 0.95)
                esq = np.abs(R) @ he
                lo = np.floor((b.center - esq) / vs).astype(int)
                hi = np.ceil((b.center + esq) / vs).astype(int)
                lien = self._lienzos(b)
                bmin, bmax = np.full(3, 1e9), np.full(3, -1e9)
                for i in range(lo[0], hi[0] + 1):
                    for j in range(lo[1], hi[1] + 1):
                        for k in range(lo[2], hi[2] + 1):
                            p = (np.array([i, j, k], float) + 0.5) * vs
                            q = R.T @ (p - b.center)
                            d = np.abs(q) - (he - r)
                            dist = np.linalg.norm(np.maximum(d, 0)) + min(float(d.max()), 0.0)
                            if dist <= r + 1e-6:
                                vox[(i, j, k)] = (b, R, q, he, lien)
                                bmin = np.minimum(bmin, p - vs / 2)
                                bmax = np.maximum(bmax, p + vs / 2)
                b.vbounds = (bmin, bmax)
            V, N, UV, I, cols = [], [], [], [], []
            if part.cubos:
                self._cubos(part, celdas, luz, V, N, UV, I)
            for (i, j, k), (b, R, q, he, lien) in vox.items():
                for fn, (nn, u, v) in FACES.items():
                    if (i + nn[0], j + nn[1], k + nn[2]) in vox:
                        continue
                    nw = np.array(nn, float)
                    nl = R.T @ nw
                    a = int(np.argmax(np.abs(nl)))
                    fl = {(0, 1): "px", (0, -1): "nx", (1, 1): "py", (1, -1): "ny", (2, 1): "pz", (2, -1): "nz"}[(a, 1 if nl[a] > 0 else -1)]
                    _, ul, vl = FACES[fl]
                    ul, vl = np.array(ul, float), np.array(vl, float)
                    au, av = int(np.argmax(np.abs(ul))), int(np.argmax(np.abs(vl)))
                    c = lien[fl]
                    ss = (float(q @ ul) / he[au] + 1) / 2
                    tt = (float(q @ vl) / he[av] + 1) / 2
                    # color del cubito: miro 5x5 puntos de su cara; si un detalle (no el color base) cubre
                    # al menos 1/4, gana el detalle (así ojos, fosas y manchas chiquitas no desaparecen)
                    du, dv = vs / (2 * he[au]) / 2, vs / (2 * he[av]) / 2
                    cuenta = {}
                    for a_ in (-1, -0.5, 0, 0.5, 1):
                        for b_ in (-1, -0.5, 0, 0.5, 1):
                            cc = c.get((ss + a_ * du * 0.9) * c.w, (tt + b_ * dv * 0.9) * c.h)
                            cuenta[cc] = cuenta.get(cc, 0) + 1
                    col = max(cuenta, key=cuenta.get)
                    det = [(k_, n_) for k_, n_ in cuenta.items() if k_ != tuple(b.color)]
                    if det:
                        kd, nd = max(det, key=lambda x: x[1])
                        if nd >= 6:
                            col = kd
                    col = shade(col, luz[fn])
                    key = (col, fn)
                    if key not in celdas:
                        celdas[key] = len(celdas)
                    uu, vv = np.array(u, float), np.array(v, float)
                    cen = (np.array([i, j, k], float) + 0.5) * vs + nw * vs / 2
                    eu, ev = uu * vs / 2, vv * vs / 2
                    pts = (cen - eu - ev, cen + eu - ev, cen + eu + ev, cen - eu + ev)
                    base = len(V)
                    for pt, st in zip(pts, ((0, 0), (1, 0), (1, 1), (0, 1))):
                        V.append(pt - part.pivot)
                        N.append(nw)
                        UV.append((celdas[key], st))
                    if np.dot(np.cross(pts[1] - pts[0], pts[2] - pts[0]), nw) > 0:
                        I += [base, base + 1, base + 2, base, base + 2, base + 3]
                    else:
                        I += [base, base + 2, base + 1, base, base + 3, base + 2]
            piezas.append((part, V, N, UV, I))
        # atlas: una celdita con un stud por cada (color, cara)
        n = max(1, math.ceil(math.sqrt(len(celdas))))
        A = 1
        while A < n * CEL:
            A *= 2
        img = Image.new("RGB", (A, A), (255, 0, 255))
        for (col, fn), idx in celdas.items():
            img.paste(celda_stud(col, CEL), ((idx % n) * CEL, (idx // n) * CEL))
        out = []
        for part, V, N, UV, I in piezas:
            uv = []
            for idx, (s_, t_) in UV:
                x0, y0 = (idx % n) * CEL, (idx // n) * CEL
                uv.append(((x0 + 0.5 + s_ * (CEL - 1)) / A, (y0 + 0.5 + t_ * (CEL - 1)) / A))
            out.append((part, np.array(V, np.float32).reshape(-1, 3), np.array(N, np.float32).reshape(-1, 3),
                        np.array(uv, np.float32).reshape(-1, 2), np.array(I, np.uint32)))
        self.atlas = img
        self.atlas_px = A
        self._write_glb(path_glb, out, img)
        if path_png:
            img.save(path_png)
        return out

    def _cubos(self, part, celdas, luz, V, N, UV, I):
        """Cubitos puestos a mano: centro = origen + i*ex + j*ey + k*ez (en unidades de 'lado')."""
        lado, cub, origen, (ex, ey, ez) = part.cubos
        ex, ey, ez, origen = (np.array(x, float) for x in (ex, ey, ez, origen))
        for (i, j, k), col in cub.items():
            cen0 = origen + (i + 0.5) * lado * ex + (j + 0.5) * lado * ey + (k + 0.5) * lado * ez
            for fn, (nn, u, v) in FACES.items():
                nw = np.array(nn, float)
                # vecino en la rejilla (pasando la normal del mundo a la rejilla)
                d = (int(round(nw @ ex)), int(round(nw @ ey)), int(round(nw @ ez)))
                if (i + d[0], j + d[1], k + d[2]) in cub:
                    continue
                if k == 0 and d == (0, 0, -1):
                    continue  # pegado a la cara: no se ve
                key = (shade(col, luz[fn]), fn)
                if key not in celdas:
                    celdas[key] = len(celdas)
                uu, vv = np.array(u, float), np.array(v, float)
                cen = cen0 + nw * lado / 2
                eu, ev = uu * lado / 2, vv * lado / 2
                pts = (cen - eu - ev, cen + eu - ev, cen + eu + ev, cen - eu + ev)
                base = len(V)
                for pt, st in zip(pts, ((0, 0), (1, 0), (1, 1), (0, 1))):
                    V.append(pt - part.pivot)
                    N.append(nw)
                    UV.append((celdas[key], st))
                if np.dot(np.cross(pts[1] - pts[0], pts[2] - pts[0]), nw) > 0:
                    I += [base, base + 1, base + 2, base, base + 2, base + 3]
                else:
                    I += [base, base + 2, base + 1, base, base + 3, base + 2]

    def _bevel_box(self, b, fmap, pivot, V, N, UV, I, A):
        hs = b.size / 2
        bv = b.bevel
        R = np.eye(3)
        if b.rot:
            ax, deg = b.rot
            t = math.radians(deg)
            cs, sn = math.cos(t), math.sin(t)
            if ax == "x":
                R = np.array([[1, 0, 0], [0, cs, -sn], [0, sn, cs]])
            elif ax == "y":
                R = np.array([[cs, 0, sn], [0, 1, 0], [-sn, 0, cs]])
            else:
                R = np.array([[cs, -sn, 0], [sn, cs, 0], [0, 0, 1]])
        off = b.center - pivot

        def tr(p):
            return R @ p + off

        def wind(pts, n, base):
            cr = np.cross(pts[1] - pts[0], pts[2] - pts[0])
            if np.dot(cr, n) > 0:
                return [base, base + 1, base + 2, base, base + 2, base + 3]
            return [base, base + 2, base + 1, base, base + 3, base + 2]

        def uvof(fn, s, t):
            c, ox, oy = fmap[fn]
            return ((ox + s * c.w) / A, (oy + t * c.h) / A)

        # cara interior (inset) de cada lado: 4 esquinas en orden (s,t) = (0,0),(1,0),(1,1),(0,1)
        corners = {}
        for fn, (n, u, v) in FACES.items():
            n, u, v = np.array(n, float), np.array(u, float), np.array(v, float)
            au, av = int(np.argmax(np.abs(u))), int(np.argmax(np.abs(v)))
            an = int(np.argmax(np.abs(n)))
            cen = n * hs[an]
            eu = u * (hs[au] - bv)
            ev = v * (hs[av] - bv)
            pts = [cen - eu - ev, cen + eu - ev, cen + eu + ev, cen - eu + ev]
            st = [(0, 0), (1, 0), (1, 1), (0, 1)]
            if bv > 0:
                fs = bv / (2 * hs[au])
                ft = bv / (2 * hs[av])
                st = [(fs, ft), (1 - fs, ft), (1 - fs, 1 - ft), (fs, 1 - ft)]
            corners[fn] = (pts, st, R @ n)
            base = len(V)
            for p, (s, t) in zip(pts, st):
                V.append(tr(p))
                N.append(R @ n)
                UV.append(uvof(fn, s, t))
            I += wind(pts, n, base)
        self._studs3d(b, fmap, hs, R, tr, V, N, UV, I, uvof)
        if bv <= 0:
            return
        # tiras de bisel: entre caras vecinas, unir los vértices más cercanos
        names = list(FACES)
        done = set()
        for a in names:
            for c2 in names:
                if a == c2 or (c2, a) in done:
                    continue
                na, nb = np.array(FACES[a][0]), np.array(FACES[c2][0])
                if abs(np.dot(na, nb)) > 0.5:
                    continue
                done.add((a, c2))
                pa, sa, _ = corners[a]
                pb, sb, _ = corners[c2]
                # vértices de A en el borde hacia B: los dos con mayor proyección sobre nb
                ia = sorted(range(4), key=lambda k: -np.dot(pa[k], nb))[:2]
                ib = sorted(range(4), key=lambda k: -np.dot(pb[k], na))[:2]
                # emparejar por cercanía
                if np.linalg.norm(pa[ia[0]] - pb[ib[0]]) > np.linalg.norm(pa[ia[0]] - pb[ib[1]]):
                    ib = [ib[1], ib[0]]
                nrm = (na + nb) / np.linalg.norm(na + nb)
                quad = [pa[ia[0]], pa[ia[1]], pb[ib[1]], pb[ib[0]]]
                uvq = [uvof(a, *sa[ia[0]]), uvof(a, *sa[ia[1]]), uvof(a, *sa[ia[1]]), uvof(a, *sa[ia[0]])]
                base = len(V)
                for p, uv in zip(quad, uvq):
                    V.append(tr(p))
                    N.append(R @ nrm)
                    UV.append(uv)
                # orientar hacia afuera
                q = [tr(p) for p in quad]
                cr = np.cross(q[1] - q[0], q[2] - q[0])
                if np.dot(cr, R @ nrm) > 0:
                    I += [base, base + 1, base + 2, base, base + 2, base + 3]
                else:
                    I += [base, base + 2, base + 1, base, base + 3, base + 2]
        # triángulos de esquina
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    sgn = np.array([sx, sy, sz], float)
                    tri, uvs = [], []
                    for fn, ax in (("px" if sx > 0 else "nx", 0), ("py" if sy > 0 else "ny", 1), ("pz" if sz > 0 else "nz", 2)):
                        pts, st, _ = corners[fn]
                        k = max(range(4), key=lambda k: np.dot(pts[k], sgn))
                        tri.append(pts[k])
                        uvs.append(uvof(fn, *st[k]))
                    nrm = sgn / np.linalg.norm(sgn)
                    base = len(V)
                    uvc = uvs[0]
                    for p in tri:
                        V.append(tr(p))
                        N.append(R @ nrm)
                        UV.append(uvc)
                    q = [tr(p) for p in tri]
                    cr = np.cross(q[1] - q[0], q[2] - q[0])
                    if np.dot(cr, R @ nrm) > 0:
                        I += [base, base + 1, base + 2]
                    else:
                        I += [base, base + 2, base + 1]

    def _studs3d(self, b, fmap, hs, R, tr, V, N, UV, I, uvof):
        """Cada stud: un bloquecito con la tapa un poco más chica (parece biselado). 5 caras = 10 triángulos."""
        h = self.stud_alto
        for fn, (n, u, v) in FACES.items():
            if fn not in fmap or not getattr(fmap[fn][0], "studs", None):
                continue
            n, u, v = np.array(n, float), np.array(u, float), np.array(v, float)
            au, av, an = int(np.argmax(np.abs(u))), int(np.argmax(np.abs(v))), int(np.argmax(np.abs(n)))
            cen = n * hs[an]
            for (s0, t0, ws, wt) in fmap[fn][0].studs:
                p0 = cen + u * hs[au] * (2 * s0 - 1) + v * hs[av] * (2 * t0 - 1)
                a, bb = u * hs[au] * ws, v * hs[av] * wt  # medio ancho en u y v
                k = 0.78  # tapa más chica
                base = [p0 - a - bb, p0 + a - bb, p0 + a + bb, p0 - a + bb]
                top = [p0 + n * h + (q - p0) * k for q in base]
                uvc = uvof(fn, s0, t0)
                quads = [(top, n)]
                for i in range(4):
                    j = (i + 1) % 4
                    side = [base[i], base[j], top[j], top[i]]
                    mid = (base[i] + base[j]) / 2 - p0
                    sn = mid / (np.linalg.norm(mid) + 1e-9)
                    sn = sn + n * 0.35
                    quads.append((side, sn / np.linalg.norm(sn)))
                for pts, nrm in quads:
                    i0 = len(V)
                    for p in pts:
                        V.append(tr(p))
                        N.append(R @ nrm)
                        UV.append(uvc)
                    q = [tr(p) for p in pts]
                    cr = np.cross(q[1] - q[0], q[2] - q[0])
                    if np.dot(cr, R @ nrm) > 0:
                        I += [i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3]
                    else:
                        I += [i0, i0 + 2, i0 + 1, i0, i0 + 3, i0 + 2]

    # ------------------------------------------------------------ glb
    def _write_glb(self, path, meshes, img):
        import io
        bio = io.BytesIO()
        img.save(bio, "PNG")
        png = bio.getvalue()
        bin_ = bytearray()
        views, accs, gmeshes, nodes = [], [], [], []

        def add_view(data, target=None):
            while len(bin_) % 4:
                bin_.append(0)
            off = len(bin_)
            bin_.extend(data)
            v = {"buffer": 0, "byteOffset": off, "byteLength": len(data)}
            if target:
                v["target"] = target
            views.append(v)
            return len(views) - 1

        name_idx = {p.name: i for i, p in enumerate(self.parts)}
        for part, Vv, Nn, UVv, Ii in meshes:
            if len(Vv) == 0:
                gmeshes.append(None)
                continue
            vp = add_view(Vv.tobytes(), 34962)
            accs.append({"bufferView": vp, "componentType": 5126, "count": len(Vv), "type": "VEC3",
                         "min": Vv.min(0).tolist(), "max": Vv.max(0).tolist()})
            ap = len(accs) - 1
            vn = add_view(Nn.tobytes(), 34962)
            accs.append({"bufferView": vn, "componentType": 5126, "count": len(Nn), "type": "VEC3"})
            an = len(accs) - 1
            vt = add_view(UVv.tobytes(), 34962)
            accs.append({"bufferView": vt, "componentType": 5126, "count": len(UVv), "type": "VEC2"})
            at = len(accs) - 1
            vi = add_view(Ii.tobytes(), 34963)
            accs.append({"bufferView": vi, "componentType": 5125, "count": len(Ii), "type": "SCALAR"})
            ai = len(accs) - 1
            gmeshes.append({"name": part.name, "primitives": [{"attributes": {"POSITION": ap, "NORMAL": an, "TEXCOORD_0": at},
                                                               "indices": ai, "material": 0}]})
        img_view = add_view(png)
        mesh_list = []
        mesh_index = {}
        for i, m in enumerate(gmeshes):
            if m:
                mesh_index[i] = len(mesh_list)
                mesh_list.append(m)
        children = {i: [] for i in range(len(self.parts))}
        roots = []
        for i, p in enumerate(self.parts):
            par = p.parent
            local = p.pivot - (self.parts[name_idx[par]].pivot if par else 0)
            n = {"name": p.name, "translation": [float(x) for x in local]}
            if i in mesh_index:
                n["mesh"] = mesh_index[i]
            nodes.append(n)
            if par:
                children[name_idx[par]].append(i)
            else:
                roots.append(i)
        for i, ch in children.items():
            if ch:
                nodes[i]["children"] = ch
        gltf = {
            "asset": {"version": "2.0", "generator": "voxlib bubble-panic"},
            "scene": 0, "scenes": [{"name": self.name, "nodes": roots}],
            "nodes": nodes, "meshes": mesh_list, "accessors": accs, "bufferViews": views,
            "buffers": [{"byteLength": 0}],
            "materials": [{"name": self.name + "_mat", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0},
                                                                                 "metallicFactor": 0.0, "roughnessFactor": 0.85}}],
            "textures": [{"source": 0, "sampler": 0}],
            "samplers": [{"magFilter": 9728, "minFilter": 9728}],
            "images": [{"bufferView": img_view, "mimeType": "image/png"}],
        }
        while len(bin_) % 4:
            bin_.append(0)
        gltf["buffers"][0]["byteLength"] = len(bin_)
        js = json.dumps(gltf, separators=(",", ":")).encode()
        while len(js) % 4:
            js += b" "
        total = 12 + 8 + len(js) + 8 + len(bin_)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, total))
            f.write(struct.pack("<II", len(js), 0x4E4F534A))
            f.write(js)
            f.write(struct.pack("<II", len(bin_), 0x004E4942))
            f.write(bin_)

    def rig_info(self):
        """Datos para el juego: pivote de cada pieza (relativo al modelo) y su padre."""
        return {p.name: {"pivot": [round(float(x), 4) for x in p.pivot], "parent": p.parent} for p in self.parts}


# ---------------------------------------------------------------- voxeles (huevos)
class VoxelModel:
    """Malla de cubitos (solo caras visibles), cada cubito con su color. Una sola pieza."""

    def __init__(self, name):
        self.name = name
        self.vox = {}  # (i,j,k) -> color

    def build(self, path_glb, vs, origin, path_png=None, light=True):
        cols = sorted(set(self.vox.values()))
        # paleta: cada color en una celda de 4x4 px, con variantes de luz por cara
        variants = {"py": 0.10, "ny": -0.25, "px": -0.07, "nx": -0.07, "pz": -0.14, "nz": 0.0} if light else {k: 0 for k in FACES}
        cells = {}
        keys = [(c, fn) for c in cols for fn in FACES]
        n = math.ceil(math.sqrt(len(keys)))
        A = 4 * n
        A2 = 1
        while A2 < A:
            A2 *= 2
        img = Image.new("RGB", (A2, A2), (255, 0, 255))
        for idx, (c, fn) in enumerate(keys):
            x, y = (idx % n) * 4, (idx // n) * 4
            img.paste(Image.new("RGB", (4, 4), shade(c, variants[fn])), (x, y))
            cells[(c, fn)] = ((x + 2) / A2, (y + 2) / A2)
        big = img.resize((A2 * 8, A2 * 8), Image.NEAREST)
        V, N, UV, I = [], [], [], []
        for (i, j, k), c in self.vox.items():
            for fn, (nn, u, v) in FACES.items():
                nb = (i + nn[0], j + nn[1], k + nn[2])
                if nb in self.vox:
                    continue
                nn_, u_, v_ = np.array(nn, float), np.array(u, float), np.array(v, float)
                cen = (np.array([i, j, k], float) + 0.5) * vs + np.array(origin, float) + nn_ * vs / 2
                eu, ev = u_ * vs / 2, v_ * vs / 2
                base = len(V)
                q = (cen - eu - ev, cen + eu - ev, cen + eu + ev, cen - eu + ev)
                for p in q:
                    V.append(p)
                    N.append(nn_)
                    UV.append(cells[(c, fn)])
                if np.dot(np.cross(q[1] - q[0], q[2] - q[0]), nn_) > 0:
                    I += [base, base + 1, base + 2, base, base + 2, base + 3]
                else:
                    I += [base, base + 2, base + 1, base, base + 3, base + 2]
        m = Model(self.name)
        p = m.part(self.name, (0, 0, 0))
        m.parts = [p]
        out = [(p, np.array(V, np.float32), np.array(N, np.float32), np.array(UV, np.float32), np.array(I, np.uint32))]
        m._write_glb(path_glb, out, big)
        if path_png:
            big.save(path_png)
        return len(I) // 3
