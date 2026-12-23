"""Genera escorpion/escorpion_chasquido_1.wav: dos clacs secos de pinza (quitina contra quitina). Sin dependencias."""
import math, random, struct, wave

TASA = 44100
random.seed(4)


def clac(t0, tono, fuerza):
    """Un golpe corto: ruido filtrado con un tono que cae rápido."""
    largo = int(0.06 * TASA)
    previo = 0.0
    salida = []
    for i in range(largo):
        t = i / TASA
        caida = math.exp(-t * 90.0)
        ruido = random.uniform(-1, 1)
        previo = previo * 0.55 + ruido * 0.45  # un poco más opaco
        salida.append((previo * 0.7 + 0.5 * math.sin(2 * math.pi * tono * t)) * caida * fuerza)
    return int(t0 * TASA), salida


muestras = [0.0] * int(0.32 * TASA)
for t0, tono, f in [(0.0, 1900, 0.9), (0.13, 2300, 0.75)]:
    desde, sonido = clac(t0, tono, f)
    for i, v in enumerate(sonido):
        muestras[desde + i] += v

with wave.open("escorpion/escorpion_chasquido_1.wav", "w") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(TASA)
    w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 30000)) for v in muestras))
