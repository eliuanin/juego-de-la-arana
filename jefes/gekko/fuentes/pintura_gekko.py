"""Las dos texturas de Yamori: la de la piel (según la parte y la posición) y la de lo que lleva puesto (dibujada plana)."""
import numpy as np, cv2
from scipy.ndimage import distance_transform_edt, gaussian_filter
import piezas_gekko as Z

hexc = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
CENIZA, HUMO, CARBON, PANZA, CLARO = hexc('A09B95'), hexc('585159'), hexc('2E2932'), hexc('C6B99F'), hexc('D6D0C4')
CARNE, HONDO, TINTA = hexc('C9787A'), hexc('5A1F2B'), hexc('15141a')
BORDO, SOMBRA, ORO, SOGA, NEGRO, HIERRO = hexc('5C171E'), hexc('360C12'), hexc('B98F45'), hexc('CDB98A'), hexc('231D20'), hexc('4D4A57')
PAPEL, MANCHADO, REMIENDO = hexc('F3D9A0'), hexc('D9A860'), hexc('F7ECD2')
def mez(a, b, t): t = np.clip(t, 0, 1)[..., None]; return a * (1 - t) + b * t


_R = np.random.default_rng(9).standard_normal((48, 48, 48)).astype(np.float32)
def ruido(p, esc, des=0):
    from scipy.ndimage import map_coordinates
    q = (p.reshape(-1, 3) / esc + des + 60).T; return map_coordinates(_R, q, order=1, mode='wrap').reshape(p.shape[:-1])


def piel(datos, pos, normal, usado):
    parte = np.rint(datos[..., 0]); x, y, z = [pos[..., i] for i in range(3)]; ax = np.abs(x); T = np.tile(CENIZA, (*parte.shape, 1)); es = lambda *k: np.isin(parte, k)
    def pon(m, c, a=1.): T[m] = T[m] * (1 - a) + c * a
    n1 = ruido(pos, .5) + .5 * ruido(pos, .22, 7); n2 = ruido(pos, .16, 3)
    cu = es(Z.PIEL, Z.COLA); arr = normal[..., 2]
    # bandas cruzadas en el lomo, de borde roto, cada una con un filo oscuro
    f = np.where(y < Z.CORTE, (y + 2.0) / .95, (y + 2.0) / .80) + .16 * n1 + .22 * np.cos(ax * 3.2); b = np.abs((f % 1) - .5); tronco = cu & (arr > -.15) & (y > -2.1) & (ax < 1.2)
    pon(tronco & (b < .25), HUMO); pon(tronco & (b < .27) & (b > .19), CARBON)
    bo = es(Z.COLA) & (datos[..., 2] > 1.5); pon(bo, HUMO); pon(bo & (n1 > .75), CARBON)          # la bolita de la punta
    # patas con bandas, por distancia al cuerpo
    pa = es(Z.PIEL) & (ax > 1.05); g = np.hypot(ax, .8 * (z - .9)) * 2.1 + .22 * n1; pon(pa & (arr > -.3) & (np.abs(g % 1 - .5) < .17), HUMO); pon(pa & (z < .5) & (arr > .2) & (n2 > .9), CARBON, .7)
    # panza y garganta claras
    pan = cu & (datos[..., 2] < 1.5) & (arr < -.35 + .12 * n1); pon(pan, PANZA)
    # pecas claras y oscuras
    pon(cu & ~pan & (ruido(pos, .085, 21) > 1.55), CLARO); pon(cu & ~pan & (ruido(pos, .10, 31) > 1.75), CARBON, .85)
    # yemas: laminillas por debajo, que se ven cuando trepa
    pie = es(Z.PIEL) & (z < .13) & (ax > 1.3); pon(pie, PANZA); pon(pie & (arr < -.4) & (np.sin(np.hypot(ax - 2.2, y - np.where(y < 0, Z.BRAZO[3][1], Z.PATA[3][1])) * 62) > .1), HUMO)
    # cabeza: máscara oscura que sale del ojo para atrás, ojeras, y dos rayas en la frente
    q = np.stack([ax, y, z], -1) - Z.OJOS; r = np.linalg.norm(q, axis=-1); ca = es(Z.PIEL) & (y < -1.5)
    raya = ca & (np.abs(z - 1.42 + .10 * (y + 2.7) + .03 * n1) < .10) & (y > -2.8) & (ax > .3); pon(raya, CARBON)
    pon(ca & (y < -2.9) & (np.abs(ax - .16 - .30 * (y + 3.8)) < .045) & (arr > .3), HUMO)
    pon(ca & (r < Z.R_OJO + .13 + .03 * n1) & (z < Z.OJOS[2] + .10), hexc('5E4657')); pon(ca & (r < Z.R_OJO + .08) & (z < Z.OJOS[2] + .12), hexc('352632'))
    # boca por dentro y muñón
    lb = es(Z.PIEL) & (y < -2.3) & (np.abs(Z._boca(np.stack([ax, y, z], -1))) < .035); pon(lb, HONDO)
    mu = (es(Z.PIEL) & (y > Z.CORTE - .06) & (normal[..., 1] > .6) & (ax < .6)) | (es(Z.COLA) & (y < Z.CORTE + .06) & (normal[..., 1] < -.5)); rr = np.hypot(x, z - .93); pon(mu, CARNE); pon(mu & (np.abs(rr - .22 - .03 * n1) < .035), HONDO); pon(mu & (rr < .085), CLARO)
    # ojo ámbar con la pupila en raya, de borde ondulado
    o = es(Z.OJO); d = Z.MIRA; k = q / Z.R_OJO; ce = k @ d; la = np.cross([0, 0, 1.], d); la /= np.linalg.norm(la); u, w = k @ la, k @ np.cross(d, la)
    pon(o, mez(hexc('F6B62C'), hexc('A8501A'), (np.hypot(u, w) - .30) * 1.7)[o]); ve = np.sin(np.arctan2(w, u) * 26 + 3 * n1); pon(o & (ve > .55) & (np.hypot(u, w) > .30), hexc('D98324')); pon(o & ((np.hypot(u, w) > .86) | (ce < 0)), TINTA)
    pon(o & (ce > 0) & (np.abs(u) < .115 * np.sqrt(np.clip(1 - (w / .74) ** 2, 0, 1)) * (1 + .28 * np.cos(w * 15))), TINTA)
    pon(o & (ce > 0) & (np.hypot(u + .27, w - .30) < .095), hexc('FFF6DC'))
    ix = distance_transform_edt(~usado, return_distances=False, return_indices=True); return np.clip(T[ix[0], ix[1]], 0, 1)


