"""Las dos texturas de Kuroyama: la de la piel (según la parte y la posición) y la de lo que lleva puesto (dibujada plana).
Los colores del boceto azul que pidió DrSaper están acá arriba."""
import numpy as np, cv2
from scipy.ndimage import distance_transform_edt, map_coordinates
import piezas_kuroyama as Z

hexc = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
AZUL, NOCHE, HONDO, VIVO, FILO = hexc('1B3174'), hexc('111D47'), hexc('0A1230'), hexc('2358B8'), hexc('3F7BD8')
CELESTE, SOMBRA, CLARO = hexc('86ABD8'), hexc('557BB0'), hexc('A9C8EA')
NARANJA, BRASA, TRIGO, TINTA = hexc('E08A32'), hexc('A9561B'), hexc('F3B45C'), hexc('0b0a10')
DORADO, OCRE, SOGA, PLIEGUE, PAPEL, ORO = hexc('E3A426'), hexc('A8701A'), hexc('F4ECD8'), hexc('BDAE8E'), hexc('FFFCF2'), hexc('EBBB4A')
def mez(a, b, t): t = np.clip(t, 0, 1)[..., None]; return a * (1 - t) + b * t

_R = np.random.default_rng(9).standard_normal((48, 48, 48)).astype(np.float32)
def ruido(p, esc, des=0): q = (p.reshape(-1, 3) / esc + des + 90).T; return map_coordinates(_R, q, order=1, mode='wrap').reshape(p.shape[:-1])


