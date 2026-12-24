"""Las dos texturas de la mantis: la del cuerpo (según la parte y la posición) y la del kimono (dibujada plana)."""
import numpy as np, cv2
from scipy.ndimage import distance_transform_edt, gaussian_filter
import piezas as Z

hexc = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
VERDE, SOMBRA, CLARO, TINTA = hexc('6E9F3A'), hexc('38591F'), hexc('A9C75C'), hexc('1b1d24')
BLANCO, ROSA, FUERTE = hexc('F8F3EF'), hexc('EE9DB5'), hexc('C2476F')
OSCURO, CREMA, PALIDO = hexc('8E2C50'), hexc('F3DFA8'), hexc('FBDCE4')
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
    adentro = f & (normal[..., 0] * np.sign(x) < -.15); pon(adentro & (R < .30), TINTA); pon(adentro & (R < .20), FUERTE); pon(adentro & (R < .10), hexc('FDF7E6'))
    h = es(Z.HOJA); pon(h & (lo < -.2), CLARO); pon(h & (t > .72), mez(VERDE, SOMBRA, (t - .72) * 6)[h & (t > .72)]); pon(h & (t > .90), TINTA); pon(h & (lo > .75) & (t < .72), SOMBRA)
    e = es(Z.ESPINA); pon(e, hexc('EFE3B0')); pon(e & (t > .55), hexc('4a2438'))
    # cabeza
    c = es(Z.CABEZA); p = np.stack([ax, y, z], -1) - Z.CAB; px, py, pz = [p[..., i] for i in range(3)]
    pon(c & (py < -.05) & (pz < .10 - .6 * px), CLARO); pon(c & (pz > .60) & (py > -.33), SOMBRA, .7); pon(c & (px < .035) & (pz > -.2) & (pz < .75), SOMBRA)
    pon(c & (np.abs(px - .10 - (.30 - pz) * .17) < .02) & (pz < .16) & (pz > -.55) & (py < 0), SOMBRA); pon(c & (pz < -.86), SOMBRA)
    pon(es(Z.MANDIBULA), SOMBRA); pon(es(Z.MANDIBULA) & (t > .6), TINTA); pon(es(Z.ANTENA), SOMBRA); pon(es(Z.ANTENA) & (t < .09), CLARO); pon(es(Z.ANTENA) & (np.sin(t * 62) > .8), VERDE); pon(es(Z.OCELO), hexc('F3DFA8'))
    # ojo claro con la pupila falsa de las mantis, que siempre parece mirarte
    o = es(Z.OJO); pon(o, hexc('F0E48C')); u = p - np.array([.90, -.10, .32])
    g = np.hypot((u[..., 0] + .05 + .30 * u[..., 2]) / .60, (u[..., 2] - .0)) ; pon(o & (py < -.12) & (g < .235), hexc('C99A2E')); pon(o & (py < -.12) & (g < .165), TINTA)
    b = u[..., 2] - .13 - .45 * u[..., 0]; pon(o & (b > 0), VERDE); pon(o & (np.abs(b) < .022), TINTA)      # párpado: baja hacia el medio, mirada severa
    pon(o & (py > .16), VERDE)
    T *= (1 + .035 * np.clip(nz, -1.5, 1.5) * ~es(Z.OJO, Z.OCELO))[..., None]
    ix = distance_transform_edt(~usado, return_distances=False, return_indices=True); return np.clip(T[ix[0], ix[1]], 0, 1)


def flor(img, x, y, r, giro, petalo, centro, raya, esc=(1, 1)):
    """flor de cinco pétalos con la punta partida"""
    s = 16; o = np.array([x, y]); P = lambda q: np.rint((np.asarray(q) * esc + o) * s).astype(np.int32); g_ = max(1, int(r * min(esc) * .05))
    for k in range(5):
        a = giro + k * 2 * np.pi / 5; d, l = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)]); g = np.linspace(0, 1, 14); w = .40 * np.sin(np.pi * g ** .8) ** .8
        q = np.concatenate([np.outer(g, d) + np.outer(w, l), [d * .86], (np.outer(g, d) - np.outer(w, l))[::-1]]); q[13] = d * .99 + l * .13; q[15] = d * .99 - l * .13; q = P(q * r)
        cv2.fillPoly(img, [q], petalo, cv2.LINE_AA, 4); cv2.polylines(img, [q], True, raya, g_, cv2.LINE_AA, 4)
        cv2.line(img, tuple(P(d * r * .15)), tuple(P(d * r * .55)), raya, g_, cv2.LINE_AA, 4)
    c = np.linspace(0, 6.283, 20); cv2.fillPoly(img, [P(np.stack([np.cos(c), np.sin(c)], 1) * r * .18)], centro, cv2.LINE_AA, 4)


