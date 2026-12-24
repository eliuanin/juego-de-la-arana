"""Pinturas planas del dormitorio (comic oscuro): madera, piso, manta, alfombra y carteles. Las usa dormitorio.py.
Son imagenes de trabajo: al juego solo llega la textura ya horneada."""
import numpy as np
from math import pi, cos, sin
from PIL import Image, ImageDraw, ImageFont
rng = np.random.default_rng(41)
hexa = lambda c: tuple(int(c[i:i+2], 16) for i in (1, 3, 5))


def ruido(w, h, sx, sy):
    f = np.fft.rfft2(rng.standard_normal((h, w)))
    f *= np.exp(-2*(pi*np.fft.fftfreq(h)[:, None]*sy)**2 - 2*(pi*np.fft.rfftfreq(w)[None]*sx)**2)
    n = np.fft.irfft2(f, s=(h, w)); return .5+(n-n.mean())/n.std()*.2


def tonos(n, cortes, colores): return Image.fromarray(np.array([hexa(c) for c in colores], 'uint8')[np.digitize(n, cortes)])


def trazo(d, pts, ancho, color):
    p = np.array(pts, float); t = np.gradient(p, axis=0); n = np.c_[-t[:, 1], t[:, 0]]; n /= np.linalg.norm(n, axis=1)[:, None]+1e-6
    g = ancho*np.sin(np.linspace(0, pi, len(p)))[:, None]**.7/2
    d.polygon([tuple(q) for q in np.r_[p+n*g, (p-n*g)[::-1]]], fill=hexa(color))


def veta(w, h, colores, tinta, cuantas):
    im = tonos(ruido(w, h, 190, 9), [.36, .64], colores); d = ImageDraw.Draw(im)
    for _ in range(cuantas):
        x, y, L = rng.uniform(-200, w), rng.uniform(0, h), rng.uniform(120, 620); s = np.linspace(0, 1, 20)
        trazo(d, np.c_[x+s*L, y+rng.uniform(2, 8)*np.sin(s*4.2+rng.uniform(0, 6))], rng.choice([3, 5, 7]), tinta)
    return im


def piso(w=2048, h=2048, filas=16):
    """tablas largas, cada una con su tono y su corte"""
    im = Image.new('RGB', (w, h)); a = h//filas
    for i in range(filas):
        k = rng.choice(3); c = (['#5b3f33', '#694a3a', '#775543'], ['#523a31', '#5f4437', '#6b4d3d'], ['#644636', '#74523f', '#82604a'])[k]
        im.paste(veta(w, a, c, '#2a1a18', 16), (0, i*a)); d = ImageDraw.Draw(im); d.rectangle([0, i*a, w, i*a+5], fill=hexa('#1a1012'))
        for x in rng.uniform(0, w, 2): d.rectangle([x, i*a, x+5, i*a+a], fill=hexa('#1a1012'))
    return im


def manta(w=1024, h=1024):
    """sarape: bandas a lo ancho con rombos"""
    im = Image.new('RGB', (w, h), hexa('#7c2028')); d = ImageDraw.Draw(im); y = 0
    ban = [(60, '#7c2028'), (14, '#d0a052'), (34, '#241c2a'), (10, '#c8b48c'), (44, '#2f5d63'), (10, '#c8b48c'), (34, '#241c2a'), (14, '#d0a052')]
    while y < h:
        for g, c in ban:
            d.rectangle([0, y, w, y+g], fill=hexa(c))
            if c == '#2f5d63':
                for x in range(0, w, 64): d.polygon([(x, y+22), (x+32, y+3), (x+64, y+22), (x+32, y+41)], fill=hexa('#d0a052')); d.polygon([(x+16, y+22), (x+32, y+12), (x+48, y+22), (x+32, y+32)], fill=hexa('#7c2028'))
            y += g
    return im


def alfombra(w=1024):
    """redonda: anillos y puntas"""
    im = Image.new('RGB', (w, w), hexa('#241c2a')); d = ImageDraw.Draw(im); c = w/2
    def aro(r, col): d.ellipse([c-r, c-r, c+r, c+r], fill=hexa(col))
    def puntas(r0, r1, n, col): d.polygon([(c+(r1 if i % 2 else r0)*cos(pi*i/n), c+(r1 if i % 2 else r0)*sin(pi*i/n)) for i in range(2*n)], fill=hexa(col))
    aro(510, '#a8803e'); aro(490, '#4b1c26'); puntas(400, 480, 32, '#a8803e'); aro(396, '#241c2a'); aro(376, '#7c2028')
    puntas(230, 360, 16, '#241c2a'); aro(226, '#a8803e'); aro(212, '#2f5d63'); puntas(90, 200, 8, '#c8b48c'); aro(84, '#7c2028')
    return im


