"""
Convierte los <Animal>_rig.json de arte/animales en src/shared/Rigs.lua (lo que el juego usa para armar
y animar cada animal: piezas, pivotes, tamaños, la cara y las cajas de respaldo).

Uso: python3 tools/modelos/rigs_luau.py arte/animales src/shared/Rigs.lua
"""
import json
import os
import sys


def n(x):
    s = f"{x:.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def v3(a):
    return f"Vector3.new({n(a[0])}, {n(a[1])}, {n(a[2])})"


def main(carpeta, salida):
    animales = sorted(d for d in os.listdir(carpeta)
                      if os.path.isfile(os.path.join(carpeta, d, d + "_rig.json")))
    L = ["-- GENERADO por tools/modelos/rigs_luau.py desde arte/animales/*/<Animal>_rig.json. NO editar a mano.",
         "-- Cada animal: familia, alto, cara (ojos/boca por expresión), orden de piezas (padres primero) y",
         "-- por pieza: Pivote (giro), Padre, Centro y Tamano de la malla, y Cajas de respaldo (si no hay malla).",
         "-- Caja = { cx, cy, cz, sx, sy, sz, color (0xRRGGBB), eje de giro o nil, grados }",
         "--!strict", "", "local Rigs = {}", ""]
    for a in animales:
        r = json.load(open(os.path.join(carpeta, a, a + "_rig.json")))
        L.append(f"Rigs.{a} = {{")
        L.append(f'\tFamilia = "{r["familia"]}",')
        L.append(f"\tAlto = {n(r['alto'])},")
        c = r.get("cara")
        if c:
            vo = ", ".join(f'"{t}"' for t in c.get("variantes", {}).get("ojos", []))
            vb = ", ".join(f'"{t}"' for t in c.get("variantes", {}).get("boca", []))
            bd = f'"{c["defecto"]["boca"]}"' if c["defecto"].get("boca") else "nil"
            L.append(f'\tCara = {{ Pieza = "{c["pieza"]}", Ojos = "{c["defecto"]["ojos"]}", Boca = {bd}, '
                     f"VariantesOjos = {{ {vo} }}, VariantesBoca = {{ {vb} }} }},")
        L.append("\tOrden = { " + ", ".join(f'"{p}"' for p in r["orden"]) + " },")
        L.append("\tPiezas = {")
        for nombre in r["orden"]:
            p = r["piezas"][nombre]
            padre = f'"{p["parent"]}"' if p["parent"] else "nil"
            cajas = []
            for b in p["cajas"]:
                col = "0x%02X%02X%02X" % tuple(int(x) for x in b["col"][:3])
                rot = f'"{b["r"][0]}", {n(b["r"][1])}' if b.get("r") else "nil, 0"
                cajas.append("{ " + ", ".join(n(x) for x in b["c"]) + ", " + ", ".join(n(x) for x in b["t"]) +
                             f", {col}, {rot} }}")
            L.append(f"\t\t{nombre} = {{")
            L.append(f"\t\t\tPivote = {v3(p['pivot'])}, Padre = {padre},")
            L.append(f"\t\t\tCentro = {v3(p['centro'])}, Tamano = {v3(p['tamano'])},")
            L.append("\t\t\tCajas = {")
            for cj in cajas:
                L.append(f"\t\t\t\t{cj},")
            L.append("\t\t\t},")
            L.append("\t\t},")
        L.append("\t},")
        L.append("}")
        L.append("")
    L.append("return Rigs")
    with open(salida, "w") as f:
        f.write("\n".join(L) + "\n")
    print(len(animales), "animales ->", salida, os.path.getsize(salida) // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
