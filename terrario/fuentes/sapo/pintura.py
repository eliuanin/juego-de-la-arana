"""Pinta las texturas del jardin del sapo y el mapa de su piso. Uso: python pintura.py juego/terrarios/sapo
Usa las herramientas de escorpion/pintura.py: colores planos con borde duro y trazos de tinta."""
import os, sys, numpy as np
from math import pi, cos, sin
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
import pintura as P
from pintura import S, ruido, hexa, tonos, trazo, guardar
P.out = out = sys.argv[1]; P.rng = rng = np.random.default_rng(64)
TINTA = '#171a1c'


def piedra(w=1024*S):
    """costado de roca de jardin: gris frio, vetas que bajan, chorreaduras de musgo y grietas"""
    n = ruido(w, w, 46*S, 120*S)*.7+ruido(w, w, 16*S, 30*S)*.3
    im = Image.fromarray(tonos(n, [.38, .56, .70], ['#5c666b', '#737d7e', '#89928d', '#a0a79c'])); d = ImageDraw.Draw(im)
    m = ruido(w, w, 40*S, 90*S); a = np.array(im); a[m > .74] = hexa('#66793f'); a[(m > .725) & (m <= .74)] = hexa('#3f5130'); im = Image.fromarray(a); d = ImageDraw.Draw(im)
    for _ in range(17):
        x, y = rng.uniform(0, w, 2); q = [(x, y)]
        for _ in range(int(rng.integers(4, 8))): x += rng.uniform(-34, 34)*S; y += rng.uniform(16, 52)*S; q.append((x, y))
        trazo(d, q, rng.uniform(5, 11)*S, hexa(TINTA), w); trazo(d, np.array(q)+[7*S, 2*S], 3.5*S, hexa('#b9beb0'), w)
    for _ in range(70):
        x, y = rng.uniform(0, w, 2); r = rng.uniform(2, 5)*S; d.ellipse([x-r, y-r, x+r, y+r*.8], fill=hexa(rng.choice(['#4a5357', '#b0b6aa'])))
    guardar(im, 'piedra')


def musgo(w=1024*S):
    """alfombra de musgo vista de arriba: almohadones con filo claro y puntitas"""
    n = ruido(w, w, 52*S, 52*S)*.62+ruido(w, w, 15*S, 15*S)*.38
    im = Image.fromarray(tonos(n, [.36, .52, .68], ['#3d5a2b', '#54753a', '#6b8c44', '#87a552'])); d = ImageDraw.Draw(im)
    for _ in range(420):
        x, y = rng.uniform(0, w, 2); k = rng.uniform(.7, 1.3)*S; c = hexa(rng.choice(['#2f4824', '#9dba62'], p=[.6, .4]))
        for g in (-2.2, -1.57, -.9): trazo(d, [(x, y), (x+cos(g)*8*k, y+sin(g)*8*k), (x+cos(g)*17*k, y+sin(g)*17*k)], 5*k, c)
    guardar(im, 'musgo')


def hojas(nombre, tono, puntas, largo, ancho, w=512*S, cuantas=620):
    """follaje: hojas encimadas de oscuro a claro. Se tine con el color del material"""
    im = Image.new('RGB', (w, w), hexa(tono[0])); d = ImageDraw.Draw(im)
    for i in range(cuantas):
        x, y = rng.uniform(0, w, 2); c = hexa(tono[1+min(2, int(i/cuantas*3))]); g0 = rng.uniform(0, 6.28)
        for ox in (-w, 0, w):
            for oy in (-w, 0, w):
                if -60*S < x+ox < w+60*S and -60*S < y+oy < w+60*S:
                    for g in np.linspace(-puntas[1], puntas[1], puntas[0])+g0:
                        L = largo*S*(1-.35*abs(g-g0)/max(puntas[1], .1)); trazo(d, [(x+ox, y+oy), (x+ox+cos(g)*L*.5, y+oy+sin(g)*L*.5), (x+ox+cos(g)*L, y+oy+sin(g)*L)], ancho*S, c)
    guardar(im, nombre)


def bambu(w=256*S, h=512*S):
    """una cana entre dos nudos: v a lo largo"""
    u = np.arange(w)/w; a = np.zeros((h, w, 3), 'uint8'); a[:] = tonos(np.abs((u+.1) % 1-.5)[None]+(ruido(w, h, 6*S, 90*S)-.5)*.2, [.14, .34], ['#b5bd62', '#8fa348', '#657d37'])
    im = Image.fromarray(a); d = ImageDraw.Draw(im); d.rectangle([0, 0, w, 13*S], fill=hexa(TINTA)); d.rectangle([0, 13*S, w, 34*S], fill=hexa('#d8d596')); d.rectangle([0, h-22*S, w, h], fill=hexa('#4c5f2c'))
    for _ in range(16): x, y = rng.uniform(0, w), rng.uniform(40*S, h-160*S); trazo(d, [(x, y), (x, y+60*S), (x, y+rng.uniform(80, 150)*S)], 3*S, hexa('#4c5f2c'))
    guardar(im, 'bambu')