def sombrero(w=512):
    """kasa de paja vista de frente: hebras, costuras y la faja roja"""
    y, x = np.mgrid[0:w, 0:w]-w/2+.5; r = np.hypot(x, y)/(w/2); a = np.arctan2(y, x); k = (np.floor(a/pi*28).astype(int) % 2)+2*(np.floor(r*8).astype(int) % 2)
    n = np.where((r > .40) & (r < .50), 4, np.where((np.abs(r-.72) < .012) | (np.abs(r-.9) < .012) | (np.abs(r-.2) < .012), 5, k))
    im = Image.fromarray(np.array([hexa(c) for c in ('#b98a45', '#cda158', '#a87838', '#dbb56c', '#8f242b', '#5b3420')], 'uint8')[n]); d = ImageDraw.Draw(im)
    for _ in range(40): g = rng.uniform(0, 2*pi); s = np.linspace(rng.uniform(.5, .7), rng.uniform(.8, .97), 6)*w/2; trazo(d, np.c_[w/2+s*cos(g), w/2+s*sin(g)], 5, '#3a2018')
    return im


def bicho(d, x, y, t, color, giro=0.):
    """silueta de escorpion visto de arriba, de largo t"""
    c, s = cos(giro), sin(giro); P = lambda a, b: (x+(a*c-b*s)*t, y+(a*s+b*c)*t)
    def linea(p, g):
        q = [P(*k) for k in p]; d.line(q, fill=hexa(color), width=max(2, int(g*t)), joint='curve')
        for u, v in q: r = g*t/2; d.ellipse([u-r, v-r, u+r, v+r], fill=hexa(color))
    d.polygon([P(.13*cos(a)*(1+.1*sin(a)), -.12+.24*sin(a)) for a in np.linspace(0, 2*pi, 30)], fill=hexa(color))
    for l in (-1, 1):
        for i in range(4): linea([(l*.08, -.22+i*.09), (l*.27, -.32+i*.12), (l*.36, -.16+i*.15)], .025)
        linea([(l*.08, -.32), (l*.24, -.42), (l*.21, -.58)], .045)
        d.polygon([P(l*a, b) for a, b in ((.15, -.56), (.28, -.57), (.31, -.72), (.24, -.86), (.235, -.70), (.18, -.72), (.15, -.84), (.12, -.68))], fill=hexa(color))
    cola = [(0, .10), (.02, .24), (.07, .37), (.17, .46), (.29, .47), (.38, .39), (.40, .28)]
    for i, (a, b) in enumerate(cola): u, v = P(a, b); r = t*(.062-.004*i); d.ellipse([u-r, v-r, u+r, v+r], fill=hexa(color))
    d.polygon([P(a, b) for a, b in ((.35, .29), (.45, .27), (.40, .20), (.31, .12), (.345, .21))], fill=hexa(color))


def fuente(t):
    return ImageFont.truetype(__file__.rsplit('/', 4)[0]+'/juego/interfaz/reggae_one.ttf', t)


def cartel_banda(w=640, h=900):
    """recital: sol rojo y escorpion negro"""
    im = Image.new('RGB', (w, h), hexa('#d8c79c')); d = ImageDraw.Draw(im)
    for i in range(24):
        if i % 2: d.polygon([(w/2, 400)]+[(w/2+1200*cos(2*pi*(i+k)/24), 400+1200*sin(2*pi*(i+k)/24)) for k in (0, 1)], fill=hexa('#c4ab78'))
    d.ellipse([90, 170, 550, 630], fill=hexa('#a3262c')); bicho(d, 300, 420, 420, '#17121a')
    d.rectangle([0, 720, w, h], fill=hexa('#17121a')); d.text((w/2, 780), 'AGUIJÓN', font=fuente(112), fill=hexa('#d8c79c'), anchor='mm'); d.text((w/2, 862), 'gira del desierto', font=fuente(40), fill=hexa('#a3262c'), anchor='mm')
    d.rectangle([0, 0, w-1, h-1], outline=hexa('#17121a'), width=8); return im


def cartel_cielo(w=900, h=1100):
    """carta del cielo: la constelacion de Escorpio"""
    im = Image.new('RGB', (w, h), hexa('#16283a')); d = ImageDraw.Draw(im); cx, cy = 450, 480
    for r in (400, 300, 200, 100): d.ellipse([cx-r, cy-r, cx+r, cy+r], outline=hexa('#35566a'), width=4)
    for a in range(12): d.line([cx+100*cos(a*pi/6), cy+100*sin(a*pi/6), cx+400*cos(a*pi/6), cy+400*sin(a*pi/6)], fill=hexa('#35566a'), width=3)
    e = [(690, 215), (715, 300), (690, 385), (585, 330), (530, 375), (485, 440), (450, 560), (440, 640), (425, 720), (340, 765), (245, 745), (215, 660), (260, 610), (225, 625)]
    lin = [(0, 1), (1, 2), (1, 3)]+[(i, i+1) for i in range(3, 13)]
    for a, b in lin: d.line([e[a], e[b]], fill=hexa('#b9a878'), width=7)
    for i, (x, y) in enumerate(e): r = 24 if i == 4 else 12; d.ellipse([x-r, y-r, x+r, y+r], fill=hexa('#e0563c' if i == 4 else '#f0e6c0'))
    for _ in range(140): x, y = rng.uniform(20, w-20), rng.uniform(20, 900); r = rng.choice([2, 4]); d.ellipse([x-r, y-r, x+r, y+r], fill=hexa('#8fa8a8'))
    d.text((w/2, 1000), 'SCORPIUS', font=fuente(120), fill=hexa('#e0d2a0'), anchor='mm'); d.rectangle([14, 14, w-15, h-15], outline=hexa('#b9a878'), width=6); return im


