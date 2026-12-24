"""Pinta las texturas del terrario (estilo comic). Uso: python pintura.py CARPETA"""
import sys, numpy as np
from math import pi, cos, sin
from PIL import Image, ImageDraw
out = sys.argv[1]
rng = np.random.default_rng(11)

def ruido(w, h, sx, sy):
    """ruido suave que se repite sin costura, 0 a 1 parejo (sx, sy: tamano de mancha en pixeles)"""
    f = np.fft.rfft2(rng.standard_normal((h, w)).astype('f4'))
    f *= np.exp(-2*(pi*np.fft.fftfreq(h)[:, None]*sy)**2 - 2*(pi*np.fft.rfftfreq(w)[None]*sx)**2)
    n = np.fft.irfft2(f, s=(h, w))
    return np.clip(.5 + (n - n.mean())/n.std()*.29, 0, 1)

def hexa(c): return np.array([int(c[i:i+2], 16) for i in (1, 3, 5)], 'uint8')
def tonos(n, cortes, colores): return np.array([hexa(c) for c in colores])[np.digitize(n, cortes)]
TINTA = (38, 22, 28)

class Sigue:
    """dibuja igual que ImageDraw, pero lo que se sale por un borde entra por el otro: la pintura se repite sin costura"""
    def __init__(s, im): s.d = ImageDraw.Draw(im); s.w, s.h = im.size
    def _hacer(s, que, caja, *a, **k):
        q = [float(v) for v in caja]; x, y = q[::2], q[1::2]; g = 10
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                if max(x)+i*s.w > -g and min(x)+i*s.w < s.w+g and max(y)+j*s.h > -g and min(y)+j*s.h < s.h+g:
                    getattr(s.d, que)([v+(j*s.h if n % 2 else i*s.w) for n, v in enumerate(q)], *a, **k)
    def line(s, *a, **k): s._hacer('line', *a, **k)
    def ellipse(s, *a, **k): s._hacer('ellipse', *a, **k)
    def arc(s, *a, **k): s._hacer('arc', *a, **k)

def tierra(w=3072, h=1920):
    n = .62*ruido(w, h, 70, 55) + .38*ruido(w, h, 14, 11)
    im = Image.fromarray(tonos(n, [.33, .46, .62], ['#a4673f', '#b57748', '#c28552', '#cf9661']))
    d = Sigue(im)
    flujo = ruido(w, h, 260, 260)
    px = np.asarray(im).astype(int)
    for _ in range(5200):                       # pinceladas
        x, y = int(rng.integers(w)), int(rng.integers(h)); a = (flujo[y, x]-.5)*3 + rng.normal(0, .25)
        l = rng.uniform(10, 46); c = tuple(int(v) for v in np.clip(px[y, x] + rng.choice([-15, 13]), 0, 255))
        d.line([x-cos(a)*l, y-sin(a)*l, x, y+l*.08, x+cos(a)*l, y+sin(a)*l], fill=c, width=int(rng.integers(3, 9)), joint='curve')
    for _ in range(900):                        # granitos con sombra
        x, y = rng.integers(w), rng.integers(h); r = rng.uniform(2.5, 8)
        d.ellipse([x-r+2, y-r*.6+3, x+r+4, y+r*.8+4], fill=(112, 66, 48))
        d.ellipse([x-r, y-r*.7, x+r, y+r*.7], fill=[(222, 176, 122), (196, 140, 96), (150, 104, 80)][rng.integers(3)])
    for _ in range(420):                        # trazos de tinta
        x, y = rng.integers(w), rng.integers(h); l = rng.uniform(14, 44); a = rng.uniform(150, 200)
        d.arc([x-l, y-l*.45, x+l, y+l*.45], a, a+rng.uniform(50, 110), fill=(84, 46, 40), width=int(rng.integers(2, 5)))
    im.save(out+'/tierra.png')

