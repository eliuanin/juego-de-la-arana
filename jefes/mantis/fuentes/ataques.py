"""Las animaciones de ataque de la mantis. No toca mallas, texturas ni esqueleto: abre jefes/mantis/mantis.blend,
rehace los ataques y deja mantis.blend y mantis.glb en CARPETA. Tarda unos segundos.
Uso: python3 ataques.py CARPETA      (pip install bpy numpy)
Después copiar los dos a jefes/mantis/ y el .glb también a juego/jefes/mantis/.

Una pose dice cuánto se aparta del reposo; lo que no nombra queda en guardia (QUIETO). Mira a -Y y su izquierda es +X.
  cad, cad_r   la cadera, que lleva todo el cuerpo: cuánto se corre, y cuánto gira (inclina, ladea, tuerce)
  pecho        gira arriba de la cadera, igual
  cab          la cabeza es respecto del mundo: en 0 mira al frente aunque el pecho gire
  L, R         cada brazo, en grados y respecto del pecho: hacia dónde va la coxa (costado, alto), hacia dónde va el
               fémur (costado, alto), hacia dónde mira el filo (costado, alto) y cuánto está plegada la hoja (150 plegada, 0 recta).
               "costado" 0 es al frente y crece hacia afuera; menos de 0 cruza al otro lado. "alto" 90 es arriba y puede pasarse.
Las distancias que recorre no van acá: las mueve el juego, con los tiempos de juego/jefes/mantis/ataques_mantis.gd.
"""
import bpy, math, os, sys
import numpy as np
from mathutils import Vector, Quaternion, Matrix
F = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, F + '/../../sapo/fuentes')
from movimientos import _curva, _resorte
FPS = 30
QUIETO = dict(cad=(0, 0, 0), cad_r=(0, 0, 0), pecho=(0, 0, 0), cab=(0, 0, 0), L=None, R=None)

# ---------- brazos (coxa, fémur, filo, plegado) ----------
ALTA = (35, 28, 40, 112, 8, 35, 70)            # atrás del hombro, lista para bajar
BAJA = (-8, -8, -32, -20, -55, -75, 18)        # terminó de bajar, cruzada adelante
BAJA2 = (-15, -28, -48, -48, -90, -60, 30)     # lo que sigue de largo
AFUERA = (70, 10, 95, 12, 35, 0, 40)           # abierta al costado, lista para cruzar
CRUZA = (0, 0, -30, 2, -115, 0, 15)            # cruzó de costado a costado
CRUZA2 = (-12, -6, -62, -6, -140, -10, 35)
ADENTRO = (-15, 8, -62, 38, 20, 25, 95)        # cruzada sobre el pecho, lista para un revés
REVES = (35, 0, 48, 2, 130, 0, 12)             # el revés, de adentro hacia afuera
REVES2 = (55, 5, 88, 8, 165, 5, 30)
JUNTO = (25, -45, 0, 55, 0, -20, 140)          # recogida mientras pega la otra
GUARDIA = (5, 5, -34, 62, 0, 0, 100)           # las dos cruzadas delante de la cara
VAINA_L = (30, -40, 100, -12, 60, -60, 140)    # plegada contra la cintura, como envainada
VAINA_R = (-20, -28, -75, -5, 10, -30, 125)
CAIDA = (12, -62, 5, -35, 0, -80, 70)          # brazos vencidos después de la ráfaga
ABIERTA = (72, 22, 88, 48, 25, 10, 55)         # los dos brazos bien abiertos
PICO = (22, 45, 10, 100, 0, 30, 40)            # las dos arriba de todo

def p(L=None, R=None, cad=(0, 0, 0), cad_r=(0, 0, 0), pecho=(0, 0, 0), cab=(0, 0, 0)): return dict(L=L, R=R, cad=cad, cad_r=cad_r, pecho=pecho, cab=cab)
def lado(l, golpea, otra, **k):
    """pose de un solo brazo: "l" es el que golpea. pecho y cadera se dan para la izquierda y se espejan."""
    e = 1 if l == 'L' else -1
    for n in ('pecho', 'cad_r', 'cab'):
        if n in k: a, b, c = k[n]; k[n] = (a, b * e, c * e)
    if 'cad' in k: a, b, c = k['cad']; k['cad'] = (a * e, b, c)
    return p(**{l: golpea, 'R' if l == 'L' else 'L': otra}, **k)
