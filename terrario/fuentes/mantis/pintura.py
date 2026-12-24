"""Hace juego/terrarios/mantis/estrellas.png: las estrellas y la luna autoadhesivas de la habitación de la mantis.

    python3 terrario/fuentes/mantis/pintura.py juego/terrarios/mantis

Por ahora se ven solo en el reflejo del río; van a ir también en el techo de la habitación.
Rojo = estrellas, verde = el resplandor alrededor, azul = la luna.
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

# medidas de la pecera, en unidades del juego (ver "interior" en arena_tatami.tscn)
ANCHO, FONDO = 48.0, 38.0
LADO = 2048
FINO = 2  # se dibuja más grande y se achica, para que los bordes queden suaves
LUNA = (-8.5, -8.0, 3.6)  # x, z y radio

azar = random.Random(7)
N = LADO * FINO


def pixel(x, z):
    return ((x / ANCHO + 0.5) * N, (z / FONDO + 0.5) * N)


def estrella(dibujo, x, z, radio, giro):
    puntos = []
    for i in range(10):
        r = radio if i % 2 == 0 else radio * 0.46
        a = giro + math.pi * i / 5
        puntos.append(pixel(x + r * math.cos(a), z + r * math.sin(a)))
    dibujo.polygon(puntos, fill=255)


def main(destino):
    estrellas = Image.new("L", (N, N))
    luna = Image.new("L", (N, N))
    d = ImageDraw.Draw(estrellas)
    puestas = [(LUNA[0], LUNA[1], LUNA[2] + 0.6)]
    # grandes, medianas, chicas y puntitos: cuántas, y entre qué radios
    for cuantas, chico, grande in ((16, 0.95, 1.25), (46, 0.5, 0.75), (110, 0.24, 0.38), (230, 0.07, 0.13)):
        faltan = cuantas
        while faltan:
            r = azar.uniform(chico, grande)
            x = azar.uniform(-ANCHO / 2 + r, ANCHO / 2 - r)
            z = azar.uniform(-FONDO / 2 + r, FONDO / 2 - r)
            if any(math.hypot(x - a, z - b) < r + c + 0.3 for a, b, c in puestas):
                continue
            puestas.append((x, z, r))
            estrella(d, x, z, r, azar.uniform(0, math.tau))
            faltan -= 1
    x, z, r = LUNA
    d = ImageDraw.Draw(luna)
    d.ellipse([pixel(x - r, z - r), pixel(x + r, z + r)], fill=255)
    d.ellipse([pixel(x - r + 1.9, z - r * 0.86 - 0.5), pixel(x + r * 0.86 + 1.4, z + r * 0.86 - 0.5)], fill=0)

    chicas = [i.resize((LADO, LADO), Image.LANCZOS) for i in (estrellas, luna)]
    junta = chicas[0].copy()
    junta.paste(255, mask=chicas[1])
    cuarto = junta.resize((LADO // 4, LADO // 4), Image.BILINEAR)
    cerca = cuarto.filter(ImageFilter.GaussianBlur(5))
    lejos = cuarto.filter(ImageFilter.GaussianBlur(18))
    halo = Image.blend(cerca, lejos, 0.5).point(lambda v: min(255, v * 2)).resize((LADO, LADO), Image.BICUBIC)
    Image.merge("RGB", (chicas[0], halo, chicas[1])).save(Path(destino) / "estrellas.png")


main(sys.argv[1])
