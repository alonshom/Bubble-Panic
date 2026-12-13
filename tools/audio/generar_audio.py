"""Genera la música y los efectos de sonido de Bubble Panic (sintetizados, 100% originales).

Uso:  python3 tools/audio/generar_audio.py arte/audio
Sale: musica_pompas.ogg (144 BPM, 16 compases, en bucle perfecto) y 12 efectos .ogg.
Sube los .ogg con el Asset Manager de Studio y pega los IDs en Config.Sonidos.
"""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(144)


def t_(dur):
    return np.arange(int(SR * dur)) / SR


def nota(n):
    """Número MIDI -> Hz"""
    return 440.0 * 2 ** ((n - 69) / 12)


def cuadrada(f, dur, duty=0.5):
    t = t_(dur)
    return np.where((t * f) % 1 < duty, 1.0, -1.0)


def triangulo(f, dur):
    t = t_(dur)
    return 2 * np.abs(2 * ((t * f) % 1) - 1) - 1


def seno(f, dur):
    return np.sin(2 * np.pi * f * t_(dur))


def env(x, a=0.005, d=0.08, s=0.6, r=0.05):
    n = len(x)
    e = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n)
    e[:na] = np.linspace(0, 1, na) if na else e[:na]
    if na + nd < n:
        e[na:na + nd] = np.linspace(1, s, nd)
    if nr and nr < n:
        e[-nr:] *= np.linspace(1, 0, nr)
    return x * e