def tajo(l, t, otra=JUNTO, h=1.):
    """un hus de arriba hacia abajo que pega en el cuadro t: el pecho y la cadera lo empujan"""
    return [(t - 3, 's', lado(l, ALTA, otra, cad=(.1, .25, .05), cad_r=(-.05, 0, .12), pecho=(-.12, .06, .38 * h), cab=(.05, 0, .1))),
            (t, 'a', lado(l, BAJA, otra, cad=(-.05, -.45, -.25), cad_r=(.12, 0, -.15), pecho=(.28, -.06, -.42 * h), cab=(.1, 0, 0))),
            (t + 3, 'f', lado(l, BAJA2, otra, cad=(-.05, -.5, -.3), cad_r=(.14, 0, -.18), pecho=(.34, -.06, -.52 * h), cab=(.1, 0, 0)))]
def cruzado(l, t, otra=JUNTO, h=1.):
    """un hus de costado, a la altura del pecho"""
    return [(t - 3, 's', lado(l, AFUERA, otra, cad=(.05, .1, -.05), cad_r=(0, 0, .15), pecho=(0, -.05, .5 * h), cab=(.05, 0, .1))),
            (t, 'a', lado(l, CRUZA, otra, cad=(0, -.45, -.2), cad_r=(.08, 0, -.12), pecho=(.16, .08, -.35 * h), cab=(.08, 0, 0))),
            (t + 3, 'f', lado(l, CRUZA2, otra, cad=(0, -.5, -.22), cad_r=(.08, 0, -.18), pecho=(.18, .1, -.55 * h), cab=(.08, 0, 0)))]
def espejo(l): return 'R' if l == 'L' else 'L'

ATAQUES = {}
# 1. hus hus, pausa con las dos arriba, hus hus HUS
ATAQUES['combo'] = (112, [(0, 's', p()), (9, 's', lado('R', (45, 32, 50, 122, 8, 40, 85), GUARDIA, cad=(.15, .45, -.1), cad_r=(-.08, 0, .15), pecho=(-.16, .06, .5), cab=(.08, 0, .1))), (13, 's', lado('R', (45, 32, 50, 125, 8, 45, 85), GUARDIA, cad=(.15, .5, -.1), cad_r=(-.08, 0, .16), pecho=(-.18, .06, .52), cab=(.08, 0, .1))),
    *tajo('R', 18, ALTA)[1:], *tajo('L', 27, JUNTO),
    (39, 's', p(PICO, PICO, cad=(0, .55, .25), cad_r=(-.1, 0, 0), pecho=(-.30, 0, 0), cab=(.16, 0, 0))), (52, 's', p(PICO, PICO, cad=(0, .62, .28), cad_r=(-.1, 0, 0), pecho=(-.33, 0, 0), cab=(.18, 0, .06))),
    *cruzado('R', 58, ADENTRO)[1:], *cruzado('L', 67, JUNTO),
    (76, 's', p(ABIERTA, ABIERTA, cad=(0, .3, .1), pecho=(-.25, 0, 0), cab=(.1, 0, 0))), (79, 's', p(PICO, PICO, cad=(0, .4, .2), cad_r=(-.08, 0, 0), pecho=(-.34, 0, 0), cab=(.1, 0, 0))),
    (83, 'a', p(BAJA, BAJA, cad=(0, -.7, -.5), cad_r=(.2, 0, 0), pecho=(.42, 0, 0), cab=(.05, 0, 0))), (86, 'f', p(BAJA2, BAJA2, cad=(0, -.75, -.62), cad_r=(.22, 0, 0), pecho=(.50, 0, 0), cab=(.05, 0, 0))), (95, 's', p(BAJA2, BAJA2, cad=(0, -.65, -.55), cad_r=(.2, 0, 0), pecho=(.45, 0, 0), cab=(.05, 0, 0))), (112, 's', p())])
