"""Objetos sueltos de bloques (comida para lanzar, etc.). Uso: python3 objetos.py <carpeta_salida>"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxlib import VoxelModel, shade  # noqa: E402

OUT = sys.argv[1] if len(sys.argv) > 1 else "salida"
os.makedirs(OUT, exist_ok=True)


def manzana():
    rng = random.Random(5)
    RED, STEM, LEAF = (232, 52, 52), (110, 70, 40), (90, 200, 70)
    vs, R = 0.2, 1.0
    v = VoxelModel("Manzana")
    n = 12
    for i in range(n):
        for j in range(n + 3):
            for k in range(n):
                x, y, z = (i + 0.5) * vs - R * 1.2, (j + 0.5) * vs - R * 1.2, (k + 0.5) * vs - R * 1.2
                if y < R * 1.15:
                    dip = 0.25 * math.exp(-((x * x + z * z) / 0.08)) if y > 0.5 else 0
                    if (x / 1.08) ** 2 + (y / 1.0) ** 2 + (z / 1.08) ** 2 <= 1 and not (y > 0.75 - dip and dip > 0.15):
                        c = RED if rng.random() > 0.2 else shade(RED, rng.choice((-0.06, 0.06)))
                        if x < -0.3 and y > 0.2 and z < -0.2:
                            c = shade(RED, 0.35)
                        v.vox[(i, j, k)] = c
    cx = n // 2
    for j in range(n - 1, n + 2):
        v.vox[(cx, j, cx)] = STEM
    for (a, b) in ((1, 0), (2, 0), (2, 1), (3, 1), (1, 1)):
        v.vox[(cx + a, n + b, cx)] = LEAF
    return v.build(os.path.join(OUT, "Manzana.glb"), vs, (-R * 1.2, -R * 1.2, -R * 1.2))


if __name__ == "__main__":
    print("manzana tris", manzana())