def cartel_ronin(w=1100, h=760):
    """pelicula: jinete con sombrero de paja contra la luna"""
    im = Image.new('RGB', (w, h), hexa('#233f3d')); d = ImageDraw.Draw(im); d.ellipse([560, 90, 980, 510], fill=hexa('#b9cf4a'))
    x = np.linspace(0, w, 80); d.polygon([(0, h)]+list(zip(x, 520+40*np.sin(x/140)))+[(w, h)], fill=hexa('#101c22'))
    d.polygon([(640, 300), (770, 215), (900, 300)], fill=hexa('#0b1014')); d.polygon([(700, 300), (840, 300), (890, 560), (650, 560)], fill=hexa('#0b1014'))
    d.line([(620, 470), (960, 330)], fill=hexa('#0b1014'), width=14); d.polygon([(700, 350), (590, 400), (600, 430), (710, 385)], fill=hexa('#a3262c'))
    d.text((250, 170), 'RONIN', font=fuente(130), fill=hexa('#d8c79c'), anchor='mm'); d.text((250, 280), 'DE LA ARENA', font=fuente(60), fill=hexa('#a3262c'), anchor='mm')
    d.rectangle([0, 0, w-1, h-1], outline=hexa('#0b1014'), width=12); return im


def insectos(w=700, h=700):
    """caja de coleccion: escorpiones y escarabajos pinchados"""
    im = Image.new('RGB', (w, h), hexa('#c9bb93')); d = ImageDraw.Draw(im)
    for i in range(3):
        for j in range(3):
            x, y = 130+i*220, 130+j*215
            if (i+j) % 2 == 0: bicho(d, x-12, y+8, 150, ('#2b1d22', '#5a2b22', '#1f2c33')[j], .0)
            else:
                for l in (-1, 1):
                    for k in (-30, 5, 40): d.line([x, y+k, x+l*62, y+k*1.5], fill=hexa('#1d1520'), width=8)
                d.ellipse([x-36, y-46, x+36, y+62], fill=hexa(('#2f5d43', '#23405a', '#6b2a30')[i])); d.ellipse([x-24, y-72, x+24, y-34], fill=hexa('#1d1520')); d.line([x, y-40, x, y+60], fill=hexa('#1d1520'), width=6)
            d.rectangle([x-40, y+84, x+40, y+98], fill=hexa('#efe6cc'))
    return im


def terrario_chico(suelo, aire, planta, w=512, h=320):
    im = Image.new('RGB', (w, h), hexa(aire[0])); d = ImageDraw.Draw(im); d.ellipse([60, -200, w-60, 190], fill=hexa(aire[1])); d.ellipse([150, -160, w-150, 110], fill=hexa(aire[2]))
    x = np.linspace(0, w, 40); d.polygon([(0, h)]+list(zip(x, 250+14*np.sin(x/50)))+[(w, h)], fill=hexa(suelo))
    for X in (70, 190, 330, 430):
        a = rng.uniform(70, 150); d.line([X, 265, X, 265-a], fill=hexa(planta), width=30); d.ellipse([X-15, 250-a, X+15, 280-a], fill=hexa(planta)); d.line([X, 230, X+34, 225, X+34, 190], fill=hexa(planta), width=16, joint='curve')
    return im


def todas():
    return dict(madera=veta(1024, 512, ['#40291f', '#4d3226', '#5b3d2d'], '#1a1013', 50), clara=veta(1024, 512, ['#6b4a33', '#7c5839', '#8c6743'], '#2f1c18', 44),
        piso=piso(), sombrero=sombrero(), manta=manta(), alfombra=alfombra(), banda=cartel_banda(), cielo=cartel_cielo(), ronin=cartel_ronin(), insectos=insectos(),
        desierto=terrario_chico('#8a5a2c', ('#7a4a1c', '#c47e2a', '#f0b850'), '#3a2417'), selva=terrario_chico('#1f3a2a', ('#1d4a3c', '#2f7a58', '#6cc088'), '#0f2219'), violeta=terrario_chico('#2a1c4a', ('#2c1c58', '#5434a0', '#8a62e0'), '#150d2a'))


if __name__ == '__main__':
    import sys
    for n, i in todas().items(): i.save(f'{sys.argv[1]}/{n}.png')
