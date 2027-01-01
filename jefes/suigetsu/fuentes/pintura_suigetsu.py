"""Las pinturas de los dos peces, hechas con números: escamas, aletas y el abanico. Todas devuelven [alto, ancho, 3] de 0 a 255,
con la fila 0 abajo, como las quiere Blender."""
import math, random
import numpy as np
from PIL import Image, ImageDraw
TAM = 2048
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
osc = lambda h, k: tuple(int(int(h[i:i + 2], 16) * k) for i in (0, 2, 4))

# lomo, lomo bajo, costado, costado claro, panza, escama suelta; y el borde de las escamas
PIEL = dict(getsu=('a9bfe2', 'cfdcf0', 'eef3fb', 'ffffff', 'dfe7f4', '7fb0e6'), sui=('07070b', '101016', '1a1a22', '25252f', 'b9ab86', 'fff8e2'))
# raíz, tela, tela clara, puntas, filo
ALETA = dict(getsu=('9fb2d6', 'e6ecf7', 'f6f9ff', '86b4e6', 'ffffff'), sui=('07070b', '14141b', '2a2a33', 'ead9ae', 'fff8e2'))
# colores lisos: cada uno es un cuadradito de la textura "piel"
LISOS = {
    'oro': 'e0a92e', 'varilla': 'd9a441', 'hueso': 'f6efdc', 'negro': '0b0a10', 'luz': 'ffffff', 'rojo': 'ff2a1c', 'rojo_oscuro': 'b30f12',
    'perla': 'f8f4ea', 'tinta': '0a0a10', 'celeste': '7fd0ff'}
DE_CADA_UNO = dict(getsu={'ojo': '1c2c62', 'pupila': 'c8f0ff', 'gota': '0a0a10'}, sui={'ojo': 'ffe9a8', 'pupila': '0a0d20', 'gota': 'ffffff'})
ESCAMAS = (34, 36)          # a lo largo y alrededor
CUERPO = (.34, 1.)          # qué franja de la textura ocupa (el resto: la cabeza y los lisos)
CABEZA = (.17, .33)
CUADRO = 1 / 16


def tono(b, p): return p[0] if b > .86 else p[1] if b > .55 else p[2] if b > .05 else p[3] if b > -.6 else p[4]


def lisos(pez):
    d = dict(LISOS); d.update(DE_CADA_UNO[pez]); p, a = PIEL[pez], ALETA[pez]
    d.update(placa=p[2], ceja=p[0], labio=p[1], lagrima=p[5], filo=a[4], punta=a[3]); return d