def kimono(telas, N=2048):
    """telas: los puntos en el espacio de falda, torso y manga, para que las flores no salgan estiradas"""
    T = np.tile(BLANCO, (N, N, 1)).astype(np.float32); r = np.random.default_rng(11); col = lambda c: tuple(float(v) for v in c)
    def zona(R): x, y, w, h = [int(round(v * N)) for v in R]; return T[y:y + h, x:x + w]
    def flores(b, n, donde, radios, tela, sep=1.12):
        """radios en unidades del modelo"""
        nu, nv = tela.shape[:2]; du = np.linalg.norm(np.gradient(tela, axis=0), axis=2) * nu / b.shape[1]; dv = np.linalg.norm(np.gradient(tela, axis=1), axis=2) * nv / b.shape[0]
        h, w = b.shape[:2]; im = b.copy(); ya = []
        for _ in range(9000):
            if len(ya) >= n: break
            x, y = r.random() * w, r.random() * h; q = r.uniform(*radios)
            i, j = int(x / w * nu), int(y / h * nv); lugar = tela[i, j]
            if not donde(x / w, y / h) or any(np.linalg.norm(lugar - a) < (q + d) * sep for a, d in ya): continue
            z = r.random(); ya.append((lugar, q)); flor(im, x, y, q, r.random() * 6, col(FUERTE if z < .34 else ROSA if z < .67 else BLANCO), col(CREMA), col(OSCURO if z < .34 else FUERTE), (1 / max(du[i, j], 1e-3), 1 / max(dv[i, j], 1e-3)))
        for _ in range(n * 2):                                                    # pétalos sueltos
            x, y = r.random() * w, r.random() * h
            i, j = int(x / w * nu), int(y / h * nv)
            if donde(x / w, y / h): cv2.ellipse(im, (int(x), int(y)), (int(.06 / max(du[i, j], 3e-3)), int(.045 / max(dv[i, j], 3e-3))), r.random() * 180, 0, 360, col(ROSA), -1, cv2.LINE_AA)
        b[:] = im
    # falda: blanca arriba, se tiñe de rosa hacia el ruedo; v = 0 es la cintura
    b = zona(Z.R_FALDA); h, w = b.shape[:2]; v = np.linspace(0, 1, h)[:, None] * np.ones((1, w)); u = np.linspace(0, 1, w)[None] * np.ones((h, 1)); on = .025 * np.sin(u * 40) + .015 * np.sin(u * 93 + 1)
    b[:] = mez(BLANCO, PALIDO, (v + on > .50) * 1.); b[:] = mez(b, ROSA, (v + on > .76) * .85)
    ang = lambda a: abs((a * 400 - 26 + 180) % 360 - 180); flores(b, 34, lambda a, c: .30 < c < .86 and (ang(a) < 42 or ang(a) > 135), (.17, .36), telas[0]); b[v > .945] = FUERTE; b[(v > .925) & (v < .933)] = FUERTE
    b[(u > .985)] = FUERTE; b[(u > .975) & (u < .979)] = FUERTE; b[u < .006] = FUERTE
    b = zona(Z.R_TORSO); flores(b, 11, lambda a, c: c > .45 and (.12 < a < .88), (.12, .20), telas[1])
    # manga: u da la vuelta (arriba, un lado, abajo, el otro lado); v va del hombro a la boca
    b = zona(Z.R_MANGA); h, w = b.shape[:2]; v = np.linspace(0, 1, h)[:, None] * np.ones((1, w)); u = np.linspace(0, 1, w)[None] * np.ones((h, 1)); baja = 1 - np.abs(u * 2 - 1); on = .012 * np.sin(v * 21)
    b[:] = mez(b, PALIDO, (baja + on > .60) * 1.); b[:] = mez(b, ROSA, (baja + on > .76) * .85); flores(b, 20, lambda a, c: 1 - abs(a * 2 - 1) > .42 and .28 < c < .86, (.14, .27), telas[2]); b[v > .95] = FUERTE; b[(v > .925) & (v < .934)] = FUERTE
    b = zona(Z.R_CUELLO); b[:] = FUERTE; b[int(b.shape[0] * .86):] = ROSA
    # faja: rosa fuerte con rombos
    b = zona(Z.R_FAJA); h, w = b.shape[:2]; b[:] = FUERTE; X, Y = np.meshgrid(np.arange(w), np.arange(h)); p = h / 3.2; d = np.abs((X / p) % 1 - .5) + np.abs((Y / p) % 1 - .5); b[(d > .40) & (d < .46)] = ROSA; b[d < .10] = CREMA; b[:int(h * .10)] = OSCURO; b[int(h * .90):] = OSCURO
    b = zona(Z.R_MONO); h, w = b.shape[:2]; b[:] = FUERTE; Y = np.linspace(0, 1, h)[:, None] * np.ones((1, w)); b[(Y < .09) | (Y > .91)] = ROSA; b[np.abs(Y - .5) < .012] = OSCURO; b[np.abs(np.abs(Y - .5) - .2) < .010] = OSCURO
    b = zona(Z.R_COLA); h, w = b.shape[:2]; b[:] = FUERTE; Y = np.linspace(0, 1, h)[:, None] * np.ones((1, w)); X = np.linspace(0, 1, w)[None] * np.ones((h, 1)); b[(Y < .10) | (Y > .90) | (X > .95)] = ROSA; flores(b, 5, lambda a, c: a > .45 and .3 < c < .7, (.13, .17), telas[3])
    for n, c in dict(rosa=ROSA, fuerte=FUERTE, blanco=BLANCO, oscuro=OSCURO, crema=CREMA, palido=PALIDO).items():
        x, y = [int(k * N) for k in Z.LISOS[n]]; T[y - 60:y + 60, x - 60:x + 60] = c
    return np.clip(T, 0, 1)
