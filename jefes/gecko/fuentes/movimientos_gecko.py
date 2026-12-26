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
    PASO, APOYA, N = 1.9, .56, 24
    def pisada(u):
        """dónde está el pie en la vuelta: apoyado va para atrás, en el aire vuelve y se levanta"""
        u %= 1.
        if u < APOYA: return Vector((0, PASO * (u / APOYA - .5), 0))
        k = (u - APOYA) / (1 - APOYA); e = k * k * (3 - 2 * k); return Vector((0, PASO * (.5 - e), .42 * s(math.pi * k)))
    def andar(t):
        u = t / N; w = 2 * math.pi * u
        pies = {'mano_L': pisada(u), 'pie_R': pisada(u + .07), 'mano_R': pisada(u + .5), 'pie_L': pisada(u + .57)}
        g = .17 * s(w + .5)
        q = {'cadera': eul(.02, .03 * s(w), g), 'lomo': eul(-.03, 0, -g * .9), 'pecho': eul(-.06, -.03 * s(w), -g * .9), 'cuello': eul(-.06, 0, g * .5), 'cabeza': eul(.10, 0, g * .4), 'mandibula': eul(.02), 'cola0': eul(.05, 0, -.4 * g)}
        q.update(cola(eul, COLA, 0., .13, w)); return q, Vector((0, 0, -.06 + .03 * s(2 * w))), pies
    accion('andar', N, andar, 2)

    # ---------- en el aire: estirado, con las patas abiertas y las yemas para adelante ----------
    def aire(t):
        q = {'cadera': eul(-.06), 'lomo': eul(-.06), 'pecho': eul(-.10), 'cuello': eul(-.12), 'cabeza': eul(.05), 'mandibula': eul(.25), 'cola0': eul(-.05)}
        q.update(cola(eul, [-.05, .02, .05, .08, .10, .10, .10], 0., .05, t / 24 * 6.28))
        return q, Vector((0, 0, .15)), {'mano_L': Vector((.35, -1.15, .75)), 'mano_R': Vector((-.35, -1.15, .75)), 'pie_L': Vector((.3, 1.35, .55)), 'pie_R': Vector((-.3, 1.35, .55))}
    accion('aire', 24, aire, 3)

    # ---------- le pegan: se encoge de un sacudón ----------
    def encaja(t):
        k = math.exp(-t / 3.5) * min(t / 1.5, 1)
        q = {'cadera': eul(.05 * k, 0, .10), 'lomo': eul(.22 * k - .05, 0, -.10), 'pecho': eul(.22 * k - .10, 0, -.12), 'cuello': eul(-.35 * k - .1), 'cabeza': eul(-.30 * k + .16, .25 * k, .2 * k), 'mandibula': eul(.55 * k), 'cola0': eul(.05)}
        q.update(cola(eul, [x * (1 + .5 * k) for x in COLA], .10 * k)); return q, Vector((0, .25 * k, -.18 * k)), {}
    accion('encaja', 14, encaja, 1)

    # ---------- cae: se afloja, queda chato en el piso con la cola tirada ----------
    def cae(t):
        k = min(t / 16, 1); k = k * k * (3 - 2 * k); r = .06 * s(min(t / 5, 3.1)) * (1 - k)
        q = {'cadera': eul(.02 - .02 * k, .10 * k, .10), 'lomo': eul(-.05 * (1 - k) + r, 0, .10 * k), 'pecho': eul(.10 * k, 0, .12 * k), 'cuello': eul(-.10 + .28 * k, 0, .15 * k), 'cabeza': eul(.16 - .10 * k, .28 * k, .25 * k), 'mandibula': eul(.30 * k), 'cola0': eul(.05 - .10 * k)}
        q.update(cola(eul, [x * (1 - k) + y * k for x, y in zip(COLA, [-.10, -.02, 0, 0, 0, 0, 0])], .16 * k)); return q, Vector((0, 0, -.52 * k)), {}
    accion('cae', 30, cae, 2)