# ---- el mapa del piso, visto de arriba: 96 x 64 unidades. Lo lee piso_jardin.gdshader
K = 12                                  # puntos por unidad
X, Z = 48., 32.
ARROYO = [(43.4, -27.4), (41.2, -23.4), (39.0, -20.0), (36.6, -16.2), (33.4, -12.6), (31.4, -8.6), (28.6, -5.0), (26, -1.5)]
ISLAS = [(-20, -16, 5.2), (-14.8, -18.6, 4.6), (24.5, 13.5, 5.3), (19.6, 15.4, 4.6)]     # musgo al pie de cada penon
# sombra de contacto: x, z, radio
APOYAN = [(-8.4, 24, 1.2), (8.4, 24, 1.2)]+[(x, z, 1.0) for x, z in ((-15, 22.5), (15, 22.5), (-42, 1), (42, 2), (-12, -27), (12, -27), (-31, 24), (31, 24))]+[(-20, -16, 2.9), (-14.8, -18.6, 2.6), (24.5, 13.5, 2.9), (19.6, 15.4, 2.4), (39.5, 23.5, 1.0), (-40.5, 18.5, 1.0)]


def mapa():
    gx, gz = np.meshgrid((np.arange(int(2*X*K))+.5)/K-X, (np.arange(int(2*Z*K))+.5)/K-Z); W, H = gx.shape[1], gx.shape[0]
    n = (ruido(W, H, 44, 44)-.5)*2; n2 = (ruido(W, H, 9, 9)-.5)*2
    d = np.hypot((gx-24)/1.08, gz-2)-7.0-2.6*n                                          # el estanque
    pts = np.array(ARROYO); t = np.linspace(0, len(pts)-1, 260); c = np.c_[np.interp(t, range(len(pts)), pts[:, 0]), np.interp(t, range(len(pts)), pts[:, 1])]
    c = gaussian_filter(c, (14, 0), mode='nearest'); da = np.min(np.stack([np.hypot(gx-x, gz-z) for x, z in c[::3]]), 0)-1.25-.35*n
    agua = np.minimum(d, da) < 0
    q = np.maximum(np.abs(gx+3)-31, np.abs(gz-1)-15.5); q = np.where((np.abs(gx+3) > 22) & (np.abs(gz-1) > 6.5), np.hypot(np.maximum(np.abs(gx+3)-22, 0), np.maximum(np.abs(gz-1)-6.5, 0))-9, q)
    grava = q+3.2*n+.4*n2
    for x, z, r in ISLAS: grava = np.maximum(grava, r-np.hypot(gx-x, gz-z)+.6*n)
    camino = np.maximum(np.abs(gx+.6*np.sin(gz*.5))-3.3+.6*n, 12-gz)                      # del torii al patio
    grava = np.minimum(grava, camino); grava = np.maximum(grava, 2.0-np.minimum(d, da)) < 0
    sdf = lambda m: (distance_transform_edt(~m)-distance_transform_edt(m))/K
    sombra = np.zeros_like(gx)
    for x, z, r in APOYAN: sombra = np.maximum(sombra, np.clip(1-(np.hypot(gx-x, gz-z)-r)/1.7, 0, 1))
    for s in ((-48, 32, 9.19), (48, 32, 8.49), (-48, -32, 10.6), (48, -32, 9.54)):
        sombra = np.maximum(sombra, np.clip(1-((X-np.abs(gx))+(Z-np.abs(gz))-s[2])/2**.5/1.7, 0, 1)*(np.sign(gx) == np.sign(s[0]))*(np.sign(gz) == np.sign(s[1])))
    f = lambda v: np.clip(127.5+gaussian_filter(v, 2.)*127.5/4, 0, 255)
    Image.fromarray(np.stack([f(sdf(agua)), f(sdf(grava)), gaussian_filter(sombra, 3)*255], -1).astype('uint8')).save(f'{out}/piso.png')


if __name__ == '__main__':
    piedra(); musgo(); bambu(); mapa()
    hojas('hojas', ['#6a6a6a', '#8f8f8f', '#bdbdbd', '#f4f4f4'], (5, 1.7), 25, 9)
    hojas('agujas', ['#5c5c5c', '#868686', '#b4b4b4', '#f0f0f0'], (7, 1.1), 30, 4)
