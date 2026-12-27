"""Los colores de Kiyohime: paleta jade y cobre, elegida por DrSaper."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
import piezas_kiyohime as Z

HUESO, PANZA, MANCHA, PALIDA = (244, 239, 228), (250, 240, 216), (24, 50, 52), (222, 211, 190)
JADE, JADE_OSCURO, COBRE, COBRE_CLARO, COBRE_OSCURO = (26, 158, 140), (15, 92, 88), (217, 124, 65), (246, 168, 104), (122, 62, 36)
OJO, OJO_CLARO, MASCARA, ACENTO = (240, 130, 50), (255, 186, 104), (196, 108, 58), (40, 176, 154)
LISOS = dict(boca=(178, 82, 84), garganta=(72, 24, 36), diente=(250, 240, 214), lengua=(28, 44, 48), cordon=COBRE, cobre=(206, 122, 70), cobre_oscuro=COBRE_OSCURO, negro=(26, 24, 30))
azar = np.random.default_rng(11)


def mezclar(A, mascara, color, cuanto): A[mascara] = A[mascara] * (1 - cuanto) + np.array(color, np.float32) * cuanto
def suavizado(P, n=80): P = np.array(P + [P[0]], float); return [tuple(q) for q in CubicSpline(np.arange(len(P)), P, bc_type='periodic')(np.linspace(0, len(P) - 1, n))]


def cuerpo():
    W, H = 1024, 7680; e = H / Z.LARGO; im = Image.new('RGB', (W, H), HUESO); d = ImageDraw.Draw(im); d.rectangle([.615 * W, 0, .885 * W, H], fill=PANZA)
    def pol(P, c):                                                    # u: vuelta al cuerpo (.25 lomo, .75 panza); m: metros
        for q in (-W, 0, W): d.polygon([(u * W + q, m * e) for u, m in P], fill=c)
    m, i = 3.5, 0
    while m < 76:                                                     # manchas de bordes rectos, una por lado, corridas; se achican hacia la cola
        fino = np.interp(m, [0, 60, 78], [1, 1, .5]); paso = 1.95 * fino; al = paso * azar.uniform(.62, .84)
        for s in (-1, 1):
            u0, an, y = .25 - s * .02, azar.uniform(.20, .275), m + (paso * .30 if s > 0 else 0); pol([(u0, y), (u0 + s * an * .55, y + al * .10), (u0 + s * an, y + al * .34), (u0 + s * an * .88, y + al * .76), (u0 + s * an * .46, y + al), (u0, y + al * .82)], MANCHA)
            cu, cy, r = u0 + s * an * .64, y + al * .53, an * .20
            for k, c in ((1, PALIDA), (.38, MANCHA)): pol([(cu - r * k, cy), (cu, cy - al * .20 * k), (cu + r * k, cy), (cu, cy + al * .20 * k)], c)
        if i % 3 == 1: y = m + paso * .55; pol([(.25, y - .16 * fino), (.27, y), (.25, y + .16 * fino), (.23, y)], ACENTO)
        m += paso; i += 1
    y = 76.4
    while y < Z.LARGO: d.rectangle([0, y * e, W, (y + .34) * e], fill=MANCHA); y += .72
    A = np.asarray(im, np.float32).copy(); yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); p, q = W / 30, .40 * e; r1, r2 = (xx / p + yy / q) % 1, (xx / p - yy / q) % 1; osc = A.sum(2) < 200
    panza = (xx > .615 * W) & (xx < .885 * W); lin = ((np.minimum(r1, 1 - r1) < .05) | (np.minimum(r2, 1 - r2) < .05)) & ~panza
    mezclar(A, lin & ~osc, (150, 138, 120), .55); mezclar(A, lin & osc, (62, 104, 102), .55)
    v = (yy / e / .42 + .10 * np.cos((xx / W - .75) * 2 * np.pi * 3)) % 1; mezclar(A, panza & (v < .09), (190, 172, 140), .8); mezclar(A, (np.abs(xx / W - .615) < .004) | (np.abs(xx / W - .885) < .004), (190, 172, 140), .6)
    return A


def cabeza():
    n = 2048; M = Z.CABEZA; yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); m = yy / n * M; u = xx / n; im = Image.new('RGB', (n, n), HUESO); d = ImageDraw.Draw(im); L = lambda k: float(Z.LABIO(k)) / (2 * np.pi)
    def par(P, c, lados=(1, -1)):                                    # ub: desde el lomo hacia cada lado, en vueltas
        for s in lados:
            for q in (-n, 0, n): d.polygon([((.25 + s * a) * n + q, k / M * n) for a, k in P], fill=c)
    par([(.36, 0), (.36, M), (.51, M), (.51, 0)], PANZA)
    # la corona: punta de flecha hacia el hocico, y una gema de jade
    par([(-.001, .55), (.020, .86), (.030, 1.38), (.078, 1.90), (.056, 2.28), (.104, 2.85), (.085, M), (-.001, M)], MANCHA); par([(-.001, 1.58), (.020, 1.90), (-.001, 2.32)], ACENTO); par([(-.001, 1.76), (.009, 1.92), (-.001, 2.12)], (150, 232, 210))
    # el antifaz: del hocico al ojo, y del ojo a la nuca
    par([(.150, .30), (.158, .72), (.140, .98), (.128, 1.30), (.136, 1.62), (.165, 2.05), (.150, 2.8), (.160, M), (.232, M), (.222, 2.85), (.238, 2.2), (.214, 1.62), (.216, 1.0), (.196, .60), (.176, .30)], MANCHA)
    A = np.asarray(im, np.float32).copy(); osc = A.sum(2) < 200
    # escamas: chiquitas en el hocico y más grandes atrás
    pts = []; k = .10
    while k < M + .2:
        t = np.interp(k, [0, .8, 2.2, M], [.13, .15, .21, .27]); per = 2 * np.pi * float(Z.ANCHO(min(k, M))) * .9 + .01; c = max(6, int(per / t)); a = (np.arange(c) + .5 * (len(pts) % 2)) / c; pts.append(np.stack([a + azar.normal(0, .06, c) / c, np.full(c, k) + azar.normal(0, .06 * t, c)], 1)); k += t * .84
    pts = np.vstack(pts); pts = np.vstack([pts + [q, 0] for q in (-1, 0, 1)]); q = 2; esc = 6.0; T = cKDTree(pts * [esc, 1]); D, _ = T.query(np.stack([u[::q, ::q].ravel() * esc, m[::q, ::q].ravel()], 1), k=2, workers=-1); bor = (D[:, 1] - D[:, 0]).reshape(n // q, n // q); bor = np.asarray(Image.fromarray(bor.astype(np.float32)).resize((n, n), Image.BILINEAR)); lin = (bor < .020) & (m > .14)
    mezclar(A, lin & ~osc, (160, 146, 126), .55); mezclar(A, lin & osc, (62, 104, 102), .55)
    im = Image.fromarray(A.clip(0, 255).astype('uint8')); d = ImageDraw.Draw(im); la = lambda k: .25 - L(k)
    for k in np.arange(.16, 2.35, .19):                              # las placas de los labios
        for c, o, h in ((MANCHA, -.036, .0),) if .9 < k < 1.75 else (): par([(la(k) + o, k), (la(k) - .006, k + .015), (la(k) - .006, k + .11), (la(k) + o, k + .095)], c)
        for a, b in ((-.034, -.006), (.006, .040)): par([(la(k) + a, k - .008), (la(k) + b, k + .012), (la(k) + b, k + .026), (la(k) + a, k + .006)], (170, 156, 136))
    for k in (.34, .52, .70): par([(la(k) - .036 + .010 * np.cos(q), k + .040 * np.sin(q)) for q in np.linspace(0, 6.28, 16)], MANCHA)      # fosetas de calor
    ks = np.geomspace(.01, 2.62, 80); g = lambda k: min(.034 / (2 * np.pi * float(Z.ANCHO(k)) + .02), .07) * min(1, (2.7 - k) * 3); par([(la(k) - g(k), k) for k in ks] + [(la(k) + g(k), k) for k in ks[::-1]], MANCHA)
    par([(.151 + .022 * np.cos(q), .16 + .052 * np.sin(q)) for q in np.linspace(0, 6.28, 24)], (16, 28, 30))                               # la nariz
    for k in np.arange(1.1, M, .42): par([(.42, k), (.501, k + .10), (.501, k + .125), (.42, k + .025)], (196, 178, 148))
    # borde de cobre alrededor del ojo
    par([((.170 + .046 * np.cos(q)), Z.OJO + .40 * np.sin(q)) for q in np.linspace(0, 6.28, 40)], (16, 28, 30))
    return np.asarray(im, np.float32)


def ojo():
    n = 512; im = Image.new('RGB', (n, n), (16, 28, 30)); d = ImageDraw.Draw(im); d.ellipse([22, 22, 490, 490], fill=(196, 84, 28)); d.ellipse([44, 44, 468, 468], fill=OJO); d.ellipse([112, 100, 400, 412], fill=OJO_CLARO)
    for a in np.linspace(0, 6.28, 40): c, s = np.cos(a), np.sin(a); d.line([256 + c * 95, 256 + s * 120, 256 + c * 190, 256 + s * 190], fill=(214, 98, 34), width=4)
    d.polygon([(256 + 30 * np.sin(t) * abs(np.sin(t)) ** .3, 256 - 214 * np.cos(t)) for t in np.linspace(0, 6.28, 60)], fill=(14, 18, 22)); d.ellipse([150, 120, 204, 178], fill=(255, 248, 232)); return np.asarray(im, np.float32)


def tela():
    """una vuelta de obi: dos filas de triángulos (las escamas del teatro japonés) entre dos vivos. Se repite a lo largo"""
    n = 1024; im = Image.new('RGB', (n, n), JADE); d = ImageDraw.Draw(im); f = 4; c = 4; b0, b1 = 96, n - 96; al = (b1 - b0) / f; p = n / c
    for i in range(f):
        for j in range(-1, c + 1): x = (j + .5 * (i % 2)) * p; y = b0 + (i + 1) * al; d.polygon([(x + 5, y - 3), (x + p / 2, y - al + 8), (x + p - 5, y - 3)], fill=COBRE)
    for y in (0, n - 84): d.rectangle([0, y, n, y + 84], fill=JADE_OSCURO); d.rectangle([0, y + 32, n, y + 50], fill=COBRE_CLARO)
    A = np.asarray(im, np.float32).copy(); yy, xx = np.mgrid[0:n, 0:n]; mezclar(A, (xx + yy) % 16 < 3, (10, 60, 60), .10); return A


def capucha():
    """la mitad izquierda es el dorso, con los ojos falsos; la derecha, la panza y el cobre encendido de adentro. Arriba es la cabeza"""
    W, H = 2048, 2048; w = W // 2; e = 2; im = Image.new('RGB', (w * e, H * e), HUESO); d = ImageDraw.Draw(im); pol = lambda P, c: d.polygon([(x * w * e, y * H * e) for x, y in P], fill=c)
    for s in (0, 1):
        a = lambda x: x if s == 0 else 1 - x; pol([(a(0), 0), (a(.07), 0), (a(.07), 1), (a(0), 1)], MANCHA)
        for k in range(9): y = .03 + k * .115; pol([(a(.06), y), (a(.15), y + .04), (a(.06), y + .085)], MANCHA)
    pol([(.44, 0), (.56, 0), (.555, .16), (.532, .5), (.5, 1), (.468, .5), (.445, .16)], MANCHA); pol([(.5, .60), (.52, .69), (.5, .80), (.48, .69)], ACENTO)
    for s in (-1, 1):
        P = lambda L: [(.5 + s * (.235 + x), .40 + y) for x, y in L]
        pol(P([(-.165, .10), (-.11, -.10), (.03, -.20), (.17, -.17), (.165, .02), (.06, .17), (-.07, .19)]), MANCHA)
        pol(P(suavizado([(-.13, .075), (-.06, -.055), (.05, -.12), (.145, -.105), (.12, .03), (.03, .115), (-.06, .125)])), (196, 84, 28)); pol(P(suavizado([(-.105, .065), (-.045, -.035), (.05, -.09), (.12, -.08), (.10, .02), (.02, .09), (-.05, .10)])), OJO)
        pol(P([(.055 * np.cos(q), .075 * np.sin(q)) for q in np.linspace(0, 6.28, 40)]), OJO_CLARO); pol(P([(.024 * np.sin(t) * abs(np.sin(t)) ** .3, -.108 * np.cos(t)) for t in np.linspace(0, 6.28, 50)]), (14, 18, 22)); pol(P([(-.035 + .013 * np.cos(q), -.035 + .017 * np.sin(q)) for q in np.linspace(0, 6.28, 20)]), (255, 248, 232))
        pol(P([(-.18, -.02), (-.09, -.15), (.05, -.255), (.19, -.235), (.05, -.205), (-.07, -.115)]), COBRE); pol(P([(-.14, .19), (-.02, .24), (.10, .17), (-.02, .215)]), JADE)
    A = np.asarray(im.resize((w, H), Image.LANCZOS), np.float32).copy(); yy, xx = np.mgrid[0:H, 0:w]; r1, r2 = (xx / (w / 26) + yy / (H / 24)) % 1, (xx / (w / 26) - yy / (H / 24)) % 1; lin = (np.minimum(r1, 1 - r1) < .045) | (np.minimum(r2, 1 - r2) < .045); osc = A.sum(2) < 200; mezclar(A, lin & (A.sum(2) > 690), (150, 138, 120), .5); mezclar(A, lin & osc, (62, 104, 102), .55)
    im = Image.new('RGB', (w * e, H * e), (104, 56, 40)); d = ImageDraw.Draw(im)
    for r, c in ((.47, (140, 74, 44)), (.40, (190, 104, 56)), (.30, (232, 142, 78))): pol([(.5 + r * np.sin(t), .44 - 1.19 * r * np.cos(t)) for t in np.linspace(0, 6.283, 90)], c)
    for k in range(17):
        for s in (-1, 1): y = k * .062; pol([(.5 + s * .15, y + .020), (.5 + s * .49, y - .045), (.5 + s * .49, y - .030), (.5 + s * .15, y + .034)], (84, 46, 38))
    pol([(.34, 0), (.66, 0), (.655, .45), (.68, 1), (.32, 1), (.345, .45)], PANZA)
    for k in range(24): y = k * .043; pol([(.33, y), (.5, y + .012), (.67, y), (.67, y + .007), (.5, y + .021), (.33, y + .007)], (190, 160, 120))
    for a, b in ((0, .035), (.965, 1)): pol([(a, 0), (b, 0), (b, 1), (a, 1)], MANCHA)
    return np.concatenate([A, np.asarray(im.resize((w, H), Image.LANCZOS), np.float32)], 1)


def piezas():
    """la máscara arriba y la franja de colores lisos abajo"""
    n = 1536; im = Image.new('RGB', (n, n), MASCARA); d = ImageDraw.Draw(im); pp = lambda x, y: ((x / 2.4 + .5) * n, (1 - (.1 + .9 * (y / 2.4 + .5))) * n); neg, som = (22, 40, 42), (126, 62, 38)
    def pol(P, c, lados=(1, -1)):
        for s in lados: d.polygon([pp(s * x, y) for x, y in P], fill=c)
    # reflejos del metal, en planos duros
    pol(suavizado([(.05, .72), (.30, .66), (.40, .44), (.16, .42), (.04, .50)]), (226, 142, 84), (1,)); pol(suavizado([(.24, -.02), (.44, .0), (.50, -.16), (.38, -.26), (.26, -.14)]), (226, 142, 84), (1,)); pol([(-.02, .30), (.030, .30), (.038, -.12), (0, -.16), (-.02, -.12)], (240, 164, 104), (1,))
    pol([(-1.2, 1.2), (0, 1.2), (0, .82), (.26, .77), (.50, .57), (.64, .28), (.70, -.08), (1.2, -.2), (1.2, 1.2)], neg)       # el pelo, pintado como en las de teatro
    for a in np.linspace(.08, .62, 8): pol([(a, 1.1), (a + .012, 1.1), (a * .92 + .012, .84 - a * .35), (a * .92, .84 - a * .35)], (48, 92, 90))
    pol(suavizado([(.18, .585), (.31, .655), (.46, .595), (.31, .545)]), som)                                                   # las cejas, altas y difusas
    pol(suavizado([(.13, .135), (.29, .215), (.54, .175), (.38, .070), (.22, .080)]), neg); pol(suavizado([(.22, .130), (.32, .178), (.43, .148), (.33, .098)]), OJO_CLARO); pol([(.312, .185), (.342, .185), (.342, .090), (.312, .090)], neg)
    pol([(.10, .150), (.20, .215), (.33, .245), (.48, .230), (.64, .235), (.52, .185), (.33, .195), (.20, .165)], neg); pol([(.14, .285), (.30, .335), (.54, .300), (.30, .315)], som)
    pol([(.066, .22), (.048, -.02), (.110, -.17), (.125, -.21), (.085, -.17), (.030, -.02)], som); pol(suavizado([(.03, -.205), (.085, -.195), (.095, -.225), (.04, -.235)]), neg)
    d.polygon([pp(x, y) for x, y in suavizado([(0, -.405), (.09, -.385), (.27, -.440), (.13, -.535), (0, -.560), (-.13, -.535), (-.27, -.440), (-.09, -.385)])], fill=(18, 104, 96)); d.polygon([pp(x, y) for x, y in [(-.25, -.442), (0, -.468), (.25, -.442), (0, -.452)]], fill=neg)
    d.polygon([pp(x, y) for x, y in suavizado([(-.06, -.500), (.02, -.492), (.09, -.503), (.02, -.522)])], fill=ACENTO)
    A = np.asarray(im, np.float32).copy(); yy, xx = np.mgrid[0:n, 0:n]
    for _ in range(46):                                               # pátina verde en el borde, donde se junta la humedad
        a = azar.uniform(0, 6.28); r = azar.uniform(.86, 1.02); x, y = pp(np.cos(a) * .70 * r * (1 - .28 * max(0, -np.sin(a)) ** 2), np.sin(a) * 1.03 * r); q = azar.uniform(8, 34); mezclar(A, np.hypot(xx - x, (yy - y) * azar.uniform(.6, 1.4)) < q, (70, 160, 142), .75)
    im = Image.fromarray(A.astype('uint8')); d = ImageDraw.Draw(im)
    for i, k in enumerate(Z.LISOS): d.rectangle([i * n / len(Z.LISOS), .905 * n, (i + 1) * n / len(Z.LISOS), n], fill=LISOS[k])
    return np.asarray(im, np.float32)


def bronce():
    """la campana: cobre pulido, con reflejos duros parados, y la pátina de jade solo donde se junta la humedad"""
    n = 1024; A = np.empty((n, n, 3), np.float32); A[:] = (196, 104, 56); yy, xx = np.mgrid[0:n, 0:n]; alto = lambda y: (1 - (.1 + .9 * y / 8.0)) * n; claro, blanco, osc, verde = (232, 146, 84), (255, 206, 146), (138, 64, 40), (52, 158, 138)
    u = xx / n; q = (u * 3 + .02 * np.sin(yy / 90)) % 1                 # tres veces la misma vuelta de reflejos: siempre hay uno a la vista
    for a, b, c in ((.04, .30, claro), (.12, .19, blanco), (.215, .235, blanco), (.52, .80, osc), (.62, .66, (110, 48, 34))): A[(q > a) & (q < b)] = c
    y = (1 - yy / n - .1) / .9 * 8.0
    for y0, y1, c in ((0, .5, claro), (.10, .20, blanco), (.60, .86, osc), (4.40, 4.60, osc), (6.2, 6.34, osc)): A[(y > y0) & (y < y1)] = c
    for y0, largo in ((4.40, 34), (.92, 12)):
        t = np.arange(n) / n * 2 * np.pi; l = sum(azar.uniform(.3, 1) * np.sin(t * k + azar.uniform(0, 6.28)) for k in (3, 7, 13, 22, 37)); l = np.clip(l * largo * .5 + 4, 0, largo * 2); dd = yy - alto(y0); mezclar(A, (dd > 0) & (dd < l[None]), verde, .9)
    colores = {**LISOS, Z.ORO: (255, 190, 92), Z.SOGA: (244, 232, 204), Z.JADE: (30, 176, 154)}
    for i, k in enumerate(Z.LISOS): A[int(.905 * n):, int(i * n / 8):int((i + 1) * n / 8)] = colores[k]
    return A


def lumbre():
    """la luz de las ventanas: más blanca abajo y en el medio. Va en escalones"""
    n = 256; yy, xx = np.mgrid[0:n, 0:n] / n; d = np.hypot((xx - .5) * 1.5, (1 - yy) - .22); A = np.empty((n, n, 3), np.float32); A[:] = (255, 122, 36)
    A[d < .42] = (255, 176, 66); A[d < .22] = (255, 236, 170); return A
