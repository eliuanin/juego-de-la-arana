"""Pinta las texturas del terrario de Kiyohime. Uso: python pintura.py juego/terrarios/serpiente
Usa las herramientas de escorpion/pintura.py: colores planos con borde duro y trazos de tinta."""
import os, sys, numpy as np
from math import pi, cos, sin
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
import pintura as P
from pintura import S, ruido, hexa, tonos, trazo, guardar
P.out = sys.argv[1]; P.rng = rng = np.random.default_rng(61)
TINTA = '#12131c'


def basalto(w=1024*S, h=1024*S):
    """el costado de las columnas: vetas verticales, poros y alguna fractura acostada"""
    im = Image.fromarray(tonos(ruido(w, h, 26*S, 190*S)*.75+ruido(w, h, 12*S, 14*S)*.25, [.36, .58, .70], ['#3a3c49', '#484b5a', '#565a6b', '#666b7d'])); d = ImageDraw.Draw(im)
    for _ in range(26):
        x, y = rng.uniform(0, w), rng.uniform(0, h*.8); trazo(d, [(x, y), (x+rng.uniform(-9, 9)*S, y+60*S), (x+rng.uniform(-9, 9)*S, y+rng.uniform(110, 230)*S)], rng.uniform(3, 6)*S, hexa(TINTA), w)
    for _ in range(16):
        x, y, L = rng.uniform(0, w), rng.uniform(20*S, h-20*S), rng.uniform(80, 230)*S; trazo(d, [(x, y), (x+L*.5, y+rng.uniform(-8, 8)*S), (x+L, y+rng.uniform(-10, 10)*S)], 6*S, hexa(TINTA), w); trazo(d, [(x+8*S, y+7*S), (x+L*.5, y+9*S), (x+L*.9, y+8*S)], 3*S, hexa('#7f859a'), w)
    for _ in range(150):
        x, y, r = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(2, 6)*S; d.ellipse([x-r, y-r*1.4, x+r, y+r*1.4], fill=hexa('#23242f'))
    guardar(im, 'basalto')


def basalto_arriba(w=512*S, h=512*S):
    """la tapa de las columnas, mas clara: con ceniza y poros"""
    im = Image.fromarray(tonos(ruido(w, h, 34*S, 30*S)*.7+ruido(w, h, 7*S, 7*S)*.3, [.36, .60], ['#5c6071', '#6e7386', '#838899'])); d = ImageDraw.Draw(im)
    for _ in range(90): x, y, r = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(2, 6)*S; d.ellipse([x-r, y-r, x+r, y+r], fill=hexa('#3b3e4c'))
    guardar(im, 'basalto_arriba')


def muda(w=512*S, h=512*S):
    """la piel que dejo: papel viejo con el dibujo de las escamas"""
    im = Image.fromarray(tonos(ruido(w, h, 60*S, 40*S), [.40, .62], ['#b9ae9b', '#d2c8b4', '#e6dfcd'])); d = ImageDraw.Draw(im); n = 16; a = w/n
    for i in range(n+1):
        for j in range(2*n+1):
            x, y = (i+.5*(j % 2))*a, j*a/2; r = a*.46
            d.line([(x-r, y), (x, y+r), (x+r, y)], fill=hexa('#8d8271'), width=3*S, joint='curve')
    guardar(im, 'muda')


def madera(w=1024*S, h=512*S):
    """la viga quemada del campanario: laca vieja que se descascara hasta el carbon; u a lo largo"""
    n = ruido(w, h, 90*S, 16*S); im = Image.fromarray(tonos(n, [.38, .62], ['#2a1c20', '#43282a', '#5a3433'])); d = ImageDraw.Draw(im)
    for _ in range(80): x, y, L = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(80, 420)*S; trazo(d, [(x, y), (x+L*.5, y+rng.uniform(-5, 5)*S), (x+L, y+rng.uniform(-6, 6)*S)], rng.uniform(3, 7)*S, hexa(TINTA), w)
    for _ in range(26): x, y, L = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(30, 120)*S; trazo(d, [(x, y), (x+L*.5, y-4*S), (x+L, y)], rng.uniform(5, 12)*S, hexa('#9a5538'), w)
    guardar(im, 'madera_quemada')


for f in (basalto, basalto_arriba, muda, madera): f()
