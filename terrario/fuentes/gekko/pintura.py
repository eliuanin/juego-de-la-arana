"""Pinta las texturas del puesto de guardia de Yamori y el mapa de su piso.
Uso: python pintura.py juego/terrarios/gekko LETRA.ttf
La letra es Yuji Syuku (libre, github.com/google/fonts, ofl/yujisyuku): no va en el repositorio, solo se pinta con ella.
Usa las herramientas de escorpion/pintura.py: colores planos con borde duro y trazos de tinta."""
import os, sys, numpy as np
from math import pi, cos, sin
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
import pintura as P
from pintura import S, ruido, hexa, tonos, trazo, guardar
P.out = out = sys.argv[1]; LETRA = sys.argv[2]; P.rng = rng = np.random.default_rng(88)
TINTA = '#1a1018'
letra = lambda t: ImageFont.truetype(LETRA, int(t))


def mano(d, x, y, r, giro, color):
    """la huella de un gekko: cinco dedos que terminan en yema ancha"""
    d.ellipse([x-r*.42, y-r*.42, x+r*.42, y+r*.42], fill=color)
    for a in (-1.35, -.68, 0, .68, 1.35):
        w = giro+a; c, s = cos(w), sin(w); q = r*(1.25 if abs(a) < 1 else 1.05)
        d.line([(x, y), (x+c*q, y+s*q)], fill=color, width=max(2, int(r*.26))); e = r*.27; d.ellipse([x+c*q-e, y+s*q-e, x+c*q+e, y+s*q+e], fill=color)