def piel(datos, pos, normal, usado):
    parte = np.rint(datos[..., 0]); u, w = datos[..., 1], datos[..., 2]; x, y, z = [pos[..., i] for i in range(3)]; ax = np.abs(x); T = np.tile(NOCHE, (*parte.shape, 1)); es = lambda *k: np.isin(parte, k)
    def pon(m, c, a=1.): T[m] = T[m] * (1 - a) + c * a
    n1 = ruido(pos, .55) + .5 * ruido(pos, .24, 7); n2 = ruido(pos, .13, 3); arr = normal[..., 2]
    # coraza y patas: laca azul, más clara arriba, con poros y filos gastados
    c = es(Z.CAPA, Z.PATA); T[c] = mez(NOCHE, AZUL, .62 + .5 * arr + .12 * n1)[c]; pon(c & (arr > .55 + .10 * n1), hexc('24428F')); pon(c & (n2 > 2.0), HONDO, .8)
    p = es(Z.PATA); pon(p & (np.abs(w - .60 - .02 * n1) < .025) & (u > .12) & (u < .90), FILO, .75); pon(p & (w < -.55), HONDO, .7)
    # domo: dos hoyuelos y la línea del medio
    d = es(Z.CAPA) & (y > -1.9) & (z > 7.4); pon(d & (ax < .035 + .01 * n1) & (y > .2), HONDO)
    pon(d & (np.abs(np.hypot(ax - 1.35, (y - .35) * .8) - .30 - .03 * n1) < .035), HONDO)
    # cuernos, reborde, uñas: casi negros, con el lomo azulado
    k = es(Z.CUERNO, Z.UNA); T[k] = mez(HONDO, NOCHE, .35 + .6 * arr + .15 * n1)[k]; pon(k & (n2 > 1.9), hexc('1D2F6B'), .8); pu = es(Z.CUERNO) & (z > 12.9); T[pu] = mez(T, hexc('2A4796'), (z - 12.9) * .75)[pu]
    # cicatrices de campeón: rayones claros en el cuerno, los hombros y las canillas
    for (a, b, g) in CICATRICES:
        a, b = np.array(a), np.array(b); s = np.clip((pos - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1); r = np.linalg.norm(pos - a - s[..., None] * (b - a), axis=-1) + .012 * n2; m = es(Z.CAPA, Z.CUERNO, Z.PATA, Z.ALA) & (r < g * np.sin(np.pi * np.clip(s, .04, .96)) + .01); pon(es(Z.CAPA, Z.CUERNO, Z.PATA, Z.ALA) & (r < g * 1.9 * np.sin(np.pi * np.clip(s, .04, .96))), HONDO); pon(m, CELESTE)
    # tapas de la espalda: azul vivo, con sus surcos punteados
    a = es(Z.ALA); T[a] = mez(VIVO, AZUL, 1.15 * np.abs(u - .30) ** 1.2 + .10 * n1 + .55 * (w > .86))[a]; f = (w * 7) % 1; pt = (np.abs(f - .5) < .055) & ((u * 62 + 3 * np.floor(w * 7)) % 1 < .62) & (w > .05) & (u > .05) & (u < .95); pon(a & pt, hexc('163A86'))
    pon(a & (n2 > 2.15), hexc('163A86')); pon(a & (u > .10) & (u < .40) & (np.abs(w - .22 - .03 * n1) < .035), FILO, .55); pon(a & (w < -.5), hexc('26345F'))
    # panza: celeste, sombra debajo de cada placa y pelitos sueltos
    q = es(Z.PANZA); T[q] = mez(CELESTE, SOMBRA, .75 * (.45 - w) + .10 * n1 + .5 * (normal[..., 1] > .1))[q]; pon(q & (w > .93), CLARO); pon(q & (w < .07), hexc('34558A')); pon(q & (n2 > 2.05) & (w > .2), SOMBRA)
    # pelo
    h = es(Z.PELO); T[h] = mez(BRASA, NARANJA, u * 2.3 + .15 * n1)[h]; T[h] = mez(T, TRIGO, (u - .62) * 2.2)[h]
    # ojos ámbar de pupila en raya
    o = es(Z.OJO); e = (np.stack([ax, y, z], -1) - Z.OJOS) / Z.R_OJO; ce = e @ Z.MIRA; la = np.cross([0, 0, 1.], Z.MIRA); la /= np.linalg.norm(la); s, v = e @ la, e @ np.cross(Z.MIRA, la); r = np.hypot(s, v)
    T[o] = mez(hexc('FFC93F'), hexc('D9771B'), (r - .28) * 1.6)[o]; pon(o & (np.sin(np.arctan2(v, s) * 30 + 2 * n1) > .6) & (r > .30), hexc('E8962B')); pon(o & ((r > .84) | (ce < 0)), TINTA)
    pon(o & (ce > 0) & (np.abs(s) < .20 * np.sqrt(np.clip(1 - (v / .62) ** 2, 0, 1))), TINTA); pon(o & (ce > 0) & (np.hypot(s + .22, v - .27) < .10), hexc('FFFBEA'))
    # la sombra adentro de la cuenca
    r = np.linalg.norm(np.stack([ax, y, z], -1) - Z.OJOS, axis=-1); pon(es(Z.CAPA) & (r < Z.R_OJO + .07), TINTA)
    ix = distance_transform_edt(~usado, return_distances=False, return_indices=True); return np.clip(T[ix[0], ix[1]], 0, 1)

CICATRICES = [((-.30, -4.45, 9.9), (.22, -4.62, 10.35), .035), ((-.26, -4.5, 10.15), (.26, -4.60, 10.02), .028), ((1.35, -1.55, 8.15), (2.05, -.75, 8.35), .045), ((1.55, -1.60, 8.02), (2.2, -.95, 8.12), .035), ((-1.9, -1.35, 8.0), (-1.3, -.5, 8.75), .035),
              ((3.95, -1.62, 2.35), (4.02, -1.45, 1.75), .04), ((-1.9, 2.75, 5.9), (-1.0, 3.25, 5.1), .045), ((-1.6, 2.95, 5.95), (-.8, 3.3, 5.35), .03), ((-3.0, -1.15, 6.95), (-3.5, -1.5, 7.35), .04)]


def puesto(N=2048):
    T = np.tile(DORADO, (N, N, 1)).astype(np.float32); r = np.random.default_rng(6)
    def zona(R): x, y, w, h = [int(round(v * N)) for v in R]; return T[y:y + h, x:x + w]
    def pinta(b, f):                                                    # f dibuja sobre una imagen con y hacia abajo, al doble
        im = cv2.resize(np.ascontiguousarray(b[::-1]), None, fx=2, fy=2); im = np.ascontiguousarray(im); f(im, im.shape[1], im.shape[0]); b[:] = cv2.resize(im, (b.shape[1], b.shape[0]), interpolation=cv2.INTER_AREA)[::-1]
    c_ = lambda c: tuple(map(float, c)); P = lambda q: np.rint(np.array(q)).astype(np.int32)
    # faja: lona gruesa, cuatro vueltas con la sombra en cada doblez
    b = zona(Z.R_FAJA); h, w = b.shape[:2]; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); f = (Y / h * 4) % 1; n = cv2.resize(r.standard_normal((h // 5, 60)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
    b[:] = mez(DORADO, OCRE, 1.1 * (f - .62) * (f > .62) + .10 * n); b[f < .07] = hexc('7D4F12'); b[(f > .80) & (f < .85)] = hexc('F2C254'); b[((X + Y) % 9 < 1.2) & (f > .1)] *= .94
    # soga: fibras a lo largo, un poco torcidas
    b = zona(Z.R_SOGA); h, w = b.shape[:2]; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); n = cv2.resize(r.standard_normal((h // 4, 40)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); b[:] = mez(SOGA, PLIEGUE, .95 - 1.7 * Y / h + .14 * n); b[(np.sin(Y * .55 + X * .05 + n) > .93)] *= .90
    # delantal: seigaiha dorado, la luna y la montaña negra, con hilo de oro
    def dela(im, W, H):
        im[:] = c_(DORADO); s = W / 1200
        L = lambda q: P(np.array(q) * [s, H / 1300]); g = lambda v: max(1, int(round(v * s)))
        for j, yy in enumerate(range(0, 1100, 50)):
            for xx in range(-60, 1300, 120):
                x = xx + 60 * (j % 2)
                for rr, cc in ((60, OCRE), (52, hexc('F0BE4C')), (38, OCRE), (31, DORADO), (16, OCRE), (10, hexc('F0BE4C'))): cv2.ellipse(im, tuple(L([[x, yy + 60]])[0].tolist()), (g(rr), g(rr)), 0, 180, 360, c_(cc), -1, cv2.LINE_AA)
        cen = tuple(L([[600, 520]])[0].tolist()); cv2.circle(im, cen, g(262), c_(NOCHE), -1, cv2.LINE_AA); cv2.circle(im, cen, g(244), c_(SOGA), -1, cv2.LINE_AA)
        for k in range(3): cv2.ellipse(im, tuple(L([[600, 520]])[0].tolist()), (g(210 - 34 * k), g(210 - 34 * k)), 0, 205, 290, c_(hexc('E4D6B4')), g(7), cv2.LINE_AA)
        M = [(60, 905), (190, 770), (330, 640), (385, 700), (430, 690), (520, 560), (610, 455), (690, 560), (735, 600), (800, 700), (880, 645), (1000, 780), (1140, 905)]
        cv2.polylines(im, [L(M + [M[0]])], True, c_(ORO), g(26), cv2.LINE_AA); cv2.fillPoly(im, [L(M)], c_(hexc('15121C')), cv2.LINE_AA)
        cv2.fillPoly(im, [L([(610, 470), (548, 545), (572, 580), (590, 552), (612, 612), (634, 560), (655, 588), (676, 552)])], c_(PAPEL), cv2.LINE_AA)
        for a in ((610, 640, 470, 900), (650, 640, 760, 900), (330, 700, 270, 900), (880, 720, 930, 900), (560, 640, 380, 900), (690, 620, 860, 900)): cv2.line(im, tuple(L([a[:2]])[0].tolist()), tuple(L([a[2:]])[0].tolist()), c_(hexc('3A3350')), g(9), cv2.LINE_AA)
        for x0, y0, l in ((90, 800, 330), (700, 830, 380), (330, 860, 300), (60, 380, 210), (900, 330, 240)):            # nubes
            for k in range(3): cv2.line(im, tuple(L([[x0 + 40 * k, y0 - 26 * k]])[0].tolist()), tuple(L([[x0 + l - 50 * k, y0 - 26 * k]])[0].tolist()), c_(NOCHE), g(30), cv2.LINE_AA); cv2.line(im, tuple(L([[x0 + 40 * k, y0 - 26 * k]])[0].tolist()), tuple(L([[x0 + l - 50 * k, y0 - 26 * k]])[0].tolist()), c_(PAPEL), g(18), cv2.LINE_AA)
        for x in range(-60, 1300, 100):
            for rr, cc in ((56, NOCHE), (44, ORO), (30, NOCHE), (16, ORO)): cv2.ellipse(im, tuple(L([[x + 50, 975]])[0].tolist()), (g(rr), g(rr)), 0, 180, 360, c_(cc), -1, cv2.LINE_AA)
        cv2.rectangle(im, *[tuple(q.tolist()) for q in L([(0, 975), (1200, 1040)])], c_(NOCHE), -1)
        for x in range(30, 1200, 60): cv2.circle(im, tuple(L([[x, 1008]])[0].tolist()), g(13), c_(ORO), -1, cv2.LINE_AA)
        cv2.rectangle(im, *[tuple(q.tolist()) for q in L([(0, 0), (1200, 1040)])], c_(NOCHE), g(56))
        cv2.rectangle(im, *[tuple(q.tolist()) for q in L([(34, 34), (1166, 1100)])], c_(ORO), g(8)); cv2.rectangle(im, *[tuple(q.tolist()) for q in L([(0, 1040), (1200, 1300)])], c_(SOGA), -1)
        for x in range(0, 1200, 15): cv2.line(im, tuple(L([[x, 1040]])[0].tolist()), tuple(L([[x + r.integers(-4, 5), 1300]])[0].tolist()), c_(PLIEGUE if x % 2 else hexc('8E7F60')), g(4 + (x % 45 == 0) * 4), cv2.LINE_AA)
        cv2.line(im, tuple(L([[0, 1046]])[0].tolist()), tuple(L([[1200, 1046]])[0].tolist()), c_(OCRE), g(16))
    pinta(zona(Z.R_DELANTAL), dela)
    # abanico: laca dorada, la luna y la montaña
    def aba(im, W, H):
        im[:] = c_(DORADO); s = W / 1000; L = lambda q: P(np.array(q) * s); t = lambda q: tuple(L([q])[0].tolist()); g = lambda v: max(1, int(round(v * s)))
        for k in range(24): a = k * np.pi / 12; cv2.fillPoly(im, [L([(500, 400), (500 + 900 * np.cos(a), 400 + 900 * np.sin(a)), (500 + 900 * np.cos(a + .13), 400 + 900 * np.sin(a + .13))])], c_(hexc('F0BE4C')), cv2.LINE_AA)
        cv2.circle(im, t((500, 385)), g(190), c_(OCRE), -1, cv2.LINE_AA); cv2.circle(im, t((500, 385)), g(178), c_(SOGA), -1, cv2.LINE_AA)
        M = [(0, 760), (110, 690), (250, 540), (330, 610), (400, 520), (505, 395), (600, 520), (660, 600), (740, 540), (880, 680), (1000, 760), (1000, 1000), (0, 1000)]; cv2.fillPoly(im, [L(M)], c_(hexc('15121C')), cv2.LINE_AA); cv2.polylines(im, [L(M)], True, c_(OCRE), g(9), cv2.LINE_AA)
        cv2.fillPoly(im, [L([(505, 402), (430, 495), (462, 530), (482, 498), (508, 560), (534, 502), (556, 538), (578, 500)])], c_(PAPEL), cv2.LINE_AA)
        for k, (x0, y0, l) in enumerate(((90, 760, 330), (560, 800, 350), (250, 850, 420))): cv2.line(im, t((x0, y0)), t((x0 + l, y0)), c_(ORO), g(10), cv2.LINE_AA); cv2.line(im, t((x0 + 60, y0 + 24)), t((x0 + l - 40, y0 + 24)), c_(ORO), g(7), cv2.LINE_AA)
    pinta(zona(Z.R_ABANICO), aba)
    for n_, c in dict(faja=DORADO, sombra=hexc('B97F1C'), soga=SOGA, papel=PAPEL, laca=HONDO, oro=ORO, forro=hexc('8A2F3A') * 0 + OCRE, azul=AZUL).items(): x, y = [int(k * N) for k in Z.LISOS[n_]]; T[y - 60:y + 60, x - 60:x + 60] = c
    return np.clip(T, 0, 1)