def lugar(pez, color):
    i = list(lisos(pez)).index(color); return ((i % 16 + .5) * CUADRO, (i // 16 + .5) * CUADRO)


def piel(pez):
    p = PIEL[pez]; W, H = TAM, int(TAM * (CUERPO[1] - CUERPO[0])); nx, ny = ESCAMAS; a, b = W / nx, H / ny
    im = Image.new('RGB', (W, H), '#' + p[2]); d = ImageDraw.Draw(im); blanco = pez == 'getsu'
    for i in range(nx):
        for j in range(-1, ny + 1):
            x = i * a; y = (j + (i % 2) * .5) * b; v = 1 - y / H; s = math.sin(2 * math.pi * v); h = tono(s + .05 * math.sin(i * 2.1 + j % ny), p)
            if (i * 7 + (j % ny) * 5) % 9 == 0 and s > -.3: h = p[5]
            d.ellipse((x - a * .2, y - b * .62, x + a * 1.15, y + b * .62), fill=osc(h, .72) if blanco else osc('8d8d9c', .9)); d.ellipse((x - a * .06, y - b * .57, x + a * 1.45, y + b * .57), fill=osc(h, 1))
            if h != p[5] and -.5 < s < .6: d.ellipse((x + a * .02, y - b * .30, x + a * .22, y + b * .30), fill='#ffffff')
    T = np.zeros((TAM, TAM, 3)); T[TAM - H:] = np.asarray(im)[::-1]
    y0, y1 = [int(TAM * k) for k in CABEZA]
    for y in range(y0, y1): T[y] = rgb(tono(math.sin(2 * math.pi * (y - y0) / (y1 - y0)), p))
    k = int(TAM * CUADRO)
    for i, h in enumerate(lisos(pez).values()): T[(i // 16) * k:(i // 16 + 1) * k, (i % 16) * k:(i % 16 + 1) * k] = rgb(h)
    return T


def aleta(c, rayos, W, H):
    """una tira: de izquierda a derecha, los rayos; de abajo arriba, de la raíz a la punta"""
    u = np.linspace(0, 1, W)[None]; v = np.linspace(0, 1, H)[:, None]; d = np.abs((u * rayos) % 1 - .5) * 2; k = np.floor(u * rayos); az = (np.sin(k * 12.9898) * 43758.5) % 1
    im = np.broadcast_to(rgb(c[1]), (H, W, 3)).copy()
    def pon(m, q): im[np.broadcast_to(m, (H, W))] = rgb(q)
    pon(v < .16 + .22 * d + .1 * az, c[0]); pon((v > .38 + .2 * az) & (d < .5), c[2]); pon(v > .80 - .22 * (1 - d) + .08 * az, c[3]); pon(v > .965, c[4])
    pon((d > .90 - .04 * v) & (v < .965), c[3]); pon((d > .95 - .03 * v) & (v < .6), c[0]); pon((np.abs(v - .60 - .05 * np.sin(u * 40)) < .006) & (d < .9), c[3])
    return im


def tira(pez, n, rayos, total, otra=False):
    """otra: la segunda capa de velos, con los colores corridos para que se distinga de la primera"""
    c = ALETA[pez]; return aleta((c[3], c[0], c[1], c[3], c[4]) if otra else c, rayos, TAM, TAM // total)


def abanico(pliegues, dorado=.56):
    """el disco entero, de frente: noche con luna, nubes y estrellas"""
    c = ALETA['sui']; K = TAM; im = Image.new('RGB', (K, K), '#' + c[1]); d = ImageDraw.Draw(im); m = K / 2; ci = lambda x, y, q, h: d.ellipse((m + (x - q) * m, m - (y + q) * m, m + (x + q) * m, m - (y - q) * m), fill='#' + h)
    ci(0, 0, .60, c[0]); ci(-.42, .46, .37, c[2]); ci(-.42, .46, .31, c[3]); ci(-.40, .47, .27, c[4]); random.seed(5)
    for _ in range(70):
        a = random.uniform(0, 6.28); q = random.uniform(.35, .86); x, y = q * math.cos(a), q * math.sin(a)
        if (x + .42) ** 2 + (y - .46) ** 2 > .17: ci(x, y, random.choice((.006, .009, .014)), c[4])
    def nube(x, y, w, h):
        for k, col in ((1.12, c[3]), (.92, c[2])):
            for t in np.linspace(0, 1, 7): ci(x + (t - .5) * w, y + .03 * math.sin(t * 9), h * (.45 + .55 * math.sin(math.pi * t)) * k, col)
        for t in np.linspace(.15, .85, 4): ci(x + (t - .5) * w, y + .02, h * .42, c[1])
    for n in ((-.62, .20, .46, .075), (-.18, .72, .42, .065), (-.62, -.28, .44, .08), (.40, .66, .46, .075), (-.30, -.62, .5, .07), (.62, .10, .44, .075), (.48, -.46, .46, .07)): nube(*n)
    o = np.asarray(im, float)[::-1].copy(); y, x = np.mgrid[0:K, 0:K]; x = (x + .5 - m) / m; y = (y + .5 - m) / m; r = np.hypot(x, y); f = (np.degrees(np.arctan2(y, x)) / 360 * pliegues + 1000) % 1
    o[f < .5] *= .80; o[((np.abs(f - .5) < .025) | (f < .025) | (f > .975)) & (r > .12)] = rgb(c[0]); o[r > .90] = rgb(c[3]); o[r > .94] = rgb(c[0]); o[r > .955] = rgb(c[4])
    # los cuadraditos de las varillas y del filo van en las esquinas, que el disco no usa
    o[:80, :80] = rgb(LISOS['varilla']); o[:80, -80:] = rgb(c[4]); return o
