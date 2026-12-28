"""Pinturas planas del estudio donde esta la pecera de Kiyohime (comic oscuro): el rollo colgado, la noche de la
ventana, la alfombra y los papeles de la pared. Las usa cuarto.py; madera y piso son los del dormitorio."""
import numpy as np
from math import pi, cos, sin
from PIL import Image, ImageDraw
import pinturas as base
from pinturas import hexa
rng = np.random.default_rng(58)


def curva(puntos, n=400):
    """una curva suave que pasa por los puntos"""
    p = np.array(puntos, float); p = np.r_[[2*p[0]-p[1]], p, [2*p[-1]-p[-2]]]; out = []
    k = max(2, n//(len(p)-3))
    for i in range(1, len(p)-2):
        for t in np.linspace(0, 1, k, endpoint=False):
            a, b, c, d = p[i-1:i+3]
            out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(out+[p[-2]])


def rollo(w=800, h=1600):
    """la leyenda: la serpiente blanca enroscada en la campana del templo, entre llamas de cobre"""
    im = Image.new('RGB', (w, h), hexa('#1f4f4b')); d = ImageDraw.Draw(im)
    d.rectangle([0, 150, w, 186], fill=hexa('#b0703a')); d.rectangle([0, h-186, w, h-150], fill=hexa('#b0703a'))
    d.rectangle([70, 190, w-70, h-190], fill=hexa('#d9ccab'))
    d.ellipse([430, 250, 660, 480], fill=hexa('#c98f52'))                                                    # la luna
    for x, alto, an in ((160, 330, 70), (300, 240, 60), (520, 300, 75), (660, 380, 70), (400, 190, 90)):     # llamas
        y = h-230
        d.polygon([tuple(q) for q in curva([(x-an, y), (x-an*.7, y-alto*.4), (x-an*.1, y-alto*.55), (x+an*.15, y-alto), (x+an*.35, y-alto*.6), (x+an, y-alto*.35), (x+an*.6, y)])], fill=hexa('#c26a34'))
        d.polygon([tuple(q) for q in curva([(x-an*.45, y), (x-an*.2, y-alto*.35), (x+an*.1, y-alto*.55), (x+an*.45, y-alto*.2), (x+an*.3, y)])], fill=hexa('#e0a256'))
    # la campana
    lado = [(400, 520), (500, 540), (552, 630), (566, 800), (584, 1000), (600, 1150), (626, 1230)]
    forma = [tuple(q) for q in curva(lado)]+[(800-x, y) for x, y in curva(lado)[::-1]]
    d.polygon(forma, fill=hexa('#4f9384'), outline=hexa('#17222a'), width=12)
    d.ellipse([362, 460, 438, 540], outline=hexa('#17222a'), width=22)
    for y, g in ((640, 14), (720, 8), (1140, 14)): d.line([(240, y), (560, y)], fill=hexa('#8a5a32'), width=g)
    for x in range(290, 520, 52):
        for y in (672, 700): d.ellipse([x-9, y-9, x+9, y+9], fill=hexa('#8a5a32'))
    d.line([(400, 640), (400, 1140)], fill=hexa('#8a5a32'), width=10)
    # ella: dos vueltas y la cabeza arriba
    cuerpo = curva([(700, 1270), (610, 1330), (420, 1340), (220, 1290), (150, 1190), (230, 1130), (420, 1150), (600, 1110), (660, 1000), (590, 930), (400, 950), (210, 920), (140, 810), (220, 730), (400, 750), (570, 710), (640, 600), (600, 490), (480, 420), (330, 440)], 900)
    g = np.interp(np.linspace(0, 1, len(cuerpo)), [0, .15, .5, .9, 1], [6, 34, 42, 28, 26])
    for p, r in zip(cuerpo, g): d.ellipse([p[0]-r-8, p[1]-r-8, p[0]+r+8, p[1]+r+8], fill=hexa('#17222a'))
    for p, r in zip(cuerpo, g): d.ellipse([p[0]-r, p[1]-r, p[0]+r, p[1]+r], fill=hexa('#f4efe4'))
    for i in range(40, len(cuerpo)-30, 34):
        p, r = cuerpo[i], g[i]*.55; t = cuerpo[i+4]-cuerpo[i-4]; t /= np.linalg.norm(t); n = np.array([-t[1], t[0]])
        d.polygon([tuple(p+t*r), tuple(p+n*r*.8), tuple(p-t*r), tuple(p-n*r*.8)], fill=hexa('#183234'))
    cab = [(348, 418), (282, 402), (212, 424), (178, 462), (206, 484), (276, 488), (346, 470)]
    d.polygon([tuple(q) for q in curva(cab+[cab[0]])], fill=hexa('#f4efe4'), outline=hexa('#17222a'), width=8)
    d.ellipse([252, 420, 282, 448], fill=hexa('#f08232')); d.ellipse([262, 422, 272, 446], fill=hexa('#17222a'))
    d.line([(180, 468), (136, 488), (118, 476)], fill=hexa('#8a3a2c'), width=7); d.line([(136, 488), (122, 504)], fill=hexa('#8a3a2c'), width=7)
    for i in range(3):                                                                                       # el poema, sin letras
        x = 130+i*46
        for j in range(5 if i < 2 else 3):
            y = 250+j*44
            for _ in range(3):
                q = np.c_[x+rng.uniform(-15, 15, 3), y+rng.uniform(-15, 15, 3)]; base.trazo(d, curva(q, 24), 7, '#2a2024')
    d.rectangle([636, 1330, 690, 1384], fill=hexa('#9a3b2c'))
    return im


def tira(w=240, h=960):
    """tira angosta: cañas de bambu y una luna"""
    im = Image.new('RGB', (w, h), hexa('#d8cba6')); d = ImageDraw.Draw(im); d.ellipse([60, 70, 200, 210], fill=hexa('#b0703a'))
    for x, y0, g in ((70, 260, 22), (128, 120, 16), (185, 420, 13)):
        for y in range(y0, h, 120): d.rectangle([x-g//2, y+6, x+g//2, y+114], fill=hexa('#1f4f4b'))
        for y in range(y0+120, h-200, 240):
            for l in (-1, 1): d.polygon([(x, y), (x+l*62, y-38), (x+l*30, y+6)], fill=hexa('#35605a'))
    return im


def noche(w=1536, h=960):
    """lo que se ve por la ventana: tejados, la luna y, lejos, el campanario de un templo"""
    im = Image.new('RGB', (w, h)); d = ImageDraw.Draw(im)
    for i, c in enumerate(['#141a33', '#1a2442', '#223052', '#2c3e62', '#3b5072']): d.rectangle([0, i*h//6, w, h], fill=hexa(c))
    for x, y in zip(rng.uniform(0, w, 140), rng.uniform(0, h*.55, 140)): d.ellipse([x-2, y-2, x+2, y+2], fill=hexa('#cdd6e8'))
    d.ellipse([930, 120, 1130, 320], fill=hexa('#f0e6c8')); d.ellipse([968, 150, 1040, 214], fill=hexa('#ddd0ae'))
    d.polygon([(0, 640), (260, 470), (520, 610), (800, 430), (1120, 620), (1536, 500), (1536, h), (0, h)], fill=hexa('#1c2a45'))
    t = '#10162a'
    def alero(cx, y, medio, alto):
        d.polygon([tuple(q) for q in curva([(cx-medio-30, y-18), (cx-medio*.6, y), (cx, y+4), (cx+medio*.6, y), (cx+medio+30, y-18)], 60)]+[(cx+medio*.5, y-alto), (cx-medio*.5, y-alto)], fill=hexa(t))
    alero(520, 470, 130, 90)                                                                                 # el campanario
    for x in (430, 600): d.rectangle([x, 470, x+18, 700], fill=hexa(t))
    d.pieslice([478, 500, 562, 600], 180, 360, fill=hexa(t)); d.rectangle([478, 548, 562, 640], fill=hexa(t)); d.rectangle([466, 636, 574, 654], fill=hexa(t))
    alero(520, 750, 190, 60)
    x = 0
    while x < w:
        an = rng.uniform(150, 290); y = rng.uniform(720, 850); alero(x+an/2, y, an*.45, rng.uniform(40, 80)); d.rectangle([x+an*.1, y, x+an*.9, h], fill=hexa(t))
        if rng.random() < .55: d.rectangle([x+an*.3, y+40, x+an*.3+34, y+84], fill=hexa('#d99a4e'))
        x += an
    return im


def alfombra(w=1024):
    """redonda, jade y cobre: la rosca"""
    im = Image.new('RGB', (w, w), hexa('#16302f')); d = ImageDraw.Draw(im); c = w/2
    def aro(r, col): d.ellipse([c-r, c-r, c+r, c+r], fill=hexa(col))
    aro(505, '#a5653a'); aro(480, '#1f5c55'); aro(410, '#c8b48c'); aro(395, '#16302f')
    for i in range(24):
        a = 2*pi*i/24; p = lambda r, b: (c+r*cos(a+b), c+r*sin(a+b))
        d.polygon([p(440, -.08), p(470, 0), p(440, .08), p(418, 0)], fill=hexa('#d97c41'))
    v = [(c+(60+t*44)*cos(t), c+(60+t*44)*sin(t)) for t in np.linspace(0, 6.6, 300)]
    d.line(v, fill=hexa('#1f7a6e'), width=46, joint='curve'); d.line(v, fill=hexa('#c8b48c'), width=8)
    return im


def peso(w=640, h=800):
    """la planilla: cuanto pesa cada mes"""
    im = Image.new('RGB', (w, h), hexa('#d8cba6')); d = ImageDraw.Draw(im); d.rectangle([60, 50, 400, 86], fill=hexa('#2a2024'))
    for i in range(9): d.line([(70, 160+i*68), (590, 160+i*68)], fill=hexa('#9a8c72'), width=4)
    for i in range(9): d.line([(70+i*65, 160), (70+i*65, 704)], fill=hexa('#9a8c72'), width=4)
    p = [(70+i*65, 660-i*46-rng.uniform(-18, 18)) for i in range(9)]; d.line(p, fill=hexa('#1f7a6e'), width=14)
    for x, y in p: d.ellipse([x-13, y-13, x+13, y+13], fill=hexa('#b0703a'))
    return im


def calendario(w=640, h=800):
    """el mes, con los dias de comer marcados"""
    im = Image.new('RGB', (w, h), hexa('#e0d6bc')); d = ImageDraw.Draw(im); d.rectangle([0, 0, w, 210], fill=hexa('#1f4f4b'))
    d.polygon([(0, 210), (200, 70), (330, 170), (470, 50), (640, 190), (640, 210)], fill=hexa('#35605a')); d.ellipse([500, 30, 590, 120], fill=hexa('#c98f52'))
    for i in range(35):
        x, y = 40+(i % 7)*82, 260+(i//7)*100; d.rectangle([x+14, y+10, x+44, y+34], fill=hexa('#4a3c40'))
        if i % 14 == 5: d.ellipse([x, y-8, x+62, y+56], outline=hexa('#b0703a'), width=9)
    return im


def etiqueta(w=640, h=640):
    """la caja sin abrir: adentro viene la pantalla nueva de la lampara"""
    im = Image.new('RGB', (w, h), hexa('#a8804f')); d = ImageDraw.Draw(im); d.rectangle([70, 70, 570, 500], fill=hexa('#e0d6bc'))
    d.pieslice([170, 130, 470, 520], 180, 360, fill=hexa('#8a5a32')); d.rectangle([170, 320, 470, 350], fill=hexa('#8a5a32'))
    d.rectangle([296, 100, 344, 140], fill=hexa('#2a2024')); d.ellipse([285, 350, 355, 420], fill=hexa('#f0c060'))
    for y, a in ((530, 360), (570, 260)): d.rectangle([90, y, 90+a, y+20], fill=hexa('#2a2024'))
    d.rectangle([0, 0, w, 34], fill=hexa('#c8ab74'))
    return im


def lamina_ola(w=800, h=560):
    im = Image.new('RGB', (w, h), hexa('#d8cba6')); d = ImageDraw.Draw(im)
    d.ellipse([520, 70, 700, 250], fill=hexa('#b0703a'))
    for y, c in ((300, '#35605a'), (380, '#1f4f4b'), (460, '#16302f')):
        for x in range(-80, w, 200): d.pieslice([x, y-90, x+240, y+150], 180, 360, fill=hexa(c)); d.arc([x+30, y-60, x+210, y+100], 190, 320, fill=hexa('#e0d6bc'), width=12)
    return im


def todas():
    return dict(madera=base.veta(1024, 512, ['#4a2f2a', '#5a3a31', '#694438'], '#241418', 90), clara=base.veta(1024, 512, ['#7a5540', '#8a6248', '#9a7052'], '#4a2f26', 70),
                piso=base.piso(), rollo=rollo(), alfombra=alfombra(), peso=peso(), calendario=calendario(), etiqueta=etiqueta(), ola=lamina_ola(), tira=tira())