# 2. cruza las hojas y espera; el choque la sacude y contesta con un golpe fuerte
G0 = p(GUARDIA, GUARDIA, cad=(0, .15, -.25), pecho=(.02, 0, 0), cab=(.06, 0, 0))
ATAQUES['guardia'] = (30, [(0, 's', p()), (6, 'f', G0), (30, 's', p(GUARDIA, GUARDIA, cad=(0, .18, -.28), pecho=(.03, 0, 0), cab=(.06, 0, 0)))])
ATAQUES['contesta'] = (62, [(0, 's', G0), (2, 'a', p((25, 12, 5, 75, 0, 20, 85), (25, 12, 5, 75, 0, 20, 85), cad=(0, .75, -.2), cad_r=(-.08, 0, 0), pecho=(-.24, 0, 0), cab=(-.05, 0, 0))), (8, 's', lado('R', REVES2, ADENTRO, cad=(0, .5, -.35), pecho=(.05, 0, .35), cab=(.08, 0, .1))),
    (17, 's', lado('R', (50, 42, 55, 135, 5, 60, 60), (20, 0, -25, 20, -10, -40, 60), cad=(.2, .6, .15), cad_r=(-.12, 0, .3), pecho=(-.32, .1, .7), cab=(.12, 0, .05))), (23, 's', lado('R', (50, 45, 55, 140, 5, 65, 60), (20, 0, -25, 20, -10, -40, 60), cad=(.2, .68, .18), cad_r=(-.13, 0, .33), pecho=(-.36, .1, .76), cab=(.12, 0, .05))),
    (27, 'a', lado('R', BAJA, (60, -20, 100, -10, 60, -40, 60), cad=(-.1, -.95, -.6), cad_r=(.22, 0, -.2), pecho=(.45, -.08, -.55), cab=(.02, 0, 0))), (30, 'f', lado('R', BAJA2, (60, -20, 105, -10, 60, -40, 60), cad=(-.1, -1., -.75), cad_r=(.25, 0, -.24), pecho=(.56, -.08, -.7), cab=(.02, 0, 0))), (42, 's', lado('R', BAJA2, (55, -25, 95, -10, 60, -40, 70), cad=(-.1, -.95, -.7), cad_r=(.24, 0, -.22), pecho=(.52, -.08, -.65), cab=(.02, 0, 0))), (62, 's', p())])
# 4. se agacha con las hojas envainadas, no se mueve, y cruza la arena de un tajo; termina de espaldas y pliega la hoja despacio
V = p(VAINA_L, VAINA_R, cad=(0, .5, -.85), cad_r=(.1, 0, .25), pecho=(.34, 0, .45), cab=(.12, 0, 0))
ATAQUES['desenvaine'] = (105, [(0, 's', p()), (12, 's', V), (34, 's', p(VAINA_L, VAINA_R, cad=(0, .6, -.98), cad_r=(.1, 0, .3), pecho=(.38, 0, .52), cab=(.14, 0, 0))),
    (37, 'a', p(VAINA_L, ADENTRO, cad=(0, -.8, -.8), cad_r=(.2, 0, .1), pecho=(.42, 0, .2), cab=(0, 0, 0))), (40, 'a', p((60, -30, 120, -10, 70, -40, 110), REVES, cad=(0, -1.1, -.8), cad_r=(.18, 0, -.2), pecho=(.36, 0, -.55), cab=(0, 0, 0))), (43, 'f', p((60, -30, 125, -10, 70, -40, 110), REVES2, cad=(0, -1.0, -.82), cad_r=(.16, 0, -.3), pecho=(.32, 0, -.8), cab=(.1, 0, 0))),
    (62, 's', p((60, -30, 125, -10, 70, -40, 110), REVES2, cad=(0, -.9, -.8), cad_r=(.14, 0, -.28), pecho=(.30, 0, -.76), cab=(.22, 0, 0))), (72, 's', p(JUNTO, (45, -10, 70, 25, 30, -20, 60), cad=(0, -.4, -.5), cad_r=(.06, 0, -.1), pecho=(.15, 0, -.35), cab=(.25, 0, 0))), (84, 'a', p(JUNTO, (25, -40, 10, 55, 0, -20, 150), cad=(0, -.15, -.25), pecho=(.06, 0, -.1), cab=(.2, 0, 0))), (105, 's', p())])
