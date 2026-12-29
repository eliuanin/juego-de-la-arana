"""Pinta lo del terrario de Kuroyama. Uso: python pintura.py juego/terrarios/kuroyama [pieza ...]
Usa las herramientas de escorpion/pintura.py: colores planos con borde duro y trazos de tinta."""
import os, sys, numpy as np
from math import pi, cos, sin
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
import pintura as P
from pintura import S, ruido, hexa, tonos, trazo, guardar
P.out = sys.argv[1]; P.rng = rng = np.random.default_rng(88)
TINTA = '#1b1a22'


def temblor(pts, amp):
    """los dibujos los hizo un chico: nada sale derecho"""
    return [(x+rng.uniform(-amp, amp), y+rng.uniform(-amp, amp)) for x, y in pts]
def montana(d, x, y, w, h, color='#23262f', nieve='#f2ead6'):
    """la montania negra, su emblema: el mismo del abanico"""
    d.polygon([(x-w/2, y), (x-w*.16, y-h*.86), (x-w*.05, y-h), (x+w*.07, y-h*.97), (x+w*.18, y-h*.80), (x+w/2, y)], fill=hexa(color))
    d.polygon([(x-w*.20, y-h*.76), (x-w*.16, y-h*.86), (x-w*.05, y-h), (x+w*.07, y-h*.97), (x+w*.18, y-h*.80), (x+w*.21, y-h*.72), (x+w*.12, y-h*.78), (x+w*.05, y-h*.62), (x-w*.03, y-h*.78), (x-w*.11, y-h*.64)], fill=hexa(nieve))


def banderas(w=1024*S, h=1024*S):
    """los cuatro estandartes del torneo, uno al lado del otro: tela lisa con franja y un dibujo grande"""
    im = Image.new('RGB', (w, h)); d = ImageDraw.Draw(im); a = w//4
    for i, (fondo, franja) in enumerate((('#26407a', '#e9dfc6'), ('#e9dfc6', '#2e6b57'), ('#d99a34', '#23262f'), ('#e9dfc6', '#26407a'))):
        x = i*a; d.rectangle([x, 0, x+a, h], fill=hexa(fondo)); c = x+a/2
        for y0, y1 in ((0, .07), (.90, 1)): d.rectangle([x, h*y0, x+a, h*y1], fill=hexa(franja))
        for y in (.095, .87): d.rectangle([x, h*y, x+a, h*(y+.012)], fill=hexa(franja))
        if i == 0:                                    # la montania
            d.ellipse([c-a*.30, h*.20, c+a*.30, h*.35], fill=hexa('#d99a34')); montana(d, c, h*.52, a*.86, h*.26)
            for k in range(3): d.ellipse([c-a*.13, h*(.60+k*.085), c+a*.13, h*(.665+k*.085)], fill=hexa(franja))
        elif i == 1:                                  # el cuerno
            q = lambda s: [(c+s*x_*a, h*y_) for x_, y_ in ((0, .62), (.09, .62), (.10, .36), (.30, .27), (.27, .20), (.17, .245), (.05, .30), (0, .30))]
            for s in (-1, 1): d.polygon(q(s), fill=hexa('#26407a'))
            d.ellipse([c-a*.30, h*.56, c+a*.30, h*.78], fill=hexa('#26407a')); d.line([(c, h*.60), (c, h*.78)], fill=hexa(fondo), width=8*S)
        elif i == 2:                                  # el abanico
            d.rectangle([c-a*.035, h*.22, c+a*.035, h*.76], fill=hexa('#23262f'))
            for s in (-1, 1): d.ellipse([c+s*a*.16-a*.20, h*.26, c+s*a*.16+a*.20, h*.45], fill=hexa('#23262f')); d.ellipse([c+s*a*.16-a*.15, h*.275, c+s*a*.16+a*.15, h*.435], fill=hexa('#f2ead6'))
            d.rectangle([c-a*.035, h*.22, c+a*.035, h*.76], fill=hexa('#23262f'))
        else:                                         # las hojas de roble, su arbol
            for k in range(5):
                y = h*(.24+k*.115); s = (-1)**k
                d.polygon([(c-s*a*.30, y+h*.05), (c-s*a*.10, y-h*.012), (c+s*a*.18, y-h*.02), (c+s*a*.34, y-h*.035), (c+s*a*.22, y+h*.03), (c, y+h*.055)], fill=hexa('#2e6b57')); d.line([(c-s*a*.30, y+h*.05), (c+s*a*.34, y-h*.035)], fill=hexa(fondo), width=5*S)
        for k in range(5): xx = x+rng.uniform(.1, .9)*a; trazo(d, [(xx, h*.02), (xx+rng.uniform(-9, 9)*S, h*.5), (xx, h*.98)], 5*S, hexa('#1c2c57' if i == 0 else ('#b97a20' if i == 2 else '#cfc2a2')))
    guardar(im, 'banderas')


def hoja_victorias(w=768*S, h=512*S):
    """la planilla pegada en el vidrio: quince peleas, quince circulos blancos (ganada). Nunca cayo"""
    im = Image.fromarray(tonos(ruido(w, h, 90*S, 70*S), [.35], ['#d9b27a', '#e6c48c'])); d = ImageDraw.Draw(im); a = w/5; b = h*.86/3
    d.rectangle([10*S, 10*S, w-10*S, h-10*S], outline=hexa(TINTA), width=9*S)
    for j in range(3):
        for i in range(5):
            c = np.array([a*(i+.5), h*.07+b*(j+.5)]); r = b*.34; t = np.linspace(0, 2*pi, 26)
            p = [(c[0]+r*cos(q)*(1+.05*sin(3*q+i)), c[1]+r*sin(q)*(1+.06*cos(2*q+j))) for q in t]; d.polygon(p, fill=hexa('#fbf6e8')); d.line(p, fill=hexa(TINTA), width=9*S, joint='curve')
    guardar(im, 'victorias')


