"""Las dos texturas de la mantis: la del cuerpo (según la parte y la posición) y la del kimono (dibujada plana)."""
import numpy as np, cv2
from scipy.ndimage import distance_transform_edt, gaussian_filter
import piezas as Z

hexc = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
VERDE, SOMBRA, CLARO, TINTA = hexc('6E9F3A'), hexc('38591F'), hexc('A9C75C'), hexc('15141a')
NEGRO, HONDO, FORRO = hexc('2B2724'), hexc('1A1716'), hexc('D3C39C')
CREMA, SOMBRIO, OCRE = hexc('EFE3C8'), hexc('4A3B26'), hexc('A8864A')
def mez(a, b, t): t = np.clip(t, 0, 1)[..., None]; return a * (1 - t) + b * t


def cuerpo(datos, pos, normal, usado):
    """datos: (parte, largo, lomo) por punto de la textura; pos y normal en el modelo quieto"""
    parte = np.rint(datos[..., 0]); t, lo = datos[..., 1], datos[..., 2]; T = np.tile(VERDE, (*parte.shape, 1)); x, y, z = [pos[..., i] for i in range(3)]
    H = parte.shape[0]; r = np.random.default_rng(4); nz = gaussian_filter(r.standard_normal(parte.shape).astype(np.float32), 6, mode='wrap'); nz /= nz.std()
    es = lambda *k: np.isin(parte, k)
    def pon(m, c, a=1.): T[m] = T[m] * (1 - a) + c * a
    # vientre claro y lomo oscuro, con borde duro como el resto del juego
    m = es(Z.TORAX, Z.ABDOMEN, Z.CUELLO, Z.MUSLO, Z.COXA); pon(m & (lo < -.45), CLARO); pon(m & (lo > .72), SOMBRA, .55)
    pon(es(Z.ABDOMEN) & ((t * 7) % 1 < .10), SOMBRA); pon(es(Z.ABDOMEN) & ((t * 7) % 1 > .86), CLARO, .7)
    pon(es(Z.MUSLO) & (t > .88), SOMBRA); pon(es(Z.MUSLO) & (np.abs(t - .66) < .035), SOMBRA, .8)
    c = es(Z.CANILLA); pon(c, mez(VERDE, SOMBRA, t * 1.1)[c]); pon(c & (t < .07), SOMBRA); pon(c & (np.abs(t - .3) < .04), CLARO); pon(es(Z.PIE), SOMBRA); pon(es(Z.PIE) & (np.sin(t * 25) > .75), CLARO, .6)
    # patas de caza: filo claro, lomo oscuro, y adentro la mancha de ojo que muestran las mantis para asustar
    f = es(Z.FEMUR); pon(f & (lo < -.55), CLARO); pon(f & (lo > .8), SOMBRA); pon(f & (t > .93), SOMBRA)
    ax = np.abs(x); C, F = Z.CODO, Z.PUNTA_FEMUR; d = (F - C) / np.linalg.norm(F - C); q = np.stack([ax, y, z], -1) - (C + (F - C) * .36); q = q - (q @ d)[..., None] * d * .35; R = np.linalg.norm(q * [0.55, 1, 1], axis=-1)
    adentro = f & (normal[..., 0] * np.sign(x) < -.15); pon(adentro & (R < .30), TINTA)
    h = es(Z.HOJA); pon(h & (lo < -.2), CLARO); pon(h & (t > .72), mez(VERDE, SOMBRA, (t - .72) * 6)[h & (t > .72)]); pon(h & (t > .90), TINTA); pon(h & (lo > .75) & (t < .72), SOMBRA)
    e = es(Z.ESPINA); pon(e, hexc('EFE3B0')); pon(e & (t > .55), hexc('4a2438'))
    # cabeza
    c = es(Z.CABEZA); p = np.stack([ax, y, z], -1) - Z.CAB; px, py, pz = [p[..., i] for i in range(3)]
    pon(c, SOMBRA); pon(c & (normal[..., 2] > .35), VERDE); pon(c & (px > 1.16), mez(CREMA, TINTA, (px - 1.24) * 9)[c & (px > 1.16)])       # cuernos con la punta negra
    pon(es(Z.MANDIBULA), CREMA); pon(es(Z.MANDIBULA) & (t < .16), SOMBRA); pon(es(Z.MANDIBULA) & (t > .74), TINTA)
    pon(es(Z.ANTENA), SOMBRA); pon(es(Z.ANTENA) & (np.sin(t * 62) > .8), VERDE)
    # ojo negro con una raja encendida, sin pupila: no se sabe a quién mira
    o = es(Z.OJO); pon(o, TINTA); lin = Z.OJO_B - Z.OJO_A; q = (p - Z.OJO_A) @ lin / (lin @ lin); alto = pz - (Z.OJO_A[2] + lin[2] * q) + .015
    an = .062 * np.clip(np.sin(np.pi * np.clip((q - .08) / .84, 0, 1)), 0, 1) ** .7; fr = o & (normal[..., 1] < .25)
    pon(fr & (np.abs(alto) < an), hexc('B9A36A')); pon(fr & (np.abs(alto) < an - .016), hexc('FBF1D2'))
    # trapo: negro, con el ribete crema en la abertura
    b = es(Z.TRAPO); pon(b, NEGRO); raja = np.maximum(np.maximum(-.24 + .46 * px - pz, pz - (.30 + .62 * px)), py.copy()); pon(b & (raja < .035), HONDO); pon(b & (raja > .05) & (raja < .085) & (pz > .1), CREMA)
    T *= (1 + .035 * np.clip(nz, -1.5, 1.5) * ~es(Z.OJO))[..., None]
    ix = distance_transform_edt(~usado, return_distances=False, return_indices=True); return np.clip(T[ix[0], ix[1]], 0, 1)