# 5. hus hus, abre las dos bien grandes y las cierra como una tijera: la roja
T0 = p(ABIERTA, ABIERTA, cad=(0, .75, -.1), cad_r=(-.1, 0, 0), pecho=(-.30, 0, 0), cab=(.12, 0, 0))
ATAQUES['tijera'] = (100, [(0, 's', p()), (9, 's', lado('L', (45, 32, 50, 122, 8, 40, 85), GUARDIA, cad=(.15, .45, -.1), cad_r=(-.08, 0, .15), pecho=(-.16, .06, .5), cab=(.08, 0, .1))), (13, 's', lado('L', (45, 32, 50, 125, 8, 45, 85), GUARDIA, cad=(.15, .5, -.1), cad_r=(-.08, 0, .16), pecho=(-.18, .06, .52), cab=(.08, 0, .1))),
    *tajo('L', 18, AFUERA)[1:], *cruzado('R', 27, JUNTO),
    (39, 's', T0), (55, 's', p((80, 24, 98, 46, 25, 10, 35), (80, 24, 98, 46, 25, 10, 35), cad=(0, .95, -.2), cad_r=(-.12, 0, 0), pecho=(-.38, 0, 0), cab=(.16, 0, 0))),
    (59, 'a', p((8, 2, -14, 4, -110, 0, 28), (8, -8, -14, -8, -110, 0, 28), cad=(0, -1.0, -.45), cad_r=(.2, 0, 0), pecho=(.34, 0, 0), cab=(.02, 0, 0))), (62, 'f', p((-4, 4, -42, 6, -140, 0, 60), (-4, -8, -42, -8, -140, 0, 60), cad=(0, -1.1, -.55), cad_r=(.22, 0, 0), pecho=(.42, 0, 0), cab=(.02, 0, 0))), (78, 's', p((-4, 2, -40, 4, -140, 0, 65), (-4, -8, -40, -8, -140, 0, 65), cad=(0, -1.0, -.5), cad_r=(.2, 0, 0), pecho=(.38, 0, 0), cab=(.04, 0, 0))), (100, 's', p())])
# 11. frena un segundo con los brazos abiertos y mete cinco seguidos para adelante; al final queda vencida un rato
def rafaga():
    K = [(0, 's', p()), (8, 'f', p(ABIERTA, ABIERTA, cad=(0, .5, -.3), pecho=(-.15, 0, 0), cab=(.1, 0, 0))), (26, 's', p(ABIERTA, ABIERTA, cad=(0, .6, -.4), pecho=(-.18, 0, 0), cab=(.14, 0, 0))), (33, 's', lado('R', ALTA, AFUERA, cad=(.05, .7, -.45), cad_r=(-.06, 0, .15), pecho=(-.15, 0, .5), cab=(.12, 0, 0)))]
    t, l = 37, 'R'
    for i in range(5):
        k = [tajo, cruzado, tajo, cruzado, tajo][i]; sig = AFUERA if k is tajo else ALTA
        _, b, c = k(l, t, sig, .9 + .06 * i); K += [b, (c[0] - 1, c[1], c[2])]; l = espejo(l); t += 7
    f = K[-1][0]
    return 125, K + [(f + 8, 's', p(CAIDA, CAIDA, cad=(0, -.3, -.75), cad_r=(.12, 0, 0), pecho=(.42, 0, 0), cab=(.38, 0, 0))), (f + 20, 's', p(CAIDA, CAIDA, cad=(0, -.25, -.68), cad_r=(.12, 0, 0), pecho=(.36, 0, 0), cab=(.34, 0, 0))), (f + 30, 's', p(CAIDA, CAIDA, cad=(0, -.25, -.72), cad_r=(.12, 0, 0), pecho=(.40, 0, 0), cab=(.32, 0, 0))), (125, 's', p())]