def dibujo(w=768*S, h=768*S):
    """lo que dibujo el chico: su escarabajo azul, campeon, con el sol y la montania"""
    im = Image.new('RGB', (w, h), hexa('#f4eedd')); d = ImageDraw.Draw(im); q = lambda pts, amp=.006: temblor([(x*w, y*h) for x, y in pts], amp*w)
    def raya(pts, c, g=9): d.line(q(pts), fill=hexa(c), width=int(g*S), joint='curve')
    for k in range(34): x = .06+k*.027; raya([(x, .80+.02*sin(k)), (x+.03, .95)], '#5f8f3e', 11)
    montana(d, w*.76, h*.80, w*.42, h*.34, '#3a3d48', '#f4eedd')
    for k in range(11): a = k*2*pi/11; raya([(.17+.09*cos(a), .17+.09*sin(a)), (.17+.15*cos(a), .17+.15*sin(a))], '#e08a2a', 9)
    d.ellipse([w*.10, h*.10, w*.24, h*.24], fill=hexa('#e08a2a'))
    for s in (-1, 1):
        for k in range(3): raya([(.42+s*.13, .55+k*.08), (.42+s*.28, .50+k*.09), (.42+s*.31, .60+k*.10)], '#26407a', 14)
    d.ellipse([w*.25, h*.44, w*.59, h*.84], fill=hexa('#3a63ad')); d.ellipse([w*.31, h*.33, w*.53, h*.52], fill=hexa('#2b4c8c'))
    raya([(.42, .36), (.42, .17), (.35, .09)], '#26407a', 26); raya([(.42, .18), (.49, .09)], '#26407a', 24)
    for k in range(9): raya([(.27+k*.035, .50+.002*k), (.29+k*.035, .80)], '#5b86cf', 5)
    raya([(.42, .53), (.42, .83)], '#1c2c57', 9); d.rectangle([w*.26, h*.64, w*.58, h*.70], fill=hexa('#d9a83a'))
    for s in (-1, 1): d.ellipse([w*(.42+s*.055-.025), h*.39, w*(.42+s*.055+.025), h*.44], fill=hexa('#fbf6e8')); d.ellipse([w*(.42+s*.055-.010), h*.405, w*(.42+s*.055+.012), h*.43], fill=hexa(TINTA))
    raya([(.37, .465), (.42, .49), (.47, .465)], TINTA, 8)
    d.polygon(q([(.60, .33), (.60, .22), (.645, .28), (.69, .20), (.735, .28), (.78, .22), (.78, .33)]), fill=hexa('#e3b53c'))
    guardar(im, 'dibujo')


def paisaje(w=2048*S, h=512*S):
    """lo que se ve desde la galeria, dando la vuelta: verano, nubes grandes y, atras de el, la montania negra (en el medio)"""
    im = Image.fromarray(np.repeat(np.array([hexa(c) for c in ('#5fa9c9', '#79bcd0', '#9ccfd4', '#c3dfd3')], 'uint8')[np.minimum(np.arange(h)*5//h, 3)][:, None], w, 1)); d = ImageDraw.Draw(im); H = h*.80
    def nube(x, y, s):
        for c, dy in (('#a9cfd8', .16), ('#f3f1e4', 0)):
            k = np.random.default_rng(int(x))
            for _ in range(15):
                u = k.uniform(-1, 1); r = s*(.52-.30*abs(u))*k.uniform(.75, 1.15); cx, cy = x+u*s*1.35, y-r*.55+dy*s*.55-(1-abs(u))*s*k.uniform(0, .75)
                for dx in (-w, 0, w): d.ellipse([cx-r+dx, cy-r, cx+r+dx, cy+r], fill=hexa(c))
    for x, y, s in ((.08, .66, 80), (.27, .70, 120), (.42, .62, 60), (.63, .72, 105), (.80, .60, 70), (.93, .72, 110)): nube(x*w, y*h, s*S)
    montana(d, w*.5, H+4*S, w*.20, h*.50, '#39465e', '#dfe6dc')
    def lomas(base, amp, n, c, arboles=0, f=0.):
        t = np.linspace(0, 1, 400); y = base*h-amp*h*(.5+.5*np.sin(t*2*pi*n+f))-amp*h*.35*np.sin(t*2*pi*(n*2+1)+f*2); d.polygon([(0, h)]+list(zip(t*w, y))+[(w, h)], fill=hexa(c))
        for k in range(arboles):
            i = rng.integers(0, 400); r = rng.uniform(9, 24)*S
            for dx in (-w, 0, w): d.ellipse([t[i]*w-r+dx, y[i]-r*1.1, t[i]*w+r+dx, y[i]+r], fill=hexa(c))
    lomas(.80, .07, 3, '#6f9f9a', 0, .5); lomas(.86, .06, 5, '#4f8a5e', 120, 2.); lomas(.94, .05, 7, '#3a7048', 150, 4.)
    guardar(im, 'paisaje')


for f in (banderas, hoja_victorias, dibujo, paisaje):
    if len(sys.argv) < 3 or f.__name__ in sys.argv[2:]: f()
