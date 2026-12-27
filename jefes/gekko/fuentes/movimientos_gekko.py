"""Los movimientos de Yamori para el juego. Lo usa armar_gekko.py, que le pasa las herramientas de posar.
En los ejes de Blender: mira hacia -Y. Girar en X negativo levanta la cabeza y el pecho; en X positivo, la cola.
El farol y la soga no van acá: en el juego cuelgan y vuelan por código (juego/jefes/gekko/farol_gekko.gd)."""
import math
from mathutils import Vector, Quaternion

FPS = 30
PATAS = ('mano_L', 'mano_R', 'pie_L', 'pie_R')
COLA = [.16, .42, .50, .46, .42, .36, .30]


def cola(eul, xs, z=0., onda=0., fase=0.):
    """la cola entera: cuánto se arquea en cada tramo, cuánto dobla para un costado y cuánto serpentea"""
    return {f'cola{i + 1}': eul(x, 0, z + onda * math.sin(fase - .7 * i)) for i, x in enumerate(xs)}


def armar(M):
    eul, accion = M.eul, M.accion
    s = math.sin

    # ---------- andar: en diagonal y culebreando, como un gekko. Una vuelta recorre PASO / APOYA ----------
    # apoyado casi la mitad de la vuelta; en el aire el pie sale despegando los dedos, pasa rápido por arriba y se planta de golpe
    PASO, APOYA, N = 2.0, .50, 20
    def pisada(u):
        u %= 1.
        if u < APOYA: return Vector((0, PASO * (u / APOYA - .5), 0)), 0.
        k = (u - APOYA) / (1 - APOYA); e = 1 - (1 - k) ** 2.2
        return Vector((0, PASO * (.5 - e), .62 * s(math.pi * k ** .8))), .9 * s(math.pi * min(k * 1.6, 1)) - .35 * s(math.pi * max(k * 1.6 - .6, 0))
    def andar(t):
        u = t / N; w = 2 * math.pi * u; P = {'mano_L': u, 'pie_R': u + .06, 'mano_R': u + .5, 'pie_L': u + .56}
        pies = {n: pisada(v)[0] for n, v in P.items()}; dobla = {n: eul(pisada(v)[1]) for n, v in P.items()}
        for n in pies: pies[n].x += (.22 if n.endswith('L') else -.22) * pies[n].z       # al pasar abre la pata para afuera
        g = .30 * s(w + .9); r = .09 * s(w + .4)
        q = {'cadera': eul(.02 + .03 * s(2 * w), r, g), 'lomo': eul(-.03, -r * .6, -g * .95), 'pecho': eul(-.05 - .03 * s(2 * w + .6), -r * .9, -g * .95), 'cuello': eul(-.08, 0, g * .45), 'cabeza': eul(.12 + .03 * s(2 * w + 1.4), r * .5, g * .55), 'mandibula': eul(.02), 'cola0': eul(.05, 0, -.5 * g)}
        q.update(cola(eul, COLA, 0., .09, w + .4)); return q, Vector((.05 * s(w), 0, -.08 + .055 * s(2 * w + 1.2))), pies, dobla
    accion('andar', N, andar, 1)

    # ---------- el salto a otra superficie, en tres partes: se encoge, vuela y se planta ----------
    def mezcla(A, B, k):
        z = {}
        for n in A: z[n] = [x + (y - x) * k for x, y in zip(A[n], B[n])]
        return z
    QUIETO = dict(cadera=(.02, 0, 0), lomo=(-.05, 0, 0), pecho=(-.10, 0, 0), cuello=(-.10, 0, 0), cabeza=(.16, 0, 0), mandibula=(0, 0, 0), cola0=(.05, 0, 0), cola=COLA, baja=(0, 0, 0), mano=(0, 0, 0), pie=(0, 0, 0))
    ENCOGE = dict(QUIETO, cadera=(.10, 0, 0), lomo=(.10, 0, 0), pecho=(.02, 0, 0), cuello=(-.30, 0, 0), cabeza=(-.10, 0, 0), cola0=(.12, 0, 0), cola=[.40, .58, .52, .36, .22, .12, .06], baja=(0, 1.05, -.62), mano=(.15, 0, 0), pie=(.10, -.3, 0))
    EMPUJA = dict(QUIETO, cadera=(-.18, 0, 0), lomo=(-.14, 0, 0), pecho=(-.20, 0, 0), cuello=(-.10, 0, 0), cabeza=(.20, 0, 0), mandibula=(.15, 0, 0), cola0=(-.05, 0, 0), cola=[-.10, -.08, -.05, 0, .05, .08, .10], baja=(0, -.6, .35), mano=(.10, -.9, 1.0), pie=(.10, 1.5, .10))
    ALCANZA = dict(QUIETO, cadera=(.12, 0, 0), lomo=(.10, 0, 0), pecho=(-.12, 0, 0), cuello=(-.28, 0, 0), cabeza=(-.10, 0, 0), mandibula=(.35, 0, 0), cola=[.10, .22, .28, .28, .22, .15, .10], baja=(0, .1, .55), mano=(.45, -1.25, .10), pie=(.40, -.7, .05))
    APLASTA = dict(QUIETO, cadera=(.04, 0, 0), lomo=(.08, 0, 0), pecho=(.10, 0, 0), cuello=(.10, 0, 0), cabeza=(-.12, 0, 0), mandibula=(.25, 0, 0), cola0=(-.12, 0, 0), cola=[-.12, 0, .15, .30, .42, .46, .40], baja=(0, -.25, -.78), mano=(.62, -.45, 0), pie=(.60, -.30, 0))
    REBOTA = dict(QUIETO, pecho=(-.18, 0, 0), cuello=(-.16, 0, 0), cola=[.40, .62, .60, .45, .32, .22, .16], baja=(0, .10, .22), mano=(.10, -.08, 0), pie=(.10, -.06, 0))
    def partes(K):
        def como(f):
            for (a, x), (b, y) in zip(K, K[1:]):
                if f <= b: break
            k = min(max((f - a) / (b - a), 0), 1); z = mezcla(x, y, k * k * (3 - 2 * k)); L, R = {}, {}
            pies = {f'{n}_{l}': Vector((z[n][0] * d, z[n][1], z[n][2])) for n in ('mano', 'pie') for l, d in (('L', 1), ('R', -1))}
            q = {n: eul(*z[n]) for n in ('cadera', 'lomo', 'pecho', 'cuello', 'cabeza', 'mandibula', 'cola0')}; q.update(cola(eul, z['cola'])); return q, Vector(z['baja']), pies
        return como
    accion('encoge', 6, partes([(0, QUIETO), (4, ENCOGE), (6, mezcla(ENCOGE, EMPUJA, .15))]), 1)
    accion('vuela', 12, partes([(0, mezcla(ENCOGE, EMPUJA, .5)), (2, EMPUJA), (6, mezcla(EMPUJA, ALCANZA, .55)), (10, ALCANZA), (12, ALCANZA)]), 1)
    accion('planta', 13, partes([(0, ALCANZA), (1.5, APLASTA), (4, APLASTA), (8, REBOTA), (13, QUIETO)]), 1)

    # ---------- en el aire sin querer: patalea ----------
    def aire(t):
        w = 2 * math.pi * t / 12
        q = {'cadera': eul(-.10, 0, .12 * s(w)), 'lomo': eul(-.10, 0, -.16 * s(w)), 'pecho': eul(-.16, 0, .16 * s(w + 1)), 'cuello': eul(-.30, 0, .1 * s(w)), 'cabeza': eul(-.15), 'mandibula': eul(.65), 'cola0': eul(-.05)}
        q.update(cola(eul, [.05, .10, .15, .2, .2, .2, .2], 0., .30, w))
        pata = lambda d, f: Vector((.45 * d, .55 * s(w + f), .75 + .35 * math.cos(w + f)))
        return q, Vector((0, 0, .15)), {'mano_L': pata(1, 0), 'mano_R': pata(-1, 3.1), 'pie_L': pata(1, 1.6), 'pie_R': pata(-1, 4.7)}
    accion('aire', 12, aire, 1)

    # ---------- le pegan: se encoge de un sacudón ----------
    def encaja(t):
        k = min(t / 1.5, 1) * math.exp(-max(t - 1.5, 0) / 3.2) + .16 * math.exp(-t / 5) * s(t * .9)
        q = {'cadera': eul(.10 * k, .10 * k, .10 + .22 * k), 'lomo': eul(.30 * k - .05, 0, -.10 - .26 * k), 'pecho': eul(.26 * k - .10, .14 * k, -.12 - .26 * k), 'cuello': eul(-.55 * k - .1, 0, .30 * k), 'cabeza': eul(-.35 * k + .16, .50 * k, .40 * k), 'mandibula': eul(.85 * k), 'cola0': eul(.05, 0, -.2 * k)}
        q.update(cola(eul, [x * (1 + .5 * k) for x in COLA], -.16 * k, .10 * k, t * .6)); return q, Vector((.22 * k, .55 * k, -.32 * k)), {'mano_R': Vector((-.15 * k, .35 * k, .7 * k)), 'pie_L': Vector((.1 * k, .4 * k, 0))}
    accion('encaja', 18, encaja, 1)

    # ---------- cae muerto: pega contra el piso, rebota apenas y se desinfla con la cola tirada ----------
    def cae(t):
        def paso(a, b): k = min(max((t - a) / (b - a), 0), 1); return k * k * (3 - 2 * k)
        k, g, r = paso(0, 4), paso(5, 13), s(math.pi * min(max((t - 4) / 7, 0), 1)) * .5
        q = {'cadera': eul(.02 - .02 * k, .12 * g, .10), 'lomo': eul(-.05 - .12 * r + .03 * k, 0, .10 * g), 'pecho': eul(.12 * k - .30 * r, 0, .12 * g), 'cuello': eul(-.10 + .30 * k - .40 * r, 0, .15 * g), 'cabeza': eul(.16 - .10 * k - .25 * r, .32 * g, .28 * g), 'mandibula': eul(.55 * k - .22 * g), 'cola0': eul(.05 - .10 * k)}
        q.update(cola(eul, [x * (1 - k) + y * k + .10 * r for x, y in zip(COLA, [-.10, -.02, 0, 0, 0, 0, 0])], .16 * g))
        return q, Vector((0, 0, -.60 * k + .22 * r)), {'mano_L': Vector((.55 * k, -.3 * k, 0)), 'mano_R': Vector((-.45 * k, .5 * k, 0)), 'pie_L': Vector((.3 * k, .8 * k, 0)), 'pie_R': Vector((-.4 * k, .2 * k, 0))}
    accion('cae', 26, cae, 1)

    # ---------- los ataques: poses clave, en segundos. Los tiempos mandan en juego/jefes/gekko/ataques_gekko.gd ----------
    # Cada golpe: se junta exagerado (el aviso), sale de golpe con la cadera primero y la cabeza al final, y al clavarse
    # rebota un poco y se acomoda. La cola siempre llega tarde. Las patas que cambian de lugar dan el paso por el aire.
    BASE = dict(cadera=(.02, 0, .10), lomo=(-.05, 0, -.10), pecho=(-.10, 0, -.12), cuello=(-.10, 0, 0), cabeza=(.16, 0, 0), mandibula=(0, 0, 0), cola0=(.05, 0, 0), cola=COLA, lado=[0.] * 7, baja=(0, 0, 0),
                mano_L=(0, 0, 0), mano_R=(0, 0, 0), pie_L=(0, 0, 0), pie_R=(0, 0, 0))
    HUESOS = ('cadera', 'lomo', 'pecho', 'cuello', 'cabeza', 'mandibula', 'cola0')
    ATRASO = dict(baja=-.05, cadera=-.06, lomo=-.045, pecho=-.03, cuello=-.015, cabeza=0, mandibula=.0, cola0=0, mano_L=-.02, mano_R=-.02, pie_L=.03, pie_R=.05)
    REBOTE = dict(baja=.16, cadera=.18, lomo=.22, pecho=.24, cuello=.30, cabeza=.34, mandibula=0, cola0=.2)
    def p(de=BASE, **c): return {**de, **c}
    def llega(k, m):
        if m == 'g': return k ** 3                                      # acelera y se clava
        if m == 'l': return k
        if m == 'o': return 1 + 2.4 * (k - 1) ** 3 + 1.4 * (k - 1) ** 2  # sale rápido, se pasa y vuelve
        if m == 'f': return 1 - (1 - k) ** 3                             # sale rápido y frena
        return k * k * k * (k * (6 * k - 15) + 10)
    def claves(nombre, K, cada=1):
        """K: [segundo, pose, cómo llega]. Llega: 's' suave, 'g' de golpe, 'f' frenando, 'o' se pasa y vuelve, 'l' parejo"""
        K = [(*k, 's')[:3] for k in K]; fin = round(K[-1][0] * FPS)
        def canal(n, t, i=None):
            """el valor de una parte en ese momento, más el temblor que le queda de los golpes que ya pegaron"""
            t = min(max(t, 0), K[-1][0])
            for (a, x, _), (b, y, m) in zip(K, K[1:]):
                if t <= b + 1e-6: break
            u = min(max((t - a) / (b - a), 0), 1); k = llega(u, m); X, Y = (x[n], y[n]) if i is None else ([x[n][i]], [y[n][i]])
            v = [p_ + (q_ - p_) * k for p_, q_ in zip(X, Y)]
            if n[:4] in ('mano', 'pie_'): v[2] += min(math.dist(X, Y), 1.4) * .38 * math.sin(math.pi * u ** .8)
            for (_, x, _), (b, y, m) in zip(K, K[1:]):
                if m == 'g' and t > b:
                    d = t - b; f = (REBOTE.get(n, 0) if i is None else .30) * math.exp(-7 * d) * s(19 * d); X, Y = (x[n], y[n]) if i is None else ([x[n][i]], [y[n][i]])
                    v = [w + (q_ - p_) * f for w, p_, q_ in zip(v, X, Y)]
            return v
        def como(f):
            t = f / FPS; resto = max(min((K[-1][0] - t) / .2, 1), 0)     # al final no queda nada atrasado
            q = {n: eul(*canal(n, t - ATRASO[n] * resto)) for n in HUESOS}
            q.update({f'cola{i + 1}': eul(canal('cola', t - (.01 + .022 * i) * resto, i)[0], 0, canal('lado', t - (.01 + .03 * i) * resto, i)[0]) for i in range(7)})
            return q, Vector(canal('baja', t - ATRASO['baja'] * resto)), {n: Vector(canal(n, t - ATRASO[n] * resto)) for n in PATAS}
        accion(nombre, fin, como, cada)

    # la ronda: mordida, mordida cruzada, y se para en dos patas para revolear el farol por arriba
    ARRIBA = [.50, .52, .30, .05, -.15, -.22, -.25]                     # la cola parada, el farol atrás y en lo alto
    PASA = [.75, .90, .80, .52, .25, .10, 0.]                           # enroscada por arriba del lomo: el farol sale para adelante
    LARGA = [.02, .12, .20, .24, .24, .22, .20]                         # tendida, de contrapeso
    toma1 = p(baja=(.25, 1.15, -.10), cadera=(.06, 0, .22), lomo=(-.26, 0, -.12), pecho=(-.44, .10, .10), cuello=(-.42, 0, .20), cabeza=(.42, 0, .12), mandibula=(.85, 0, 0), cola=[.30, .55, .58, .48, .36, .28, .20], lado=[.10] * 7, mano_R=(-.1, .3, 1.15))
    da1 = p(baja=(-.15, -1.25, -.18), cadera=(.10, 0, -.12), lomo=(.04, 0, -.06), pecho=(.12, -.08, -.14), cuello=(.16, 0, -.16), cabeza=(-.18, -.12, -.12), mandibula=(-.02, 0, 0), cola=LARGA, lado=[-.09] * 7, mano_R=(.1, -1.5, 0), mano_L=(0, -.5, 0), pie_L=(0, .7, 0), pie_R=(0, 1.1, 0))
    queda1 = p(da1, baja=(-.1, -.8, -.14), cola=[.10, .24, .32, .32, .28, .24, .20], pie_R=(0, .2, 0), pie_L=(0, .3, 0))
    toma2 = p(baja=(-.35, .95, -.05), cadera=(.06, 0, -.25), lomo=(-.24, .08, -.16), pecho=(-.40, .22, -.34), cuello=(-.34, .10, -.30), cabeza=(.34, .45, -.20), mandibula=(.95, 0, 0), cola=[.30, .52, .55, .48, .36, .28, .20], lado=[-.12] * 7, mano_L=(.35, .2, 1.25))
    da2 = p(baja=(.30, -1.35, -.20), cadera=(.10, 0, .16), lomo=(.04, 0, .12), pecho=(.12, -.12, .22), cuello=(.15, -.1, .26), cabeza=(-.16, -.42, .22), mandibula=(-.02, 0, 0), cola=LARGA, lado=[.11] * 7, mano_L=(-.35, -1.6, 0), mano_R=(0, -.5, 0), pie_R=(0, .7, 0), pie_L=(0, 1.1, 0))
    queda2 = p(da2, baja=(.2, -.8, -.16), cola=[.10, .24, .32, .32, .28, .24, .20], pie_L=(0, .2, 0), pie_R=(0, .3, 0))
    junta = p(baja=(0, 1.0, .30), cadera=(-.30, 0, 0), lomo=(-.40, 0, 0), pecho=(-.42, 0, 0), cuello=(-.10, 0, 0), cabeza=(.75, 0, 0), mandibula=(.25, 0, 0), cola0=(.20, 0, 0), cola=ARRIBA, mano_L=(.25, .5, 1.9), mano_R=(-.25, .7, 1.7))
    junta2 = p(junta, baja=(0, 1.2, .36), pecho=(-.48, 0, 0), cola=[.46, .46, .22, -.02, -.20, -.26, -.28], mano_L=(.35, .7, 2.1), mano_R=(-.35, .9, 1.9))
    suelta = p(baja=(0, -.75, -.25), cadera=(.20, 0, 0), lomo=(.04, 0, 0), pecho=(-.02, 0, 0), cuello=(-.16, 0, 0), cabeza=(-.12, 0, 0), mandibula=(.70, 0, 0), cola0=(-.10, 0, 0), cola=PASA, mano_L=(.35, -.8, 0), mano_R=(-.35, -.8, 0))
    claves('ronda', [(0, BASE), (.30, toma1, 'f'), (.38, toma1), (.50, da1, 'g'), (.66, queda1, 'f'), (.90, toma2, 's'), (.94, toma2), (1.05, da2, 'g'), (1.22, queda2, 'f'), (1.60, junta, 's'), (1.85, junta2), (2.0, suelta, 'g'), (2.34, suelta), (2.8, BASE)])

    # la barrida: se agacha y se enrosca para un lado, y suelta el giro con todo. El que gira es el juego, él entero
    raso = p(baja=(0, 0, -.55), lomo=(.02, 0, 0), pecho=(.04, 0, 0), cuello=(-.14, 0, 0), cabeza=(.02, 0, 0), mandibula=(.20, 0, 0), cola0=(-.02, 0, 0), cola=[-.02, .03, .02, .02, .02, .02, .02], mano_L=(.35, .1, 0), mano_R=(-.35, .1, 0), pie_L=(.3, 0, 0), pie_R=(-.3, 0, 0))
    def lat(k, rolo=0., boca=.2): return p(raso, lado=[k * x for x in (.16, .20, .24, .26, .26, .24, .20)], cadera=(.02, rolo, .16 * k), lomo=(.02, 0, .30 * k), pecho=(.02, -rolo * .5, .34 * k), cuello=(-.14, 0, .36 * k), cabeza=(.02, 0, .30 * k), mandibula=(boca, 0, 0))
    def gira(k): return p(lat(k * .55, .20 * k, .75), baja=(0, 0, -.30), mano_L=(.75, .5, .30), mano_R=(-.75, .5, .30), pie_L=(.6, .3, .10), pie_R=(-.6, .3, .10))
    claves('barrida', [(0, BASE), (.38, lat(1.), 's'), (.70, p(lat(1.28), baja=(0, .15, -.66)), 's'), (.84, gira(-1.), 'g'), (.98, gira(-1.1), 'l'), (1.10, lat(-1.0), 'f'), (1.30, lat(-.9)), (1.60, p(lat(-1.28), baja=(0, .15, -.66)), 's'), (1.74, gira(1.), 'g'), (1.88, gira(1.1), 'l'), (2.00, lat(1.), 'f'), (2.18, lat(.8)), (2.6, BASE)])

    # la embestida: se aplasta, menea la cadera como un gato, y sale disparado todo estirado; frena clavando las manos
    chato = p(baja=(0, 1.0, -.66), cadera=(.02, 0, 0), lomo=(.04, 0, 0), pecho=(.04, 0, 0), cuello=(.02, 0, 0), cabeza=(-.10, 0, 0), mandibula=(.10, 0, 0), cola0=(.10, 0, 0), cola=[.20, .28, .22, .10, .0, -.05, -.05], mano_L=(.45, .15, 0), mano_R=(-.45, .15, 0), pie_L=(.25, -.3, 0), pie_R=(-.25, -.3, 0))
    def menea(k): return p(chato, baja=(.16 * k, 1.15, -.60), cadera=(-.04, .10 * k, .20 * k), lomo=(.06, 0, -.16 * k), pecho=(.04, 0, -.08 * k), lado=[-.14 * k] * 7)
    tirado = p(baja=(0, -1.1, -.18), cadera=(-.04, 0, 0), lomo=(-.03, 0, 0), pecho=(-.06, 0, 0), cuello=(-.12, 0, 0), cabeza=(-.16, 0, 0), mandibula=(.95, 0, 0), cola0=(.10, 0, 0), cola=[.06, .04, .03, .04, .04, .04, .04], mano_L=(.10, 1.8, .55), mano_R=(-.10, 1.8, .55), pie_L=(.05, 2.0, .50), pie_R=(-.05, 2.0, .50))
    frena = p(baja=(.15, .75, -.20), cadera=(.20, .12, .30), lomo=(-.04, 0, .14), pecho=(-.26, 0, .10), cuello=(-.30, 0, .12), cabeza=(.10, 0, .15), mandibula=(.35, 0, 0), cola0=(-.10, 0, 0), cola=[.30, .45, .48, .40, .30, .20, .15], lado=[.16] * 7, mano_L=(.5, -1.0, 0), mano_R=(-.5, -1.2, 0), pie_L=(.3, -.5, .15), pie_R=(-.3, -.2, .15))
    asienta = p(baja=(.05, .15, -.40), pecho=(-.12, 0, .05), cola=[.10, .24, .34, .34, .30, .25, .20], mano_L=(.2, -.2, 0), mano_R=(-.2, -.2, 0))
    claves('embestida', [(0, BASE), (.30, chato, 'f'), (.42, menea(1.)), (.54, menea(-1.)), (.66, menea(1.)), (.78, p(chato, baja=(0, 1.35, -.70))), (.88, tirado, 'g'), (1.14, tirado), (1.30, frena, 'f'), (1.42, frena), (1.62, asienta, 'o'), (1.80, asienta), (2.2, BASE)])

    # trepado, listo para saltarle: se junta para atrás, menea la cadera y abre toda la boca
    listo = p(baja=(0, 1.05, -.42), cadera=(-.04, 0, .12), lomo=(.02, 0, -.10), pecho=(-.10, 0, 0), cuello=(-.38, 0, 0), cabeza=(-.34, 0, 0), mandibula=(1.0, 0, 0), cola0=(.10, 0, 0), cola=[.30, .38, .34, .20, .10, .02, 0.], lado=[.12] * 7, mano_L=(.25, 0, 0), mano_R=(-.25, 0, 0), pie_L=(.1, -.25, 0), pie_R=(-.1, -.25, 0))
    otro = p(listo, cadera=(-.04, 0, -.12), lomo=(.02, 0, .10), lado=[-.12] * 7, baja=(0, 1.15, -.45))
    claves('apunta', [(0, BASE), (.24, listo, 'f'), (.38, otro), (.52, listo), (.66, otro), (.76, p(listo, lado=[0.] * 7, cadera=(-.04, 0, 0), lomo=(.02, 0, 0), baja=(0, 1.4, -.50))), (1.0, p(listo, lado=[0.] * 7, cadera=(-.04, 0, 0), lomo=(.02, 0, 0), baja=(0, 1.4, -.50)))])
    # le cae encima mordiendo: se aplasta contra el piso y la cola pega un latigazo
    aplasta = p(da1, baja=(0, -.7, -.70), cadera=(.02, 0, 0), pecho=(.22, 0, 0), cuello=(.20, 0, 0), cola0=(-.10, 0, 0), cola=[-.10, 0, .05, .08, .10, .10, .10], mano_L=(.55, -1.0, 0), mano_R=(-.55, -1.1, 0), pie_L=(.45, .3, 0), pie_R=(-.45, .4, 0))
    claves('cae_mordiendo', [(0, p(tirado, baja=(0, -.8, .1), mandibula=(1.0, 0, 0), mano_L=(.3, -1.0, .7), mano_R=(-.3, -1.0, .7))), (.08, aplasta, 'g'), (.24, p(aplasta, cola=[.45, .55, .50, .35, .2, .1, 0.])), (.50, p(da1, baja=(0, -.3, -.30), cola=[.30, .5, .5, .42, .34, .28, .22], mano_R=(0, -.4, 0), mano_L=(0, -.2, 0), pie_L=(0, .1, 0), pie_R=(0, .1, 0)), 's'), (.9, BASE)])
    # en el techo, con la cola para abajo y el farol en la punta de la soga
    def cuelga(f):
        w = 2 * math.pi * f / 60; q = {'cadera': eul(.02, 0, .08 * s(w)), 'lomo': eul(-.02, 0, -.06 * s(w)), 'pecho': eul(-.04, 0, -.06 * s(w)), 'cuello': eul(-.25), 'cabeza': eul(-.20), 'mandibula': eul(.12), 'cola0': eul(.20)}
        q.update(cola(eul, [.42, .42, .28, .10, 0, -.05, -.05], 0, .07, w)); return q, Vector((0, 0, -.10)), {}
    accion('cuelga', 60, cuelga, 3)
    # mareado, la cabeza da vueltas
    def mareado(f):
        w = 2 * math.pi * f / 42; q = {'cadera': eul(0, .05 * s(w), 0), 'lomo': eul(.02, 0, .05 * s(w)), 'pecho': eul(.06, .06 * s(w), .05 * s(w)), 'cuello': eul(.02 + .10 * math.cos(w), 0, .16 * s(w)), 'cabeza': eul(.10 + .10 * math.cos(w), .22 * s(w), .14 * s(w)), 'mandibula': eul(.30), 'cola0': eul(-.05)}
        q.update(cola(eul, [-.08, -.02, .02, .03, .04, .05, .05], .04, .06, w)); return q, Vector((.08 * s(w), 0, -.48)), {'mano_L': Vector((.4, .1, 0)), 'mano_R': Vector((-.4, .1, 0)), 'pie_L': Vector((.25, .3, 0)), 'pie_R': Vector((-.25, .3, 0))}
    accion('mareado', 42, mareado, 3)
    # se lame un ojo: la lengua la pone el juego
    ladea = p(baja=(.16, .10, -.12), cadera=(.02, .06, .16), lomo=(-.08, 0, -.20), pecho=(-.20, -.05, -.14), cuello=(-.16, 0, .16), cabeza=(-.05, .40, .16), mandibula=(.35, 0, 0))
    otro_lado = p(ladea, baja=(-.12, .05, -.02), cadera=(.02, -.05, .04), lomo=(-.10, 0, -.02), pecho=(-.26, .04, -.04), cabeza=(-.12, .30, .04))
    claves('lame', [(0, BASE), (.25, ladea, 'f'), (.62, otro_lado), (1.05, ladea), (1.4, BASE)])
