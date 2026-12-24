"""Pinta las texturas del terrario del escorpion (comic oscuro). Uso: python pintura.py CARPETA
Colores planos con borde duro, trazos de tinta con principio y fin, y zonas lisas para descansar."""
import sys, numpy as np
from math import pi, cos, sin
from PIL import Image, ImageDraw
out = sys.argv[1]
rng = np.random.default_rng(23)
S = 2  # se pinta al doble y se achica, para que los bordes queden limpios


def ruido(w, h, sx, sy):
    """ruido suave que se repite sin costura, de 0 a 1 (sx, sy: tamano de mancha en pixeles)"""
    f = np.fft.rfft2(rng.standard_normal((h, w)).astype('f4'))
    f *= np.exp(-2*(pi*np.fft.fftfreq(h)[:, None]*sy)**2 - 2*(pi*np.fft.rfftfreq(w)[None]*sx)**2)
    n = np.fft.irfft2(f, s=(h, w))
    return np.clip(.5 + (n-n.mean())/n.std()*.2, 0, 1)


def hexa(c): return tuple(int(c[i:i+2], 16) for i in (1, 3, 5))
def tonos(n, cortes, colores): return np.array([hexa(c) for c in colores], 'uint8')[np.digitize(n, cortes)]


def guardar(im, nombre):
    im.resize((im.width//S, im.height//S), Image.LANCZOS).save(f'{out}/{nombre}.png')


def trazo(d, pts, ancho, color, w=0):
    """pincelada que arranca y termina en punta; con w, se repite del otro lado de la costura"""
    p = np.array(pts, float); t = np.gradient(p, axis=0); n = np.c_[-t[:, 1], t[:, 0]]
    n /= np.linalg.norm(n, axis=1)[:, None] + 1e-6
    g = ancho*np.sin(np.linspace(0, pi, len(p)))[:, None]**.7/2
    borde = np.r_[p+n*g, (p-n*g)[::-1]]
    for dx in ((-w, 0, w) if w else (0,)):
        d.polygon([(x+dx, y) for x, y in borde], fill=color)


def onda(x, y, largo, amp, n=14, fase=None):
    f = rng.uniform(0, 6.28) if fase is None else fase
    s = np.linspace(0, 1, n)
    return np.c_[x+s*largo, y+amp*np.sin(s*4.2+f)]


def corteza(w=2048*S, h=1024*S):
    """corteza de tronco seco: placas largas separadas por grietas; u a lo largo"""
    n = ruido(w, h, 190*S, 13*S)
    im = Image.fromarray(tonos(n, [.33, .60], ['#74492f', '#9a6640', '#b98355'])); d = ImageDraw.Draw(im)
    nudos = [(330*S, 300*S, 62*S), (1290*S, 700*S, 80*S), (1760*S, 190*S, 44*S)]
    def desvia(p):   # las grietas esquivan los nudos
        p = p.copy()
        for x, y, r in nudos:
            dx, dy = p[:, 0]-x, p[:, 1]-y
            p[:, 1] += np.sign(dy+.1)*r*1.25*np.exp(-(dx/(r*2.1))**2 - (dy/(r*1.7))**2)
        return p
    for i in range(170):
        y = rng.uniform(0, h); L = rng.uniform(180, 900)*S; g = rng.choice([4, 7, 13], p=[.5, .35, .15])*S
        p = desvia(onda(rng.uniform(0, w), y, L, rng.uniform(4, 16)*S, 40))
        trazo(d, p, g, hexa('#1c1118'), w)
        if g > 5*S: trazo(d, p[4:-8]+[0, g*.75], g*.35, hexa('#dcae78'), w)
    for x, y, r in nudos:
        for k, c in ((1.0, '#1c1118'), (.86, '#97694a'), (.66, '#1c1118'), (.56, '#7a5238'), (.34, '#1c1118')):
            a = np.linspace(0, 2*pi, 40); rr = r*k*(1+.06*np.sin(a*3+k*5))
            d.polygon(list(zip(x+1.5*rr*np.cos(a), y+rr*np.sin(a))), fill=hexa(c))
    guardar(im, 'corteza')


def corte(w=512*S):
    """punta cortada: anillos"""
    y, x = np.mgrid[0:w, 0:w]/w-.5; a = np.arctan2(y, x)
    r = np.hypot(x, y)*(1+.05*np.sin(a*3+1)+.03*np.sin(a*5))
    f = (r*2)**.85*7.2
    n = np.where(r > .46, 0, np.where(f % 1 < .17, 1, np.where((f.astype(int)) % 2, 2, 3)))
    im = Image.fromarray(np.array([hexa(c) for c in ('#5a3a2a', '#6b4229', '#c89a63', '#d9b079')], 'uint8')[n]); d = ImageDraw.Draw(im)
    for a0 in (.4, 2.3, 3.9, 5.2):
        s = np.linspace(.06, .42, 9)*w
        trazo(d, np.c_[w/2+s*np.cos(a0+s/w*.3), w/2+s*np.sin(a0+s/w*.3)], 9*S, hexa('#1c1118'))
    guardar(im, 'corte')


def tabla(nombre, base, tinta, w=1024*S, h=512*S, cuantas=46):
    n = ruido(w, h, 210*S, 11*S)
    im = Image.fromarray(tonos(n, [.35, .64], base)); d = ImageDraw.Draw(im)
    for i in range(cuantas):
        trazo(d, onda(rng.uniform(0, w), rng.uniform(0, h), rng.uniform(120, 620)*S, rng.uniform(2, 9)*S, 24), rng.choice([2.5, 5])*S, hexa(tinta), w)
    guardar(im, nombre)


def piedra(w=1024*S):
    """costado de roca: capas de distinto alto con filo claro arriba y grietas sueltas"""
    im = Image.new('RGB', (w, w), hexa('#8f6f55')); d = ImageDraw.Draw(im); xs = np.arange(0, w+1, 4)
    ys = np.cumsum(np.r_[0, rng.choice([.05, .08, .13, .19], 14)]); ys = ys[ys < .94]*w
    col = ['#8f6f55', '#a8825f', '#7b5c4b', '#b89169']
    bordes = [(y, (ruido(w, 4, 60*S, 1)[0]-.5)*60*S) for y in ys]
    ult = -1
    for y, m in bordes:
        k = int(rng.choice([i for i in range(4) if i != ult])); ult = k
        yy = y+m[xs % w]
        d.polygon([(0, w)]+list(zip(xs, yy))+[(w, w)], fill=hexa(col[k]))
        for _ in range(5):          # la linea de tinta entre capas se corta
            i0 = int(rng.integers(0, len(xs)-90)); i1 = i0+int(rng.integers(40, 90))
            trazo(d, np.c_[xs[i0:i1:4], yy[i0:i1:4]], rng.uniform(5, 13)*S, hexa('#1d1520'))
            trazo(d, np.c_[xs[i0:i1:4], yy[i0:i1:4]+13*S], 5*S, hexa('#d6b488'))
    for _ in range(12):
        x, y = rng.uniform(0, w, 2); p = [(x, y)]
        for _ in range(5): x += rng.uniform(-26, 26)*S; y += rng.uniform(18, 46)*S; p.append((x, y))
        trazo(d, p, 9*S, hexa('#1d1520'), w)
    guardar(im, 'piedra')
    n = ruido(w, w, 75*S, 48*S)
    im = Image.fromarray(tonos(n, [.36, .66], ['#a07a5a', '#b89169', '#cba67c'])); d = ImageDraw.Draw(im)
    for _ in range(9):
        x, y = rng.uniform(0, w, 2); a = rng.uniform(0, 6.28); p = [(x, y)]
        for _ in range(7): a += rng.uniform(-.7, .7); x += cos(a)*38*S; y += sin(a)*38*S; p.append((x, y))
        trazo(d, p, 9*S, hexa('#1d1520'), w)
    guardar(im, 'piedra_arriba')


def cactus(w=512*S, h=1024*S):
    """una costilla cada w/4: valle oscuro, lomo claro y espinas en el lomo"""
    a = np.zeros((h, w, 3), 'uint8'); u = (np.arange(w)/w*4) % 1
    m = (ruido(w, h, 5*S, 60*S)-.5)*.16
    a[:] = tonos(np.abs(u[None]-.5)+m, [.10, .30, .41], ['#86b566', '#568a4e', '#386443', '#16261f'])
    im = Image.fromarray(a); d = ImageDraw.Draw(im)
    for c in range(4):
        for k in range(8):
            x, y = (c+.5)*w/4, (k+.5*(c % 2)+.3)*h/8
            for g in (-2.7, -2.1, -1.57, -1.0, -.4): trazo(d, [(x, y), (x+cos(g)*17*S, y+sin(g)*17*S), (x+cos(g)*36*S, y+sin(g)*36*S)], 6*S, hexa('#f3e6bd'))
            d.ellipse([x-7*S, y-6*S, x+7*S, y+6*S], fill=hexa('#c7a45e'))
    guardar(im, 'cactus')


def nopal(w=512*S):
    """una paleta entera: manchas y espinas sueltas en tresbolillo"""
    im = Image.fromarray(tonos(ruido(w, w, 60*S, 60*S), [.42], ['#3f7a4d', '#5b9c60'])); d = ImageDraw.Draw(im)
    for f in range(7):
        for c in range(6):
            x, y = (c+.5+.5*(f % 2)+rng.uniform(-.12, .12))*w/6.5, (f+.5)*w/7
            for g in (-2.4, -1.57, -.7): trazo(d, [(x, y), (x+cos(g)*14*S, y+sin(g)*14*S), (x+cos(g)*30*S, y+sin(g)*30*S)], 6*S, hexa('#f3e6bd'))
            d.ellipse([x-6*S, y-5*S, x+6*S, y+5*S], fill=hexa('#20402f'))
    guardar(im, 'nopal')


def paja(w=2048*S, h=512*S):
    """sombrero: u da la vuelta, v va de la punta (0) al borde (1)"""
    a = np.zeros((h, w, 3), 'uint8'); v = np.linspace(0, 1, h)
    hebra = np.repeat(rng.integers(0, 2, 64), w//64)
    fila = (v*9).astype(int)
    k = hebra[None] + 2*((fila[:, None] + np.arange(w)//(w//32)) % 2)
    a[:] = np.array([hexa(c) for c in ('#b98a45', '#cda158', '#a87838', '#dbb56c')], 'uint8')[k]
    im = Image.fromarray(a); d = ImageDraw.Draw(im)
    for i in range(64):                        # hebras: tinta que nace y muere
        x = i*w/64; y0 = rng.uniform(.05, .6)*h
        trazo(d, [(x, y0), (x+2*S, y0+h*.15), (x, min(h, y0+rng.uniform(.25, .6)*h))], rng.choice([3, 5, 8])*S, hexa('#3a2018'))
    for r in (.30, .52, .74, .93):             # costuras en redondo
        for i in range(64):
            if rng.random() < .82: x = i*w/64; trazo(d, [(x+3*S, r*h), (x+16*S, r*h-6*S), (x+30*S, r*h)], 9*S, hexa('#5b3420'))
    guardar(im, 'paja')


def fondo(w=4096, h=768, cielo=640):
    """lamina del fondo, como las que traen los terrarios: desierto de noche con la luna verde.
    cielo: cuanto cielo liso lleva encima del dibujo (la pared mide 52 x 18)"""
    w, h = w*S, h*S
    im = Image.new('RGB', (w, h), hexa('#132129')); d = ImageDraw.Draw(im); q = h/768
    mx, my, R = .315*w, .47*h, 235*q
    halos = ((610, '#172a30'), (460, '#1f3835'), (335, '#2f4d3a'))
    for r, c in halos:
        a = np.linspace(0, 2*pi, 120); rr = r*q*(1+.035*np.sin(a*5+r)+.02*np.sin(a*9))
        d.polygon(list(zip(mx+rr*np.cos(a), my+rr*np.sin(a))), fill=hexa(c))
    for _ in range(150):
        x, y = rng.uniform(0, w), rng.uniform(0, .6*h); r = rng.choice([1.2, 2, 3.4], p=[.6, .3, .1])*q
        if np.hypot(x-mx, y-my) > 480*q: d.polygon([(x-r*1.7, y), (x, y-r*1.7), (x+r*1.7, y), (x, y+r*1.7)], fill=hexa('#a9c08a'))
    luna = Image.new('L', (w, h)); ImageDraw.Draw(luna).ellipse([mx-R, my-R, mx+R, my+R], fill=255)
    n = ruido(w//4, h//4, 26, 20); man = Image.fromarray(tonos(n, [.62], ['#bfd63e', '#9db634'])).resize((w, h), Image.BICUBIC)
    im.paste(man, (0, 0), luna); d = ImageDraw.Draw(im)
    for x, y, L, g in ((.10, .30, .16, 34), (.27, .62, .12, 20), (.385, .25, .09, 15), (.55, .20, .2, 40), (.78, .36, .17, 30), (.92, .16, .1, 20)):   # nubes
        for k in range(3): trazo(d, onda(x*w+k*30*q, y*h+k*g*.6*q, L*w*(1-.2*k), 7*q, 30), g*q, hexa('#0e171f'))
    xs = np.linspace(0, w, 900)
    def mesa(cx, an, al, base):                # cerros de punta chata
        t = np.clip((an-np.abs(xs-cx*w)/w)/.018, 0, 1); return base-(t+.12*np.floor(t*2.5))*al
    lejos = np.full(900, .70)
    for c in ((.06, .055, .26), (.17, .02, .17), (.50, .06, .22), (.60, .025, .30), (.86, .07, .24), (.75, .015, .13)): lejos = np.minimum(lejos, mesa(*c, .70))
    d.polygon([(0, h)]+list(zip(xs, lejos*h))+[(w, h)], fill=hexa('#0f1a22'))
    for base, amp, c, filo in ((.76, .035, '#27413a', '#5d7d4c'), (.84, .03, '#182a2d', '#3f5f45'), (.93, .025, '#0c141b', '#2c4539')):
        f = rng.uniform(0, 6, 3); y = (base+amp*(np.sin(xs/w*9+f[0])+.6*np.sin(xs/w*21+f[1])))*h
        d.polygon([(0, h)]+list(zip(xs, y))+[(w, h)], fill=hexa(c))
        for i0 in range(20, 860, 130): trazo(d, np.c_[xs[i0:i0+90:6], y[i0:i0+90:6]+3*q], 9*q, hexa(filo))
    def cardon(x, y, al, c, filo):
        g = al*.13
        def palo(p, an):
            d.line(p, fill=hexa(c), width=int(an), joint='curve')
            for px, py in (p[0], p[-1]): d.ellipse([px-an/2, py-an/2, px+an/2, py+an/2], fill=hexa(c))
        palo([(x, y), (x, y-al)], g*1.5)
        palo([(x, y-al*.4), (x+al*.26, y-al*.42), (x+al*.27, y-al*.75)], g); palo([(x, y-al*.52), (x-al*.25, y-al*.54), (x-al*.26, y-al*.86)], g)
        s = 1 if mx > x else -1
        trazo(d, [(x+s*g*.55, y-al*.1), (x+s*g*.6, y-al*.5), (x+s*g*.5, y-al*1.0)], g*.28, hexa(filo))
    for x, y, al in ((.025, .97, 330), (.215, .93, 190), (.43, .95, 300), (.475, .90, 120), (.68, .96, 360), (.80, .92, 170), (.965, .96, 280)):
        cardon(x*w, y*h, al*q, '#090d13', '#6f9150')
    # el cielo de mas: los mismos halos, estrellas y un par de nubes, con su propio azar para no cambiar lo de abajo
    c0 = cielo*S; alta = Image.new('RGB', (w, h+c0), hexa('#132129')); d = ImageDraw.Draw(alta); az = np.random.default_rng(31)
    for r, c in halos:
        a = np.linspace(0, 2*pi, 120); rr = r*q*(1+.035*np.sin(a*5+r)+.02*np.sin(a*9))
        d.polygon(list(zip(mx+rr*np.cos(a), c0+my+rr*np.sin(a))), fill=hexa(c))
    for _ in range(170):
        x, y = az.uniform(0, w), az.uniform(0, c0); r = az.choice([1.2, 2, 3.4], p=[.6, .3, .1])*q
        if np.hypot(x-mx, y-c0-my) > 610*q: d.polygon([(x-r*1.7, y), (x, y-r*1.7), (x+r*1.7, y), (x, y+r*1.7)], fill=hexa('#a9c08a'))
    for x, y, L, g in ((.04, .55, .15, 30), (.47, .30, .18, 36), (.70, .72, .12, 22), (.86, .35, .10, 24)):
        for k in range(3): trazo(d, onda(x*w+k*30*q, y*c0+k*g*.6*q, L*w*(1-.2*k), 7*q, 30, fase=x*9+k), g*q, hexa('#0e171f'))
    alta.paste(im, (0, c0)); guardar(alta, 'fondo')


def habitacion(w=4096, h=1024):
    """el cuarto a oscuras donde esta la mesa, visto en redondo. Se repite sin costura"""
    w, h = w*S, h*S; q = h/1024
    im = Image.new('RGB', (w, h), hexa('#10161f')); d = ImageDraw.Draw(im); R = lambda x, y, a, b, c: d.rectangle([x*q, y*q, (x+a)*q, (y+b)*q], fill=hexa(c))
    for x in range(0, 4096, 256): R(x, 0, 5, 1024, '#0c1119')
    R(0, 820, 4096, 204, '#0a0d14')
    def ventana(x):
        R(x-16, 164, 452, 452, '#070a10'); R(x, 180, 420, 420, '#24403c')
        d.polygon([(p[0]*q, p[1]*q) for p in ((x, 600), (x, 470), (x+90, 440), (x+170, 505), (x+300, 420), (x+420, 480), (x+420, 600))], fill=hexa('#13242a'))
        R(x+202, 180, 16, 420, '#070a10'); R(x, 380, 420, 14, '#070a10')
        d.polygon([(p[0]*q, p[1]*q) for p in ((x-60, 140), (x+70, 140), (x+30, 420), (x-20, 660), (x-60, 660))], fill=hexa('#1b1722'))
        d.polygon([(p[0]*q, p[1]*q) for p in ((x+480, 140), (x+350, 140), (x+392, 420), (x+440, 660), (x+480, 660))], fill=hexa('#1b1722'))
    def estante(x, an, luces):
        R(x, 90, an, 730, '#07090f'); 
        for f in range(4):
            y = 112+f*178; R(x+14, y, an-28, 160, '#141a24'); X = x+24
            while X < x+an-60:
                t = rng.random()
                if (f, int((X-x)//230)) in luces and X < x+an-250:      # otro terrario, prendido
                    c = luces.pop((f, int((X-x)//230)))
                    R(X, y+34, 210, 126, '#05070b'); R(X+7, y+44, 196, 100, c[0]); R(X+7, y+122, 196, 28, c[1])
                    for k in range(4): bx = X+30+k*46; al = rng.uniform(25, 66); d.polygon([(bx*q, (y+124)*q), ((bx+12)*q, (y+124-al)*q), ((bx+30)*q, (y+124)*q)], fill=hexa(c[2]))
                    X += 232
                elif t < .8: a_ = rng.uniform(14, 34); al = rng.uniform(80, 140); R(X, y+160-al, a_, al, rng.choice(['#1f2836', '#2b2430', '#1a2f33', '#33292b'])); X += a_+4
                else: X += rng.uniform(30, 90)
    ventana(360); ventana(2480)
    estante(1080, 860, {(1, 1): ('#7c5a2a', '#4d3522', '#2c1f1c'), (2, 2): ('#2f5a4a', '#1f3a35', '#12221f')})
    estante(3240, 620, {(2, 0): ('#6d4a30', '#44301f', '#241a18')})
    guardar(im, 'habitacion')


def campos(w=512):
    """tres ruidos suaves en R, G y B para el dibujo de la arena"""
    Image.fromarray(np.stack([ruido(w, w, 34, 15), ruido(w, w, 46, 46), ruido(w, w, 9, 6)], -1).__mul__(255).astype('uint8')).save(f'{out}/campos.png')


# ---- lo que llego con los adornos
def laca(w=1024*S, h=512*S):
    """madera laqueada de rojo, saltada y con la madera a la vista; u a lo largo"""
    n = ruido(w, h, 120*S, 14*S); n2 = ruido(w, h, 26*S, 9*S)
    im = Image.fromarray(np.where((n2 > .70)[..., None], tonos(n, [.5], ['#6b4634', '#8a5d42']), tonos(n, [.34, .66], ['#8f2322', '#b5302a', '#cf4634']))); d = ImageDraw.Draw(im)
    for i in range(46): trazo(d, onda(rng.uniform(0, w), rng.uniform(0, h), rng.uniform(80, 420)*S, rng.uniform(2, 8)*S, 20), rng.choice([3, 6])*S, hexa('#2a0f16'), w)
    guardar(im, 'laca')


def escorpion_mon(d, cx, cy, r, c, fondo):
    """el emblema del Viejo Rey: un escorpion enroscado adentro de un aro"""
    P = lambda x, y: (cx+x*r, cy+y*r); O = lambda x, y, a, b, col=c: d.ellipse([*P(x-a, y-b), *P(x+a, y+b)], fill=col)
    O(0, 0, 1, 1); O(0, 0, .86, .86, fondo)
    for i, (x, y) in enumerate(((0, .02), (0, .17), (0, .31))): O(x, y, .20-.02*i, .105)
    O(0, -.13, .19, .13)
    for k, a in enumerate(np.linspace(1.5, -2.5, 9)): O(-.02+.0*k+.36*cos(a)*(1+.02*k), .13+.52*sin(a)*.75-.02*k, .085-.004*k, .085-.004*k) if k < 9 else None
    d.polygon([P(-.40, -.28), P(-.12, -.34), P(-.28, -.14)], fill=c)
    for s in (-1, 1):
        for k in range(3): trazo(d, [P(s*.15, .0+.12*k), P(s*.34, -.10+.14*k), P(s*.44, .10+.16*k)], .05*r, c)
        trazo(d, [P(s*.13, -.2), P(s*.36, -.34), P(s*.30, -.56)], .10*r, c); O(s*.27, -.60, .10, .13); d.polygon([P(s*.27, -.62), P(s*.20, -.80), P(s*.33, -.80)], fill=fondo)


def emblema(w=256*S):
    im = Image.new('RGB', (w, w), hexa('#241a1f')); escorpion_mon(ImageDraw.Draw(im), w/2, w/2, w*.42, hexa('#d8b05a'), hexa('#241a1f')); guardar(im, 'emblema')


def estandarte(w=512*S, h=1024*S):
    """tela roja vieja, desteñida abajo, con el emblema y un par de trazos de tinta"""
    n = ruido(w, h, 60*S, 90*S)+np.linspace(-.12, .16, h)[:, None]; im = Image.fromarray(tonos(n, [.40, .68], ['#8c1f26', '#a92b2c', '#bb4a3a'])); d = ImageDraw.Draw(im); t = hexa('#1a0d14')
    escorpion_mon(d, w*.5, h*.24, w*.38, t, hexa('#a92b2c'))
    for k, (y, an) in enumerate(((.50, .5), (.60, .62), (.73, .42), (.82, .55))): trazo(d, onda(w*(.5-an/2), y*h, an*w, 9*S, fase=k*1.7), rng.uniform(26, 44)*S, t)
    trazo(d, [(w*.52, h*.46), (w*.49, h*.62), (w*.51, h*.88)], 40*S, t)
    for _ in range(18): trazo(d, onda(rng.uniform(0, w*.7), rng.uniform(0, h), rng.uniform(40, 160)*S, 4*S), 4*S, hexa('#5e131d'))
    guardar(im, 'estandarte')


def dial(w=256*S):
    """termometro de aguja"""
    im = Image.new('RGB', (w, w), hexa('#e8dcbc')); d = ImageDraw.Draw(im); c = w/2
    for a0, a1, col in ((150, 230, '#5f8f9c'), (230, 300, '#8aa65a'), (300, 390, '#c4482f')): d.arc([w*.12, w*.12, w*.88, w*.88], a0, a1, fill=hexa(col), width=int(w*.075))
    for a in np.linspace(150, 390, 13)*pi/180: d.line([(c+cos(a)*w*.30, c+sin(a)*w*.30), (c+cos(a)*w*.375, c+sin(a)*w*.375)], fill=hexa('#1c1118'), width=5*S)
    d.ellipse([c-w*.05, c-w*.05, c+w*.05, c+w*.05], fill=hexa('#1c1118')); guardar(im, 'dial')


def agave(w=256*S):
    """una hoja: u de la base a la punta, v de borde a borde; verde grisaceo con el filo claro y puas"""
    y = np.abs(np.linspace(-1, 1, w))[:, None]; n = ruido(w, w, 40*S, 8*S)*.35; im = Image.fromarray(tonos(y+n-.17+0*n, [.30, .80], ['#7fa58a', '#567f73', '#c9c987'])); d = ImageDraw.Draw(im)
    for i in range(9):
        for s in (0, 1): x = (i+.6)*w/9; d.polygon([(x, s*w), (x+14*S, s*w), (x+5*S, s*w+(26 if s == 0 else -26)*S)], fill=hexa('#3a2018'))
    guardar(im, 'agave')


def barro(w=512*S, h=512*S):
    """ceramica: bandas de torno, una guarda pintada y rajaduras. u alrededor sale de los ejes de la pieza"""
    n = ruido(w, h, 90*S, 7*S); im = Image.fromarray(tonos(n, [.38, .66], ['#8e4a32', '#ad5f3d', '#c67a4e'])); d = ImageDraw.Draw(im)
    for _ in range(7):
        x, y = rng.uniform(0, w, 2); p = [(x, y)]
        for _ in range(6): x += rng.uniform(-30, 30)*S; y += rng.uniform(12, 40)*S; p.append((x, y))
        trazo(d, p, 7*S, hexa('#2a1418'), w)
    guardar(im, 'barro')


ADORNOS = [laca, emblema, estandarte, dial, agave, barro]
if __name__ == '__main__':          # el jardin del sapo usa estas mismas herramientas
    if len(sys.argv) > 2 and sys.argv[2] == 'adornos':          # solo lo nuevo
        for f in ADORNOS: f()
        sys.exit()

    corteza(); corte(); piedra(); cactus(); nopal(); paja(); fondo(); habitacion(); campos()
    tabla('tabla', ['#a87848', '#bf8d58', '#cfa168'], '#3b2219')
    tabla('marco', ['#40261d', '#533226', '#64402e'], '#170d12', cuantas=70)
    for f in ADORNOS: f()