def emblema(img, x, y, r, esc):
    """escudo: dos hoces cruzadas dentro de un aro"""
    s = 16; P = lambda q: np.rint((np.asarray(q) * r * esc + [x, y]) * s).astype(np.int32); a = np.linspace(0, 2 * np.pi, 60); c = tuple(float(v) for v in CREMA); h = tuple(float(v) for v in HONDO)
    aro = lambda R: np.stack([np.cos(a), np.sin(a)], 1) * R
    cv2.fillPoly(img, [P(aro(1))], c, cv2.LINE_AA, 4); cv2.fillPoly(img, [P(aro(.86))], h, cv2.LINE_AA, 4)
    g = np.linspace(-.35, 2.5, 24)
    for k in (-1, 1):
        hoja = np.concatenate([np.stack([np.cos(g), np.sin(g)], 1) * .52, (np.stack([np.cos(g), np.sin(g)], 1) * .52 * np.array([1, .72]) + [-.02, -.02])[::-1]]); hoja = hoja * [k, 1] + [k * .12, .08]
        cv2.fillPoly(img, [P(hoja)], c, cv2.LINE_AA, 4); cv2.fillPoly(img, [P(np.array([(k * .60, -.05), (k * .68, .0), (-k * .34, -.70), (-k * .42, -.62)]))], c, cv2.LINE_AA, 4)


def escamas(b, filas, columnas, desde, hasta, eje_u, gana, sem):
    """triángulos de escama (uroko): apretados en el ruedo y cada vez más sueltos hacia arriba"""
    h, w = b.shape[:2]; r = np.random.default_rng(sem); im = b.copy(); s = 16
    for f in range(filas):
        for c in range(columnas):
            q0, q1 = desde + (hasta - desde) * f / filas, desde + (hasta - desde) * (f + 1) / filas; a = (c + .5 * (f % 2)) / columnas; m = .5 / columnas
            if r.random() > gana(a + m) * ((f + 1) / filas) ** 1.3: continue
            for tri in ([(a, q1), (a + 2 * m, q1), (a + m, q0)],): cv2.fillPoly(im, [np.rint(np.array([eje_u(*p) for p in tri]) * [w, h] * s).astype(np.int32)], tuple(float(v) for v in (CREMA if r.random() < .8 else OCRE)), cv2.LINE_AA, 4)
    b[:] = im