def _laminas(b, filas, tablillas, r):
    """láminas laqueadas cosidas con cordón: cada fila con su filo negro, las puntadas y los golpes de los años"""
    h, w = b.shape[:2]; b[:] = BORDO; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); Y, X = Y / h * filas, X / w * tablillas; fy, fx = Y % 1, X % 1
    b[fy > .84] = NEGRO; b[(fx < .055)] = SOMBRA; b[fy < .10] = SOMBRA
    b[(fy > .20) & (fy < .52) & (np.abs(fx - .5) < .15)] = SOGA; b[(fy > .33) & (fy < .39) & (np.abs(fx - .5) < .15)] = hexc('8F7A4E')
    n = cv2.resize(r.standard_normal((max(4, h // 14), max(4, w // 14))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
    m = (n > 1.75) & (fy > .10) & (fy < .84); b[m] = NEGRO; b[(n > 1.55) & ~(n > 1.75) & (fy < .84)] = hexc('83302F')


def puesto(N=2048):
    T = np.tile(NEGRO, (N, N, 1)).astype(np.float32); r = np.random.default_rng(6)
    def zona(R): x, y, w, h = [int(round(v * N)) for v in R]; return T[y:y + h, x:x + w]
    b = zona(Z.R_BANDA); h = b.shape[0]
    for i in range(5): _laminas(b[int(h * i / 5):int(h * (i + 1) / 5)], 1, 26, r)
    # una rayita por noche de guardia: cuatro paradas y una que las cruza
    im = b.copy()
    for i in range(1, 5):
        y0 = h * (i + .56) / 5; g = h / 5
        for c in list(range(3, 11)) + list(range(15, 23)):
            if r.random() < .22: continue
            x0 = N * (c + .12) / 26; p = N / 26 * .17
            for k in range(4): cv2.line(im, (int(x0 + p * k), int(y0)), (int(x0 + p * k + r.integers(-3, 3)), int(y0 + g * .22)), tuple(map(float, CLARO)), 4, cv2.LINE_AA)
            cv2.line(im, (int(x0 - p * .5), int(y0 + g * .19)), (int(x0 + p * 3.6), int(y0 + g * .04)), tuple(map(float, CLARO)), 4, cv2.LINE_AA)
    b[:] = im
    _laminas(zona(Z.R_SODE), 5, 9, r)
    b = zona(Z.R_NUCA); h = b.shape[0]
    for i in range(3): _laminas(b[int(h * i / 3):int(h * (i + 1) / 3)], 1, 30, r)
    # bacinete: laca oscura con remaches y costillas
    b = zona(Z.R_CASCO); h, w = b.shape[:2]; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); Y, X = Y / h, (X / w * 16) % 1; b[:] = BORDO; b[(X < .07) | (X > .93)] = ORO * .9; b[Y > .9] = NEGRO
    n = cv2.resize(r.standard_normal((16, 40)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); b[(n > 1.5)] = hexc('83302F'); b[(n > 1.8)] = NEGRO
    for k in range(1, 5): b[(np.hypot((X - .5) * w / 16, (Y - .17 * k - .08) * h) < 6)] = ORO
    # farol: papel viejo, costillas, el kanji de guardar (mamoru) y dos remiendos
    b = zona(Z.R_FAROL); h, w = b.shape[:2]; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); Y /= h; X /= w; n = cv2.resize(r.standard_normal((9, 14)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
    b[:] = mez(PAPEL, MANCHADO, np.abs(2 * Y - 1) ** 3 * .9 + .25 * n)
    # u = 0 es el frente (-Y) y su contrario, .5
    for u in (.0, .5, 1.): kanji(b, u * w, .47 * h, h * .26, w * .18)
    for (x, y, a, l, g) in ((.27, .30, .085, .12, .2), (.76, .66, .10, .10, -.25)):
        q = np.array([(-a, -l), (a, -l), (a, l), (-a, l)]) @ np.array([[np.cos(g), np.sin(g)], [-np.sin(g), np.cos(g)]]) * [.62, 1] + [x, y]; im = b.copy(); q = np.rint(q * [w, h]).astype(np.int32); cv2.fillPoly(im, [q], tuple(map(float, REMIENDO)), cv2.LINE_AA)
        for i in range(4):
            A, B = q[i], q[(i + 1) % 4]
            for t in np.linspace(.1, .9, 6): c = A + (B - A) * t; d = np.array([-(B - A)[1], (B - A)[0]]) / np.linalg.norm(B - A) * 9; cv2.line(im, tuple(np.rint(c - d).astype(int).tolist()), tuple(np.rint(c + d).astype(int).tolist()), tuple(map(float, HONDO)), 4, cv2.LINE_AA)
        b[:] = im
    b[(np.abs((Y * 11) % 1 - .0) < .05)] *= .72
    for n_, c in dict(negro=NEGRO, oro=ORO, soga=SOGA, forro=SOMBRA, roto=CLARO, papel=PAPEL, hierro=HIERRO).items(): x, y = [int(k * N) for k in Z.LISOS[n_]]; T[y - 60:y + 60, x - 60:x + 60] = c
    return np.clip(T, 0, 1)


def kanji(b, cx, cy, alto, ancho):
    """守: a pincel, con trazos que engordan y afinan"""
    TR = [[(0, -1), (.03, -.80)], [(-.86, -.74), (-.92, -.42)], [(-.84, -.70), (.86, -.72), (.72, -.42)], [(-.78, -.10), (.84, -.14)], [(.26, -.46), (.28, .30), (.24, .92), (-.06, .74)], [(-.34, .14), (-.12, .42)]]
    im = b.copy()
    for t in TR:
        P = np.array(t, float); q = np.concatenate([P[i] + (P[i + 1] - P[i]) * np.linspace(0, 1, 40)[:, None] for i in range(len(P) - 1)])
        for i, p in enumerate(q): g = alto * (.085 + .05 * abs(np.cos(i / len(q) * np.pi))); cv2.ellipse(im, (int(cx + p[0] * ancho), int(cy + p[1] * alto)), (int(g * .8), int(g)), 20, 0, 360, tuple(map(float, HONDO)), -1, cv2.LINE_AA)
    b[:] = im
