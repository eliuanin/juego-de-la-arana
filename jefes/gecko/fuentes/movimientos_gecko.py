"""Los movimientos de Yamori para el juego. Lo usa armar_gecko.py, que le pasa las herramientas de posar.
En los ejes de Blender: mira hacia -Y. Girar en X negativo levanta la cabeza y el pecho; en X positivo, la cola.
El farol y la soga no van acá: en el juego cuelgan y vuelan por código (juego/jefes/gecko/farol_gecko.gd)."""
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

    # ---------- andar: en diagonal y culebreando, como un gecko. Una vuelta recorre PASO / APOYA ----------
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
        q.update(cola(eul, COLA, 0., .20, w + .4)); return q, Vector((.05 * s(w), 0, -.08 + .055 * s(2 * w + 1.2))), pies, dobla
    accion('andar', N, andar, 1)

    # ---------- el salto a otra superficie, en tres partes: se encoge, vuela y se planta ----------
    def mezcla(A, B, k):
        z = {}
        for n in A: z[n] = [x + (y - x) * k for x, y in zip(A[n], B[n])]
        return z
    QUIETO = dict(cadera=(.02, 0, 0), lomo=(-.05, 0, 0), pecho=(-.10, 0, 0), cuello=(-.10, 0, 0), cabeza=(.16, 0, 0), mandibula=(0, 0, 0), cola0=(.05, 0, 0), cola=COLA, baja=(0, 0, 0), mano=(0, 0, 0), pie=(0, 0, 0))
    ENCOGE = dict(QUIETO, cadera=(.10, 0, 0), lomo=(.10, 0, 0), pecho=(.02, 0, 0), cuello=(-.30, 0, 0), cabeza=(-.10, 0, 0), cola=[.30, .50, .50, .40, .30, .25, .20], baja=(0, .75, -.50))
    EMPUJA = dict(QUIETO, cadera=(-.18, 0, 0), lomo=(-.14, 0, 0), pecho=(-.20, 0, 0), cuello=(-.10, 0, 0), cabeza=(.20, 0, 0), mandibula=(.15, 0, 0), cola0=(-.05, 0, 0), cola=[-.10, -.08, -.05, 0, .05, .08, .10], baja=(0, -.6, .35), mano=(.10, -.9, 1.0), pie=(.10, 1.5, .10))
    ALCANZA = dict(QUIETO, cadera=(.12, 0, 0), lomo=(.10, 0, 0), pecho=(-.12, 0, 0), cuello=(-.28, 0, 0), cabeza=(-.10, 0, 0), mandibula=(.35, 0, 0), cola=[.10, .22, .28, .28, .22, .15, .10], baja=(0, .1, .55), mano=(.45, -1.25, .10), pie=(.40, -.7, .05))
    APLASTA = dict(QUIETO, cadera=(.04, 0, 0), lomo=(.08, 0, 0), pecho=(.10, 0, 0), cuello=(.10, 0, 0), cabeza=(-.12, 0, 0), mandibula=(.25, 0, 0), cola=[-.05, .10, .30, .42, .45, .40, .30], baja=(0, -.15, -.62), mano=(.40, -.35, 0), pie=(.40, -.25, 0))
    REBOTA = dict(QUIETO, pecho=(-.18, 0, 0), cuello=(-.16, 0, 0), cola=[.30, .52, .55, .45, .36, .30, .25], baja=(0, .05, .10), mano=(.10, -.08, 0), pie=(.10, -.06, 0))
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
    accion('planta', 11, partes([(0, ALCANZA), (2, APLASTA), (4, APLASTA), (8, REBOTA), (11, QUIETO)]), 1)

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
        k = math.exp(-t / 3.5) * min(t / 1.5, 1)
        q = {'cadera': eul(.05 * k, 0, .10), 'lomo': eul(.22 * k - .05, 0, -.10), 'pecho': eul(.22 * k - .10, 0, -.12), 'cuello': eul(-.35 * k - .1), 'cabeza': eul(-.30 * k + .16, .25 * k, .2 * k), 'mandibula': eul(.55 * k), 'cola0': eul(.05)}
        q.update(cola(eul, [x * (1 + .5 * k) for x in COLA], .10 * k)); return q, Vector((0, .25 * k, -.18 * k)), {}
    accion('encaja', 14, encaja, 1)

    # ---------- cae muerto: pega contra el piso, rebota apenas y se desinfla con la cola tirada ----------
    def cae(t):
        def paso(a, b): k = min(max((t - a) / (b - a), 0), 1); return k * k * (3 - 2 * k)
        k, g, r = paso(0, 4), paso(5, 13), s(math.pi * min(max((t - 4) / 7, 0), 1)) * .5
        q = {'cadera': eul(.02 - .02 * k, .12 * g, .10), 'lomo': eul(-.05 - .12 * r + .03 * k, 0, .10 * g), 'pecho': eul(.12 * k - .30 * r, 0, .12 * g), 'cuello': eul(-.10 + .30 * k - .40 * r, 0, .15 * g), 'cabeza': eul(.16 - .10 * k - .25 * r, .32 * g, .28 * g), 'mandibula': eul(.55 * k - .22 * g), 'cola0': eul(.05 - .10 * k)}
        q.update(cola(eul, [x * (1 - k) + y * k + .10 * r for x, y in zip(COLA, [-.10, -.02, 0, 0, 0, 0, 0])], .16 * g))
        return q, Vector((0, 0, -.60 * k + .22 * r)), {'mano_L': Vector((.55 * k, -.3 * k, 0)), 'mano_R': Vector((-.45 * k, .5 * k, 0)), 'pie_L': Vector((.3 * k, .8 * k, 0)), 'pie_R': Vector((-.4 * k, .2 * k, 0))}
    accion('cae', 26, cae, 1)

    # ---------- los ataques: poses clave, en segundos. Los tiempos mandan en juego/jefes/gecko/ataques_gecko.gd ----------
    BASE = dict(cadera=(.02, 0, .10), lomo=(-.05, 0, -.10), pecho=(-.10, 0, -.12), cuello=(-.10, 0, 0), cabeza=(.16, 0, 0), mandibula=(0, 0, 0), cola0=(.05, 0, 0), cola=COLA, lado=[0.] * 7, baja=(0, 0, 0),
                mano_L=(0, 0, 0), mano_R=(0, 0, 0), pie_L=(0, 0, 0), pie_R=(0, 0, 0))
    HUESOS = ('cadera', 'lomo', 'pecho', 'cuello', 'cabeza', 'mandibula', 'cola0')
    def p(**c): return {**BASE, **c}
    def claves(nombre, K, cada=2, vuelta=False):
        """K: [segundo, pose, cómo llega]. Llega: 's' suave, 'g' de golpe (acelera y se clava), 'l' parejo"""
        fin = round(K[-1][0] * FPS)
        def como(f):
            t = f / FPS
            for (a, x, *_), (b, y, *m) in zip(K, K[1:]):
                if t <= b + 1e-6: break
            k = min(max((t - a) / (b - a), 0), 1); m = m[0] if m else 's'; k = k * k * (3 - 2 * k) if m == 's' else k ** 2.2 if m == 'g' else k
            z = {n: [u + (v - u) * k for u, v in zip(x[n], y[n])] for n in BASE}
            q = {n: eul(*z[n]) for n in HUESOS}; q.update({f'cola{i + 1}': eul(z['cola'][i], 0, z['lado'][i]) for i in range(7)})
            return q, Vector(z['baja']), {n: Vector(z[n]) for n in PATAS}
        accion(nombre, fin, como, cada)

    # mordida, mordida, y el farol por arriba
    ARRIBA = [.42, .50, .30, .08, -.05, -.10, -.10]                     # la cola parada, el farol atrás y en lo alto
    PASA = [.62, .78, .74, .52, .30, .18, .10]                          # enroscada por arriba del lomo: el farol sale para adelante
    toma1 = p(baja=(0, .55, -.05), pecho=(-.16, 0, .06), cuello=(-.42, 0, .22), cabeza=(-.22, 0, .15), mandibula=(.75, 0, 0), lado=[.05] * 7)
    da1 = p(baja=(-.1, -.75, -.12), pecho=(.05, 0, -.16), cuello=(.16, 0, -.12), cabeza=(.02, 0, -.1), mandibula=(-.02, 0, 0), lado=[-.05] * 7, mano_L=(0, -.5, 0))
    toma2 = p(baja=(0, .45, -.05), pecho=(-.16, 0, -.30), cuello=(-.42, 0, -.25), cabeza=(-.22, 0, -.15), mandibula=(.80, 0, 0), lado=[-.05] * 7)
    da2 = p(baja=(.1, -.80, -.12), pecho=(.05, 0, .05), cuello=(.16, 0, .14), cabeza=(.02, 0, .1), mandibula=(-.02, 0, 0), mano_R=(0, -.5, 0))
    junta = p(baja=(0, .55, .10), cadera=(-.12, 0, 0), lomo=(-.16, 0, 0), pecho=(-.26, 0, 0), cuello=(-.20, 0, 0), cabeza=(.40, 0, 0), mandibula=(.15, 0, 0), cola=ARRIBA)
    suelta = p(baja=(0, -.45, -.38), cadera=(.06, 0, 0), lomo=(.05, 0, 0), pecho=(.10, 0, 0), cuello=(.10, 0, 0), cabeza=(-.12, 0, 0), mandibula=(.35, 0, 0), cola=PASA)
    claves('ronda', [(0, BASE), (.36, toma1), (.50, da1, 'g'), (.64, da1), (.92, toma2), (1.05, da2, 'g'), (1.20, da2), (1.62, junta), (1.80, junta), (2.0, suelta, 'g'), (2.3, suelta), (2.8, BASE)])

    # barrida: agazapado, la cola estirada atrás y al ras. El que gira es el juego, él entero
    raso = p(baja=(0, 0, -.42), lomo=(.02, 0, 0), pecho=(.04, 0, 0), cuello=(-.10, 0, 0), cabeza=(0, 0, 0), mandibula=(.20, 0, 0), cola0=(0, 0, 0), cola=[-.02, .03, .02, .02, .02, .02, .02])
    def lat(k): return {**raso, 'lado': [k * x for x in (.10, .13, .15, .16, .16, .15, .12)], 'lomo': (.02, 0, .22 * k), 'pecho': (.04, 0, .20 * k), 'cuello': (-.10, 0, .25 * k)}
    claves('barrida', [(0, BASE), (.45, lat(1.)), (.78, lat(1.15)), (.92, lat(-1.), 'l'), (1.22, lat(-1.)), (1.40, lat(-.5)), (1.68, lat(-1.15)), (1.82, lat(1.), 'l'), (2.12, lat(1.)), (2.6, BASE)])

    # embestida: se aplasta contra el piso y sale disparado
    chato = p(baja=(0, .75, -.56), lomo=(.02, 0, 0), pecho=(.02, 0, 0), cuello=(.04, 0, 0), cabeza=(-.08, 0, 0), mandibula=(.05, 0, 0), cola=[.10, .20, .20, .10, .0, .0, .0], mano_L=(.25, .25, 0), mano_R=(-.25, .25, 0))
    tirado = p(baja=(0, -.5, -.40), cuello=(-.18, 0, 0), cabeza=(-.18, 0, 0), mandibula=(.75, 0, 0), cola=[-.05, 0, .02, .02, .02, .02, .02], mano_L=(-.55, 1.5, .25), mano_R=(.55, 1.5, .25), pie_L=(-.3, 1.7, .2), pie_R=(.3, 1.7, .2))
    frena = p(baja=(0, .35, -.38), pecho=(-.12, 0, .12), cuello=(-.2, 0, .2), cabeza=(0, 0, .2), cola=[.05, .1, .12, .12, .1, .1, .1], lado=[.12] * 7, mano_L=(.2, -.7, 0), mano_R=(-.2, -.7, 0))
    claves('embestida', [(0, BASE), (.42, chato), (.78, {**chato, 'baja': (0, .95, -.58)}), (.88, tirado, 'g'), (1.16, tirado), (1.34, frena), (1.75, frena), (2.2, BASE)])

    # trepado, listo para saltarle: se encoge, abre toda la boca
    listo = p(baja=(0, .85, -.35), pecho=(-.10, 0, 0), cuello=(-.34, 0, 0), cabeza=(-.34, 0, 0), mandibula=(.95, 0, 0), cola=[.2, .3, .3, .2, .1, .05, .05], mano_L=(0, .2, 0), mano_R=(0, .2, 0))
    claves('apunta', [(0, BASE), (.40, listo), (1.0, {**listo, 'baja': (0, 1.0, -.40)})])
    # le cae encima mordiendo
    claves('cae_mordiendo', [(0, da1), (.12, {**da1, 'baja': (0, -.5, -.5)}, 'g'), (.40, {**da1, 'baja': (0, -.4, -.45)}), (.9, BASE)])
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
    ladea = p(cuello=(-.12, 0, .12), cabeza=(-.05, .38, .10), mandibula=(.35, 0, 0), pecho=(-.14, 0, -.05))
    claves('lame', [(0, BASE), (.25, ladea), (1.05, {**ladea, 'cabeza': (-.08, .30, .10)}), (1.4, BASE)])