ATAQUES['rafaga'] = rafaga()

# ---------- las poses que anuncian cada combo: llega rápido, se queda clavada y recién ahí arranca ----------
# Cada una tiene que ser otra silueta. La ráfaga (brazos abiertos), el desenvaine (agachada) y la clavada ya traen la suya.
def pose(q, r): return (45, [(0, 's', p()), (6, 'f', q), (45, 's', r)])
AL_CIELO, TENAZA = (18, 60, 4, 88, 0, 0, 4), (34, -18, 26, 4, -90, 0, 6)
ATAQUES['pose_combo'] = pose(p(AL_CIELO, AL_CIELO, cad=(0, .35, .32), cad_r=(-.08, 0, 0), pecho=(-.20, 0, 0), cab=(.12, 0, 0)), p(AL_CIELO, AL_CIELO, cad=(0, .40, .36), cad_r=(-.09, 0, 0), pecho=(-.23, 0, 0), cab=(.14, 0, 0)))
ATAQUES['pose_tijera'] = pose(p(TENAZA, TENAZA, cad=(0, .35, -.75), cad_r=(.12, 0, 0), pecho=(.26, 0, 0), cab=(-.05, 0, 0)), p(TENAZA, TENAZA, cad=(0, .48, -.85), cad_r=(.13, 0, 0), pecho=(.30, 0, 0), cab=(-.05, 0, 0)))