def papel():
    """ocho hojas de puerta corrediza, 4 x 2: 0 sana, 1 manchada, 2 remendada, 3 rota, 4 y 5 con huellas que suben, 6 arañada, 7 vieja"""
    W, H = 384*S, 640*S; T = Image.new('RGB', (W*4, H*2))
    for i in range(8):
        n = ruido(W, H, 70*S, 90*S)*.7+ruido(W, H, 14*S, 30*S)*.3; base = ['#cfc6ac', '#ddd5bd', '#e8e1cb'] if i != 7 else ['#b3a582', '#c2b592', '#cfc3a2']
        im = Image.fromarray(tonos(n, [.36, .60], base)); d = ImageDraw.Draw(im)
        for _ in range(60): x, y = rng.uniform(0, W), rng.uniform(0, H); a = rng.uniform(0, 6.3); trazo(d, [(x, y), (x+cos(a)*14*S, y+sin(a)*14*S), (x+cos(a+.4)*26*S, y+sin(a+.4)*26*S)], 1.6*S, hexa('#b9ac8b'))   # fibras
        cw, ch = W/4, H/8                                                             # los huecos de la reja
        if i in (1, 7):                                                               # humedad
            for _ in range(2):
                x, y, r = rng.uniform(.2, .8)*W, rng.uniform(.55, .95)*H, rng.uniform(60, 110)*S; a = np.linspace(0, 2*pi, 50); q = r*(1+.16*np.sin(a*3+x)+.09*np.sin(a*7+y))
                for k, c in ((1, '#a08d66'), (.94, '#c4b78f')): d.polygon(list(zip(x+q*k*np.cos(a), y+q*k*.7*np.sin(a))), fill=hexa(c))
        if i in (2, 5):                                                               # hojas cambiadas y remiendos
            for cx, cy, c in ((1, 2, '#f4eedb'), (3, 5, '#b8a67c'), (0, 6, '#f4eedb')): d.rectangle([cx*cw, cy*ch, (cx+1)*cw, (cy+1)*ch], fill=hexa(c))
            for _ in range(4):
                x, y = rng.uniform(.1, .85)*W, rng.uniform(.1, .9)*H; r = rng.uniform(16, 26)*S; a = rng.uniform(0, 1); d.polygon([(x+r*cos(a+k*pi/2), y+r*sin(a+k*pi/2)) for k in range(4)], fill=hexa('#f4eedb'), outline=hexa('#8f7d58'), width=2*S)
        if i in (3, 6):                                                               # agujeros: por ahi se ve la noche
            for cx, cy in ((1, 3), (2, 5)) if i == 3 else ((2, 2),):
                x, y = (cx+.5)*cw, (cy+.5)*ch; n = 11; a = np.linspace(0, 2*pi, n, endpoint=False)+rng.uniform(0, 1); q = np.where(np.arange(n) % 2, .22, .46)*rng.uniform(.8, 1.1, n)
                V = [(x+k*cos(b)*cw, y+k*sin(b)*ch) for k, b in zip(q, a)]; d.polygon(V, fill=hexa('#121526'))
                for j in range(0, n-1, 3): u, v = np.array(V[j]), np.array(V[(j+2) % n]); m = (u+v)/2; d.polygon([tuple(u), tuple(v), tuple(m+(m-[x, y])*.7)], fill=hexa('#f4eedb'), outline=hexa('#6f6045'), width=2*S)
        if i in (4, 5):                                                               # huellas que trepan
            for k in range(6): t = k/5; lado = -1 if k % 2 else 1; mano(d, W*(.48+.14*sin(t*3+i)+lado*.15), H*(.93-.80*t), 24*S, -pi/2+lado*.35, hexa('#7d6b55') if i == 4 else hexa('#8f7e64'))
        if i == 6:                                                                    # cuatro uñas de arriba abajo
            for k in range(4): x = W*(.2+.13*k); trazo(d, [(x, H*.34), (x+30*S, H*.5), (x+24*S, H*.66), (x+56*S, H*.84)], 11*S, hexa('#121526')); trazo(d, [(x+8*S, H*.36), (x+38*S, H*.5), (x+32*S, H*.66)], 3*S, hexa('#f4eedb'))
        T.paste(im, ((i % 4)*W, (i//4)*H))
    guardar(T, 'papel')


def noches(w=1024*S, h=1024*S):
    """tablones donde anoto las noches de guardia, de a cinco: el caracter de contar de los japoneses"""
    n = ruido(w, h, 9*S, 260*S); im = Image.fromarray(tonos(n, [.36, .62], ['#4a3026', '#5b3b2d', '#6b4735'])); d = ImageDraw.Draw(im); q = 5
    for i in range(q):
        x = i*w/q; d.rectangle([x-3*S, 0, x+3*S, h], fill=hexa(TINTA))
        for _ in range(9): X = x+rng.uniform(16, w/q/S-16)*S; y = rng.uniform(0, h*.8); trazo(d, [(X, y), (X+4*S, y+80*S), (X-3*S, y+rng.uniform(130, 260)*S)], 3*S, hexa('#3a241e'))
    c, m = hexa('#e2cfa6'), 0
    for fila in range(13):
        for col in range(20):
            if fila == 12 and col > 11: continue
            x, y = (col+.5+rng.uniform(-.07, .07))*w/20, (fila+.55+rng.uniform(-.07, .07))*h/13.2; t = 17*S*rng.uniform(.85, 1.1); g = 4.4*S; corte = 5 if (fila, col) != (12, 11) else 3
            for a in [((-1, -1), (1, -1)), ((0, -1), (0, 1)), ((0, 0), (.9, 0)), ((-.62, 0), (-.62, 1)), ((-1.15, 1), (1.15, 1))][:corte]:
                (x0, y0), (x1, y1) = a; j = rng.uniform(-2, 2, 4)*S; A, B = np.array([x+x0*t+j[0], y+y0*t+j[1]]), np.array([x+x1*t+j[2], y+y1*t+j[3]]); trazo(d, [A, (A+B)/2, B], g*1.7, hexa('#2a1814')); trazo(d, [A, (A+B)/2-[0, S], B], g, c)
    guardar(im, 'noches')


NOMBRES = '石田 森 黒田 井上 松永 大谷 片桐 本多 島 真田 小西 明石 後藤 木村 長宗 毛利 塙 薄田 山口 平野 堀 速水 郡 渡辺 大野 内藤 青木 伊東 赤座 槇島 仙石 南条 織田 氏家 増田 平塚 戸田 山川 北川 村井 中島 野村 丹羽'.split()
def placas(w=1536*S, h=768*S):
    """el tablero de pasar lista: una tablita por soldado. El que no vuelve se da vuelta. Queda uno: 守宮, gekko"""
    im = Image.new('RGB', (w, h), hexa('#2a1a1c')); d = ImageDraw.Draw(im); C, F = 14, 3; k = 0
    for f in range(F):
        for c in range(C):
            x, y = (c+.5)*w/C, (f+.5)*h/F; W, H = w/C*.40, h/F*.42; vive = (f, c) == (1, 8); falta = (f, c) in ((0, 11), (2, 4))
            d.ellipse([x-5*S, y-H-14*S, x+5*S, y-H-4*S], fill=hexa('#c79a3c'))
            if falta: continue
            a = rng.normal(0, .022) if (f, c) != (2, 9) else .3; R = lambda u, v: (x+u*W*cos(a)-v*H*sin(a), y-H+(v+1)*H*cos(a)+u*W*sin(a))
            pal = ('#e9d6a4', '#fbeec6') if vive else [('#5a3a2e', '#6e4938'), ('#63402f', '#79523d'), ('#503530', '#644238')][int(rng.integers(3))]
            d.polygon([R(-1, -1), R(1, -1), R(1, 1), R(-1, 1)], fill=hexa(pal[0]), outline=hexa(TINTA), width=4*S); d.polygon([R(-.86, -.93), R(-.5, -.93), R(-.5, .93), R(-.86, .93)], fill=hexa(pal[1]))
            if vive:
                for j, l in enumerate('守宮'): d.text((x, y-H*.42+j*H*.88), l, font=letra(74*S), fill=hexa(TINTA), anchor='mm')
            else:
                n = NOMBRES[k % len(NOMBRES)]; k += 1; col = hexa('#a3352f') if rng.random() < .55 else hexa('#31201c')
                for j, l in enumerate(n): d.text((x, y-H*.42+j*H*.88 if len(n) > 1 else y), l, font=letra(56*S), fill=col, anchor='mm')
    guardar(im, 'placas')


def escudo(d, x, y, r, c, fondo):
    """la media luna del castillo sobre las tres barras de su puerta. Es la del casco"""
    d.ellipse([x-r, y-r, x+r, y+r], fill=c); d.ellipse([x-r*.80, y-r*1.22, x+r*.80, y+r*.38], fill=fondo)
    for k in (-1, 0, 1): d.rectangle([x+k*r*.42-r*.11, y-r*.62+abs(k)*r*.10, x+k*r*.42+r*.11, y+r*.12], fill=c)


def techo(w=512*S):
    """los cuadros pintados del cielorraso, 2 x 2: escudo, ola, el mismo escudo ahumado por el farol, y madera"""
    T = Image.new('RGB', (w*2, w*2)); oro, azul = '#b98f3e', '#26304f'
    for i in range(4):
        n = ruido(w, w, 200*S, 12*S); im = Image.fromarray(tonos(n, [.36, .62], [['#1f2743', '#26304f', '#2d385a'], ['#6e2a2c', '#7c3232', '#883a37'], ['#1f2743', '#26304f', '#2d385a'], ['#4a3026', '#583a2c', '#664534']][i])); d = ImageDraw.Draw(im)
        if i < 3: d.ellipse([w*.09, w*.09, w*.91, w*.91], outline=hexa(oro), width=9*S)
        if i in (0, 2): escudo(d, w/2, w*.53, w*.29, hexa(oro), hexa(azul))
        if i == 1:
            for y0 in (.40, .55, .70):
                for x0 in np.arange(.2, .85, .2):
                    r = w*.10
                    if (x0-.5)**2+(y0-.5)**2 < .10:
                        for k in (1, .66, .33): d.pieslice([w*x0-r*k, w*y0-r*k, w*x0+r*k, w*y0+r*k], 180, 360, fill=hexa('#7c3232') if k == .66 else hexa(oro))
        a = np.array(im)
        if i == 2:
            y, x = np.mgrid[0:w, 0:w]/w-.5; q = np.hypot(x-.05, y+.03)+(ruido(w, w, 50*S, 50*S)-.5)*.35; a[q < .34] = (a[q < .34]*.45).astype('uint8'); a[q < .20] = hexa('#140e14')
        else: a[ruido(w, w, 26*S, 26*S) > .80] = hexa('#3f2a24')                   # pintura saltada
        T.paste(Image.fromarray(a), ((i % 2)*w, (i//2)*w))
    guardar(T, 'techo')


def bandera(w=384*S, h=1024*S):
    n = ruido(w, h, 30*S, 190*S); im = Image.fromarray(tonos(n, [.34, .62], ['#3b1220', '#5a1a28', '#6c2230'])); d = ImageDraw.Draw(im); c = hexa('#cdbb92')
    escudo(d, w/2, h*.24, w*.31, c, hexa('#5a1a28'))
    for j, l in enumerate('最後番'): d.text((w/2, h*(.47+.15*j)), l, font=letra(150*S), fill=c, anchor='mm')
    a = np.array(im); a[ruido(w, h, 14*S, 40*S) > .84] = hexa('#3b1220'); guardar(Image.fromarray(a), 'bandera')


def yeso(w=1024*S):
    """revoque de barro de la pared de la ventana: azul de noche, cachado, con la paja asomando"""
    n = ruido(w, w, 80*S, 60*S)*.65+ruido(w, w, 16*S, 16*S)*.35; a = tonos(n, [.38, .58], ['#5a6078', '#696f86', '#777d92']); m = ruido(w, w, 48*S, 40*S); a[m > .80] = hexa('#3c4058'); a[m > .815] = hexa('#8a7358')
    im = Image.fromarray(a); d = ImageDraw.Draw(im)
    for _ in range(9):
        x, y = rng.uniform(0, w, 2); q = [(x, y)]
        for _ in range(6): x += rng.uniform(-40, 40)*S; y += rng.uniform(20, 60)*S; q.append((x, y))
        trazo(d, q, 6*S, hexa('#2a2c40'), w)
    guardar(im, 'yeso')


def vidrio_puerta(w=384*S, h=512*S):
    """el vidrio esmerilado de la puerta de calle: la luna, el farol de la vereda y una rama"""
    y, x = np.mgrid[0:h, 0:w]; r = np.hypot((x-w*.66)/w, (y-h*.30)/h*1.33)+(ruido(w, h, 9*S, 9*S)-.5)*.05; im = Image.fromarray(tonos(r, [.085, .2, .36, .56], ['#fff3cf', '#f0c98a', '#a9b9d0', '#7f97bd', '#5d769f'])); d = ImageDraw.Draw(im)
    for p, g in (([(0, .50), (.25, .40), (.5, .42), (.8, .28)], 20), ([(.3, .41), (.42, .25), (.5, .1)], 12), ([(.55, .40), (.7, .5), (.9, .52)], 10)): trazo(d, [(a*w, b*h) for a, b in p], g*S, hexa('#33456b'))
    for _ in range(46): a = rng.uniform(0, .95); X, Y = a*w, (.47-.2*a+rng.normal(0, .07))*h; q = rng.uniform(9, 20)*S; d.ellipse([X-q, Y-q*.55, X+q, Y+q*.55], fill=hexa('#3f547d'))
    guardar(im, 'vidrio_puerta')


# ---- el mapa del piso visto de arriba, 48 x 38: rojo = quemado, verde = gastado de tanto rondar, azul = arañazos
def piso(K=24):
    w, h = 48*K, 38*K; y, x = np.mgrid[0:h, 0:w]; X, Z = x/K-24, y/K-19; n = ruido(w, h, 34, 34)-.5; n2 = ruido(w, h, 9, 9)-.5
    q = (np.abs(X/15.6)**3+np.abs(Z/9.8)**3)**(1/3); G = np.clip(1.25-np.abs(q-1+n*.10)/.095, 0, 1)
    R = np.zeros((h, w))
    for cx, cz, r in ((-9.5, 4.2, 1.2), (6.4, 7.6, .8), (12.6, -3.6, 1.4), (-3.2, -8.8, .7), (-15.2, -5.8, .8), (17.4, 8.4, .9)): R = np.maximum(R, np.clip(1.5-np.hypot(X-cx, Z-cz)/r+n*.9+n2*.5, 0, 1)*.99)
    b = Image.new('L', (w*2, h*2)); d = ImageDraw.Draw(b); k = np.random.default_rng(5)
    for _ in range(9):
        cx, cz, a = k.uniform(-17, 17), k.uniform(-11, 11), k.uniform(0, 6.3)
        for j in (-1.5, -.5, .5, 1.5): p = np.array([(cx+24-sin(a)*j*.34, cz+19+cos(a)*j*.34)])+np.c_[cos(a)*np.linspace(0, 2.2, 6)-sin(a)*.12*np.linspace(0, 2.2, 6)**2, sin(a)*np.linspace(0, 2.2, 6)+cos(a)*.12*np.linspace(0, 2.2, 6)**2]; trazo(d, p*K*2, 5, 255)
    B = np.asarray(b.resize((w, h), Image.LANCZOS)); Image.fromarray(np.stack([(gaussian_filter(R, 1)*255).astype('uint8'), (gaussian_filter(G, 1.5)*255).astype('uint8'), B], -1)).save(f'{out}/piso.png')


if __name__ == '__main__':
    for f in (papel, noches, placas, techo, bandera, yeso, vidrio_puerta, piso): f(); print(f.__name__)