def capas(w=3072, h=384):
    """corte del suelo visto por el vidrio: 16 x 2 unidades, de z=-1.3 a z=.7"""
    Y = lambda z: h*(1-(z+1.3)/2)
    xs = np.arange(w); im = Image.new('RGB', (w, h)); a = np.zeros((h, w, 3), 'uint8')
    n = .6*ruido(w, h, 46, 14) + .4*ruido(w, h, 9, 6)
    arriba = tonos(n, [.4, .62], ['#955a39', '#a86a42', '#b97a4b'])
    oscura = tonos(n, [.4, .62], ['#4f2f2b', '#603a30', '#6f4635'])
    carbon = tonos(n, [.5], ['#2a2028', '#392c34'])
    fondo = np.broadcast_to(hexa('#3b2a30'), (h, w, 3))
    def borde(z, amp):
        m = ruido(w, 8, 90, 1)[0]*.7 + ruido(w, 8, 22, 1)[0]*.3
        return Y(z) + (m-.5)*amp
    b1, b2, b3 = borde(-.27, 34), borde(-.68, 20), borde(-.80, 16)
    yy = np.arange(h)[:, None]
    a[:] = arriba
    for b, c in ((b1, oscura), (b2, carbon), (b3, fondo)): m = yy > b[None]; a[m] = c[m]
    im = Image.fromarray(a); d = ImageDraw.Draw(im)
    pal = [('#b4532f', '#d9774a'), ('#9a4a32', '#bd6844'), ('#8b7a78', '#b0a09a'), ('#c08a5c', '#e0b080')]
    for y0 in np.arange(h+6, Y(-.80), -21):     # piedritas de drenaje
        x = rng.uniform(-20, 0)
        while x < w+20:
            r = rng.uniform(14, 21); yc = y0 + rng.uniform(-4, 4); c1, c2 = pal[rng.choice(4, p=[.4, .3, .15, .15])]
            if yc - r*.8 > b3[int(np.clip(x, 0, w-1))] - 8:
                d.ellipse([x-r, yc-r*.8, x+r, yc+r*.8], fill=tuple(int(v) for v in hexa(c1)), outline=TINTA, width=4)
                d.ellipse([x-r*.6, yc-r*.58, x+r*.35, yc+r*.12], fill=tuple(int(v) for v in hexa(c2)))
            x += r*1.75
    for _ in range(150):                        # piedritas sueltas en la tierra
        x = rng.integers(w); r = rng.uniform(4, 13); y = rng.uniform(Y(.1), Y(-.62))
        d.ellipse([x-r, y-r*.65, x+r, y+r*.65], fill=(168, 142, 124), outline=TINTA, width=3)
        d.ellipse([x-r*.55, y-r*.45, x+r*.3, y], fill=(205, 182, 158))
    for _ in range(200):                        # pinceladas
        x = rng.integers(w); y = rng.uniform(0, Y(-.6)); l = rng.uniform(12, 50); c = im.getpixel((int(x), int(y))); f = rng.choice([.86, 1.1])
        d.line([x, y, x+l, y+rng.uniform(-5, 5)], fill=tuple(int(v*f) for v in c), width=int(rng.integers(3, 7)))
    for b, g in ((b1, 5), (b2, 5), (b3, 6)): d.line([(int(x), float(b[x])) for x in xs[::4]], fill=TINTA, width=g, joint='curve')
    im.save(out+'/capas.png')

def madera(w=2048, h=512):
    n = .7*ruido(w, h, 170, 10) + .3*ruido(w, h, 60, 3)
    a = tonos(n, [.34, .52, .7], ['#4a2624', '#5b3029', '#6c3b2e', '#7f4a36'])
    v = ruido(w, h, 240, 15); m = np.abs((v*9) % 1 - .5) < .035       # vetas de tinta que siguen el ruido
    m &= ruido(w, h, 90, 12) > .42
    a = a.copy(); a[m] = (45, 22, 26)
    Image.fromarray(a).save(out+'/madera.png')

def laton(w=256, h=256):
    n = .5*ruido(w, h, 40, 6) + .5*ruido(w, h, 12, 12)
    Image.fromarray(tonos(n, [.38, .66], ['#b57f2c', '#cf9a3a', '#e3b657'])).save(out+'/laton.png')

def vidrio(w=1024, h=1024):
    """casi invisible, con reflejos en diagonal como en los comics"""
    y, x = np.mgrid[0:h, 0:w]; t = (x + y*.62)/w; borde = (ruido(w, h, 60, 60)-.5)*.006
    a = np.zeros((h, w, 4), 'uint8'); a[..., :3] = (200, 232, 226); a[..., 3] = 12
    for c, g, al in ((.42, .055, 62), (.515, .014, 62), (1.18, .03, 44), (1.235, .008, 44)):
        m = np.abs(t + borde - c) < g; a[m] = (255, 255, 250, al)
    Image.fromarray(a).save(out+'/vidrio.png')

tierra(); capas(); madera(); laton(); vidrio()