# ---------- de poses a huesos ----------
def giro(e): return Quaternion((0, 0, 1), e[2]) @ Quaternion((0, 1, 0), e[1]) @ Quaternion((1, 0, 0), e[0])
def hacia(az, el, s): az, el = math.radians(az), math.radians(el); return Vector((s * math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
def angulos(v, s): v = v.normalized(); return math.degrees(math.atan2(v.x * s, -v.y)), math.degrees(math.asin(max(-1, min(1, v.z))))
def marco(d, e): d = d.normalized(); e = (e - e.dot(d) * d).normalized(); return Matrix((d.cross(e), d, e)).transposed()


class Cuerpo:
    def __init__(s, arm):
        s.arm, s.B = arm, arm.data.bones; s.rest = {b.name: b.matrix_local.to_quaternion() for b in s.B}
        for b in arm.pose.bones: b.matrix_basis = Matrix()         # que no quede nada de la última animación: el reposo no mueve todos los huesos
        ac = bpy.data.actions['reposo']; arm.animation_data.action = ac
        if hasattr(arm.animation_data, 'action_slot') and ac.slots: arm.animation_data.action_slot = ac.slots[0]
        bpy.context.scene.frame_set(0); bpy.context.view_layer.update()
        s.q0 = {b.name: b.matrix_basis.to_quaternion() for b in arm.pose.bones}     # el primer cuadro del reposo: de ahí sale y ahí vuelve todo
        s.mundo0 = {n: (arm.pose.bones[n].matrix.to_quaternion() @ s.rest[n].inverted()) for n in s.rest}
        s.cad0 = arm.pose.bones['cadera'].head.copy() - s.B['cadera'].head_local; s.brazo = {}
        for l, e in (('L', 1), ('R', -1)):
            c, f, h = [(s.B[n + l].tail_local - s.B[n + l].head_local).normalized() for n in ('coxa_', 'femur_', 'hoja_')]; g = s.mundo0['pecho'].inverted()
            s.brazo[l] = (c, marco(f, h), marco(h, h.cross(f).cross(h) * -1)); c1, f1, h1 = [g @ (s.mundo0[n + l] @ v) for n, v in (('coxa_', c), ('femur_', f), ('hoja_', h))]
            QUIETO[l] = (*angulos(c1, e), *angulos(f1, e), *angulos(h1 - h1.dot(f1) * f1, e), math.degrees(f1.angle(h1)))

    def pose(s, e, blando):
        """los giros en el mundo de cada hueso que se mueve; el resto sigue a su padre como en el reposo"""
        W = {}; W['cadera'] = giro(e['cad_r']) @ s.mundo0['cadera']; W['pecho'] = W['cadera'] @ giro(e['pecho']) @ s.mundo0['cadera'].inverted() @ s.mundo0['pecho']
        W['cabeza'] = giro(e['cab']) @ s.mundo0['cabeza']; W['cuello'] = W['pecho'].slerp(W['cabeza'], .5)
        for l, k in (('L', 1), ('R', -1)):
            a = e[l]; c, F0, H0 = s.brazo[l]; c1, f1, d1 = hacia(a[0], a[1], k), hacia(a[2], a[3], k), hacia(a[4], a[5], k); g = math.radians(a[6])
            M = marco(f1, d1); f1, d1 = M.col[1].copy(), M.col[2].copy(); h1 = f1 * math.cos(g) + d1 * math.sin(g); N = marco(h1, d1 * math.cos(g) - f1 * math.sin(g))
            W['coxa_' + l] = W['pecho'] @ c.rotation_difference(c1); W['femur_' + l] = W['pecho'] @ (M @ F0.transposed()).to_quaternion(); W['hoja_' + l] = W['pecho'] @ (N @ H0.transposed()).to_quaternion()
            colgada = giro((blando['manga' + l][0], blando['manga' + l][1], 0)); W['manga1_' + l] = W['coxa_' + l].slerp(colgada, .55); W['manga2_' + l] = W['coxa_' + l].slerp(giro((1.6 * blando['manga' + l][0], 1.6 * blando['manga' + l][1], 0)), .75)
        for i in (1, 2, 3):
            W[f'bufanda{i}'] = s.mundo0['pecho'].slerp(W['pecho'], .5 / i) @ giro((blando['cuelga'][0] * .3 * i, 0, blando['cuelga'][1] * .3 * i))
            W[f'cola{i}'] = s.mundo0['cadera'].slerp(W['cadera'], .6) @ giro((blando['cuelga'][0] * .10 * i, 0, blando['cuelga'][1] * .10 * i))
        return W

    def poner(s, t, e, W):
        P = s.arm.pose.bones; mundo = {'raiz': Quaternion()}
        for b in s.B:                                              # vienen de padre a hijo
            n = b.name
            if n == 'raiz': continue
            padre = mundo[b.parent.name]; R = s.rest[n]; mundo[n] = W.get(n) or padre @ (R @ s.q0[n] @ R.inverted()); P[n].rotation_quaternion = R.inverted() @ padre.inverted() @ mundo[n] @ R
        baja = s.cad0 + Vector(e['cad']); P['cadera'].location = s.rest['cadera'].inverted() @ baja; Wc = mundo['cadera']; hc = s.B['cadera'].head_local
        for k in 'MT':                                             # los pies, donde estaban
            for l in 'LR':
                m, c, q = [s.B[f'{n}{k}_{l}'] for n in ('muslo', 'canilla', 'pie')]; a, b, f = m.head_local, c.head_local, q.head_local; A = hc + baja + Wc @ (a - hc)
                la, lb = (b - a).length, (f - b).length; d = f - A; D = min(d.length, (la + lb) * .999); u = d.normalized(); x = (la * la + D * D - lb * lb) / (2 * la * D); pol = b - a + Vector((0, 0, .6)); pol = (pol - pol.dot(u) * u).normalized(); K = A + u * la * x + pol * la * math.sqrt(max(0, 1 - x * x)); f1 = A + u * D
                q1 = (b - a).rotation_difference(K - A); q2 = (f - b).rotation_difference(f1 - K)
                for h, w, pa in ((m, q1, Wc), (c, q2, q1), (q, Quaternion(), q2)): R = s.rest[h.name]; P[h.name].rotation_quaternion = R.inverted() @ pa.inverted() @ w @ R
        for b in P: b.keyframe_insert('rotation_quaternion', frame=t, group=b.name)
        P['cadera'].keyframe_insert('location', frame=t, group='cadera')


def animar(arm, nombre, N, claves):
    if nombre in bpy.data.actions: bpy.data.actions.remove(bpy.data.actions[nombre])
    C = Cuerpo(arm); T, M = [c[0] for c in claves], [c[1] for c in claves]; D = {}
    assert T == sorted(set(T)) and T[-1] == N, (nombre, T)
    for n, q in QUIETO.items(): V = [k[2].get(n) or q for k in claves]; D[n] = [_curva(T, [v[i] for v in V], M) for i in range(len(q))]
    def en(t): return {n: [f(t) for f in fs] for n, fs in D.items()}
    E = [en(t) for t in range(N + 1)]; fin = np.clip((N - np.arange(N + 1)) / 10, 0, 1); blandos = {}
    for l, k in (('L', 1), ('R', -1)):                             # las mangas se quedan atrás del codo
        codo = [Quaternion((0, 0, 1), e['pecho'][2] + e['cad_r'][2]) @ hacia(e[l][0], e[l][1], k) for e in E]; adel = [v.y + e['cad'][1] * .5 for v, e in zip(codo, E)]
        blandos['manga' + l] = np.stack([np.clip(_resorte(adel, 2.4, .3) * -.8, -.8, .8), np.clip(_resorte([v.x for v in codo], 2.4, .3) * .8, -.8, .8)], 1) * fin[:, None]
    blandos['cuelga'] = np.stack([np.clip(_resorte([e['cad'][2] - .6 * e['cad'][1] for e in E], 1.6, .25) * .7, -.8, .8), np.clip(_resorte([e['pecho'][2] + e['cad_r'][2] for e in E], 1.6, .25) * .8, -.9, .9)], 1) * fin[:, None]
    ac = bpy.data.actions.new(nombre); ac.use_fake_user = True; arm.animation_data.action = ac
    for b in arm.pose.bones: b.matrix_basis = Matrix()
    for t in range(N + 1):
        W = C.pose(E[t], {n: v[t] for n, v in blandos.items()}); suma = min(1, (t if not nombre.startswith('contesta') else 6) / 6, ((N - t) if not nombre.startswith('guardia') else 6) / 10)
        for n in W:                                                # las telas salen del reposo y vuelven a él
            if n[:5] in ('manga', 'bufan') or n[:4] == 'cola': W[n] = C.mundo0[n].slerp(W[n], suma)
        C.poner(t, E[t], W)
    alisar(ac)

def alisar(ac):
    """sin saltos de signo entre un cuadro y el siguiente"""
    for l in ac.layers if hasattr(ac, 'layers') else []:
        for st in l.strips:
            for cb in st.channelbags:
                G = {}
                for f in cb.fcurves:
                    if f.data_path.endswith('rotation_quaternion'): G.setdefault(f.data_path, []).append(f)
                for fs in G.values():
                    v = np.array([[k.co[1] for k in f.keyframe_points] for f in fs])
                    for i in range(1, v.shape[1]):
                        if v[:, i] @ v[:, i - 1] < 0: v[:, i] *= -1
                    for f, r in zip(fs, v):
                        for k, y in zip(f.keyframe_points, r): k.co[1] = y; k.interpolation = 'LINEAR'
                        f.update()


if __name__ == '__main__':
    SAL = os.path.abspath(sys.argv[1]); os.makedirs(SAL, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=os.path.dirname(F) + '/mantis.blend'); arm = bpy.data.objects['mantis']; bpy.context.scene.render.fps = FPS
    for n, (N, K) in ATAQUES.items(): animar(arm, n, N, K); print(n, N / FPS, 's')
    Cuerpo(arm); print({l: [round(x) for x in QUIETO[l]] for l in 'LR'})
    bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=SAL + '/mantis.blend', compress=True)
    bpy.ops.export_scene.gltf(filepath=SAL + '/mantis.glb', export_format='GLB', export_animation_mode='ACTIONS', export_image_format='JPEG', export_jpeg_quality=92, export_yup=True)