def kimono(telas, N=2048):
    """telas: los puntos en el espacio de falda, torso y manga, para que los dibujos no salgan estirados"""
    T = np.tile(NEGRO, (N, N, 1)).astype(np.float32)
    def zona(R): x, y, w, h = [int(round(v * N)) for v in R]; return T[y:y + h, x:x + w]
    def escudo(b, u, v, radio, tela):
        nu, nv = tela.shape[:2]; i, j = int(u * nu) % nu, int(v * nv); du = np.linalg.norm(np.gradient(tela, axis=0), axis=2)[i, j] * nu / b.shape[1]; dv = np.linalg.norm(np.gradient(tela, axis=1), axis=2)[i, j] * nv / b.shape[0]
        im = b.copy(); emblema(im, u * b.shape[1], v * b.shape[0], radio, np.array([1 / du, 1 / dv])); b[:] = im
    # falda: v = 0 es la cintura
    b = zona(Z.R_FALDA); h, w = b.shape[:2]; v = np.linspace(0, 1, h)[:, None] * np.ones((1, w)); u = np.linspace(0, 1, w)[None] * np.ones((h, 1))
    b[v > .60] = HONDO; ang = lambda a: abs((a * 400 - 26 + 180) % 360 - 180); escamas(b, 6, 76, .56, .91, lambda a, q: (a, q), lambda a: 1.05 if ang(a) < 48 or ang(a) > 130 else .25, 5)
    b[v > .955] = CREMA; b[(v > .925) & (v < .935)] = CREMA; b[(u > .988) | (u < .005)] = CREMA
    b = zona(Z.R_TORSO); escudo(b, .5, .56, .42, telas[1])
    # manga: u da la vuelta (arriba, un lado, abajo, el otro lado); v va del hombro a la boca
    b = zona(Z.R_MANGA); h, w = b.shape[:2]; v = np.linspace(0, 1, h)[:, None] * np.ones((1, w)); u = np.linspace(0, 1, w)[None] * np.ones((h, 1)); b[1 - np.abs(u * 2 - 1) > .62] = HONDO
    for lado in (0, 1): escamas(b, 6, 9, .58, .93, (lambda a, q: (q / 2, a)) if lado == 0 else (lambda a, q: (1 - q / 2, a)), lambda a: 1.05 if a > .3 else .3, 8 + lado)
    b[v > .955] = CREMA; b[(v > .92) & (v < .932)] = CREMA
    b = zona(Z.R_CUELLO); b[:] = CREMA; b[int(b.shape[0] * .84):] = OCRE
    # faja: ocre apagado con rombos negros
    b = zona(Z.R_FAJA); h, w = b.shape[:2]; b[:] = OCRE; X, Y = np.meshgrid(np.arange(w), np.arange(h)); p = h / 3.2; d = np.abs((X / p) % 1 - .5) + np.abs((Y / p) % 1 - .5); b[(d > .38) & (d < .46)] = HONDO; b[d < .12] = HONDO; b[:int(h * .10)] = HONDO; b[int(h * .90):] = HONDO
    b = zona(Z.R_BUF); b[:] = NEGRO; Y = np.linspace(0, 1, b.shape[0]); b[(Y < .07) | (Y > .93)] = HONDO
    b = zona(Z.R_COLA); h, w = b.shape[:2]; b[:] = OCRE; Y = np.linspace(0, 1, h)[:, None] * np.ones((1, w)); X = np.linspace(0, 1, w)[None] * np.ones((h, 1)); b[(Y < .10) | (Y > .90) | (X > .80)] = HONDO; b[(X > .84) & (X < .88)] = CREMA
    for n, c in dict(forro=FORRO, ribete=CREMA, interior=HONDO, sombra=SOMBRIO, cordon=CREMA, tela=NEGRO).items():
        x, y = [int(k * N) for k in Z.LISOS[n]]; T[y - 60:y + 60, x - 60:x + 60] = c
    return np.clip(T, 0, 1)