def ruido(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def pasa_bajos(x, k=0.15):
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += k * (v - acc)
        y[i] = acc
    return y


def mezclar(dest, src, inicio):
    i = int(inicio * SR)
    j = min(len(dest), i + len(src))
    if i < len(dest):
        dest[i:j] += src[: j - i]


def guardar(nombre, x, carpeta):
    x = x / max(1e-9, np.max(np.abs(x))) * 0.89
    pcm = (x * 32767).astype(np.int16)
    wav = os.path.join(carpeta, nombre + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    ogg = os.path.join(carpeta, nombre + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
    os.remove(wav)
    print("ok", ogg)


# ───────────────────────────── música

def musica():
    bpm = 144
    beat = 60 / bpm
    compases = 16
    total = compases * 4 * beat
    out = np.zeros(int(SR * total))
    # progresión alegre: C - G - Am - F (dos veces) y luego F - G - C - C
    acordes = [[60, 64, 67], [55, 59, 62], [57, 60, 64], [53, 57, 60]] * 3 + [[53, 57, 60], [55, 59, 62], [60, 64, 67], [60, 64, 67]]
    escala = [72, 74, 76, 79, 81, 84]  # pentatónica de Do (arriba)
    # motivo de 2 compases que se repite con variaciones (melodía propia)
    motivo = [0, None, 2, 3, None, 2, 1, None, 0, 2, None, 4, 3, None, 2, None]
    for c in range(compases):
        ac = acordes[c]
        base = c * 4 * beat
        # bajo: corcheas en la fundamental y la quinta
        for k in range(8):
            n = ac[0] - 24 + (7 if k % 4 == 2 else 0)
            mezclar(out, env(triangulo(nota(n), beat / 2 * 0.95), d=0.05, s=0.7, r=0.02) * 0.45, base + k * beat / 2)
        # acordes en contratiempo (arpegio corto)
        for k in range(4):
            for j, n in enumerate(ac):
                mezclar(out, env(cuadrada(nota(n), beat * 0.22, 0.25), d=0.06, s=0.3, r=0.03) * 0.07, base + k * beat + beat / 2 + j * 0.012)
        # melodía: semicorcheas del motivo, transpuesta según el acorde
        trans = {60: 0, 55: -1, 57: 1, 53: -2}[ac[0]]
        for k in range(8):
            paso = motivo[(c % 2) * 8 + k]
            if paso is None:
                continue
            idx = min(max(paso + trans, 0), len(escala) - 1)
            if c >= 12 and k in (0, 4):
                idx = min(idx + 1, len(escala) - 1)
            n = escala[idx]
            mezclar(out, env(cuadrada(nota(n), beat / 2 * 0.9, 0.5), d=0.08, s=0.5, r=0.03) * 0.16, base + k * beat / 2)
        # batería
        for k in range(4):
            kick = seno(1, beat * 0.3)
            tt = t_(beat * 0.3)
            kick = np.sin(2 * np.pi * (50 + 120 * np.exp(-tt * 30)) * tt) * np.exp(-tt * 14)
            mezclar(out, kick * 0.8, base + k * beat)
            if k in (1, 3):
                sn = pasa_bajos(ruido(0.15), 0.5) * np.exp(-t_(0.15) * 25)
                mezclar(out, sn * 0.35, base + k * beat)
            for h in (0, 0.5):
                hh = ruido(0.04) * np.exp(-t_(0.04) * 90)
                hh = hh - pasa_bajos(hh, 0.3)
                mezclar(out, hh * 0.22, base + (k + h) * beat)
    # dura exactamente 16 compases: al repetirse queda en bucle sin cortes
    return out


# ───────────────────────────── efectos

def sfx():
    s = {}
    tt = t_(0.18)
    s["pop"] = np.sin(2 * np.pi * (900 * np.exp(-tt * 18) + 200) * tt) * np.exp(-tt * 22) + pasa_bajos(ruido(0.18), 0.6) * np.exp(-tt * 40) * 0.6
    tt = t_(0.7)
    w = pasa_bajos(ruido(0.7), 0.08) * np.sin(np.pi * tt / 0.7) + 0.25 * np.sin(2 * np.pi * (500 + 900 * tt) * tt) * np.sin(np.pi * tt / 0.7)
    s["soplar"] = w
    m = np.zeros(int(SR * 0.3))
    mezclar(m, env(cuadrada(nota(83), 0.08), d=0.05, s=0.5, r=0.02), 0)
    mezclar(m, env(cuadrada(nota(88), 0.2), d=0.1, s=0.4, r=0.1), 0.07)
    s["moneda"] = m
    n = np.zeros(int(SR * 1.0))
    for i, k in enumerate([60, 64, 67, 72, 76, 79, 84]):
        mezclar(n, env(cuadrada(nota(k), 0.18, 0.25), d=0.1, s=0.5, r=0.05) * 0.6, i * 0.07)
    mezclar(n, env(triangulo(nota(84), 0.5), d=0.3, s=0.4, r=0.2) * 0.6, 0.5)
    s["nivel"] = n
    p = np.zeros(int(SR * 0.8))
    for k in [72, 76, 79, 84]:
        mezclar(p, env(cuadrada(nota(k), 0.6, 0.5), d=0.3, s=0.3, r=0.25) * 0.4, 0)
    for i in range(10):
        mezclar(p, env(seno(nota(96 + (i % 3) * 2), 0.06), d=0.04, s=0.2, r=0.02) * 0.3, 0.1 + i * 0.05)
    s["perfecto"] = p
    s["letra"] = env(cuadrada(nota(91), 0.045, 0.25), d=0.03, s=0.3, r=0.01)
    f = np.zeros(int(SR * 1.2))
    for i, (k, d) in enumerate([(67, 0.12), (72, 0.12), (76, 0.12), (79, 0.6)]):
        mezclar(f, env(cuadrada(nota(k), d, 0.5), d=0.08, s=0.6, r=0.05) * 0.5, i * 0.13)
        mezclar(f, env(triangulo(nota(k - 12), d), d=0.08, s=0.6, r=0.05) * 0.5, i * 0.13)
    s["nuevo"] = f
    c = np.zeros(int(SR * 0.5))
    mezclar(c, env(cuadrada(nota(88), 0.06), d=0.04, s=0.5, r=0.02), 0)
    mezclar(c, env(cuadrada(nota(93), 0.25), d=0.15, s=0.4, r=0.1), 0.06)
    mezclar(c, pasa_bajos(ruido(0.3), 0.7) * np.exp(-t_(0.3) * 12) * 0.4, 0.06)
    s["compra"] = c
    v = np.zeros(int(SR * 0.35))
    mezclar(v, env(cuadrada(nota(84), 0.1), d=0.06, s=0.5, r=0.02), 0)
    mezclar(v, env(cuadrada(nota(79), 0.2), d=0.1, s=0.4, r=0.08), 0.09)
    s["venta"] = v
    tt = t_(0.05)
    s["boton"] = np.sin(2 * np.pi * 1200 * tt) * np.exp(-tt * 80)
    e = np.zeros(int(SR * 0.4))
    mezclar(e, env(cuadrada(nota(50), 0.14, 0.4), d=0.1, s=0.5, r=0.03), 0)
    mezclar(e, env(cuadrada(nota(45), 0.2, 0.4), d=0.1, s=0.5, r=0.08), 0.15)
    s["error"] = e
    tt = t_(0.35)
    s["susto"] = np.sign(np.sin(2 * np.pi * (300 + 1400 * tt / 0.35) * tt)) * np.exp(-tt * 6) * 0.5
    return s


def main():
    carpeta = sys.argv[1] if len(sys.argv) > 1 else "arte/audio"
    os.makedirs(carpeta, exist_ok=True)
    guardar("musica_pompas", musica(), carpeta)
    for nombre, x in sfx().items():
        guardar(nombre, x, carpeta)


if __name__ == "__main__":
    main()
