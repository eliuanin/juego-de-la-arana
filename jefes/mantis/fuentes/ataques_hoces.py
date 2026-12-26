"""Las animaciones de ataque de la fase 2: el cuerpo (van a mantis.glb, junto con las de la fase 1) y las hoces
fantasma (hoces.glb), con los mismos nombres para que corran juntas. También hace efectos_hoces.glb: la medialuna que
vuela y la hoz que sale del piso.
Uso: python3 ataques_hoces.py CARPETA   (después de ataques.py; pip install bpy numpy)
Después copiar mantis.blend y mantis.glb a jefes/mantis/, y los tres .glb a juego/jefes/mantis/.

El cuerpo se mueve con las mismas poses de ataques.py. Cada hoz (L, R) lleva, en grados y respecto del pecho: hacia dónde
va el brazo (costado, alto), hacia dónde apunta la hoja (costado, alto) y hacia dónde mira el filo (costado, alto).
"""
import bpy, math, os, sys
import numpy as np
from mathutils import Vector, Quaternion, Matrix
F = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, F)
import ataques as A, hoces as H
from ataques import _curva, hacia, marco, angulos

# ---------- poses de una hoz (la izquierda; la derecha es el espejo) ----------
def baja(b, h): return (*b, *h, h[0], h[1] - 90)       # filo hacia abajo: corta bajando
def cruza(b, h): return (*b, *h, h[0] - 90, 0)         # filo hacia adentro: corta de costado
def sube(b, h): return (*b, *h, h[0], h[1] + 90)       # filo hacia arriba: engancha
FLOTA = None                                            # su lugar, arriba de la espalda
ALTA = baja((-25, 112), (0, 88))
ATRAS = baja((-15, 118), (0, 118))
BAJA = baja((8, 50), (-8, -28))
BAJA2 = baja((4, 42), (-20, -48))
DOBLE = baja((8, 62), (-6, -14))                        # las dos juntas: el cuerpo ya se inclina más
DOBLE2 = baja((4, 54), (-14, -32))
AFUERA = cruza((78, 28), (105, 4))
CRUZA = cruza((32, 12), (-15, -14))
CRUZA2 = cruza((12, 12), (-68, -10))
GUARDIA = baja((26, 6), (-84, 40))                       # en X delante de la cara
GANCHO0 = (95, 6, 140, -12, 60, 10)
GANCHO1 = sube((25, 8), (5, -6))
GANCHO2 = sube((0, 68), (-4, 78))
CIELO = baja((-30, 100), (6, 74))
CLAVA = baja((14, 30), (0, -62))

def p(L=FLOTA, R=FLOTA, **k): return dict(A.p(**k), hL=L, hR=R)
def lado(l, golpea, otra=FLOTA, **k): return dict(A.lado(l, None, None, **k), **{'h' + l: golpea, 'h' + A.espejo(l): otra})
def tajo(l, t, otra=FLOTA, h=1.):
    return [(t - 4, 's', lado(l, ATRAS, otra, cad=(.1, .3, .1), cad_r=(-.06, 0, .10), pecho=(-.16, .06, .34 * h), cab=(.06, 0, .1))),
            (t, 'a', lado(l, BAJA, otra, cad=(-.05, -.5, -.3), cad_r=(.12, 0, -.12), pecho=(.28, -.06, -.30 * h), cab=(.1, 0, 0))),
            (t + 4, 'f', lado(l, BAJA2, otra, cad=(-.05, -.55, -.35), cad_r=(.14, 0, -.14), pecho=(.34, -.06, -.38 * h), cab=(.1, 0, 0)))]
def cruzado(l, t, otra=FLOTA, h=1.):
    return [(t - 4, 's', lado(l, AFUERA, otra, cad=(.05, .15, -.1), cad_r=(0, 0, .14), pecho=(.02, -.05, .45 * h), cab=(.05, 0, .1))),
            (t, 'a', lado(l, CRUZA, otra, cad=(0, -.45, -.3), cad_r=(.08, 0, -.12), pecho=(.16, .06, -.30 * h), cab=(.08, 0, 0))),
            (t + 4, 'f', lado(l, CRUZA2, otra, cad=(0, -.5, -.32), cad_r=(.08, 0, -.16), pecho=(.18, .08, -.48 * h), cab=(.08, 0, 0)))]

ATAQUES = {}
# 2. las dos cruzadas adelante; el choque la sacude y contesta con una hoz desde arriba
G0 = p(GUARDIA, GUARDIA, cad=(0, .15, -.3), pecho=(.04, 0, 0), cab=(.06, 0, 0))
ATAQUES['guardia_2'] = (30, [(0, 's', p()), (7, 'f', G0), (30, 's', p(GUARDIA, GUARDIA, cad=(0, .18, -.34), pecho=(.05, 0, 0), cab=(.06, 0, 0)))])
ATAQUES['contesta_2'] = (62, [(0, 's', G0), (2, 'a', p(baja((30, 80), (-30, -5)), baja((30, 80), (-30, -5)), cad=(0, .7, -.2), cad_r=(-.08, 0, 0), pecho=(-.22, 0, 0), cab=(-.05, 0, 0))),
    (13, 's', lado('R', ATRAS, FLOTA, cad=(.15, .6, .2), cad_r=(-.12, 0, .2), pecho=(-.32, .08, .5), cab=(.12, 0, .05))), (20, 's', lado('R', baja((-12, 124), (0, 126)), FLOTA, cad=(.15, .7, .25), cad_r=(-.13, 0, .22), pecho=(-.36, .08, .54), cab=(.12, 0, .05))),
    (25, 'a', lado('R', DOBLE, FLOTA, cad=(-.1, -.95, -.6), cad_r=(.2, 0, -.15), pecho=(.42, -.06, -.36), cab=(.02, 0, 0))), (29, 'f', lado('R', DOBLE2, FLOTA, cad=(-.1, -1., -.72), cad_r=(.22, 0, -.18), pecho=(.50, -.06, -.45), cab=(.02, 0, 0))), (41, 's', lado('R', DOBLE2, FLOTA, cad=(-.1, -.95, -.66), cad_r=(.2, 0, -.16), pecho=(.46, -.06, -.42), cab=(.02, 0, 0))), (62, 's', p())])
# 7. dos, pausa con las dos en el aire, tres más, y remata dos veces con las dos
def largo():
    K = [(0, 's', p()), (10, 's', lado('R', ALTA, FLOTA, cad=(.1, .35, .05), cad_r=(-.06, 0, .12), pecho=(-.16, .06, .4), cab=(.08, 0, .1)))]
    K += tajo('R', 17, AFUERA) + cruzado('L', 27)[1:]
    K += [(40, 's', p(ALTA, ALTA, cad=(0, .5, .2), cad_r=(-.1, 0, 0), pecho=(-.28, 0, 0), cab=(.15, 0, 0))), (50, 's', lado('R', cruza((78, 32), (112, 6)), ALTA, cad=(0, .5, .1), cad_r=(-.06, 0, .12), pecho=(-.15, 0, .5), cab=(.12, 0, 0)))]
    K += cruzado('R', 55, AFUERA)[1:] + cruzado('L', 64, ATRAS)[1:] + tajo('R', 73)[1:]
    K += [(84, 's', p(ATRAS, ATRAS, cad=(0, .5, .3), cad_r=(-.1, 0, 0), pecho=(-.36, 0, 0), cab=(.1, 0, 0))), (89, 'a', p(DOBLE, DOBLE, cad=(0, -.8, -.55), cad_r=(.2, 0, 0), pecho=(.42, 0, 0), cab=(.05, 0, 0))), (92, 'f', p(DOBLE2, DOBLE2, cad=(0, -.85, -.65), cad_r=(.2, 0, 0), pecho=(.46, 0, 0), cab=(.05, 0, 0))),
          (103, 's', p(AFUERA, AFUERA, cad=(0, .5, -.2), cad_r=(-.04, 0, 0), pecho=(-.18, 0, 0), cab=(.1, 0, 0))), (108, 'a', p(CRUZA, CRUZA, cad=(0, -1., -.55), cad_r=(.18, 0, 0), pecho=(.34, 0, 0), cab=(.05, 0, 0))), (112, 'f', p(CRUZA2, CRUZA2, cad=(0, -1.05, -.6), cad_r=(.2, 0, 0), pecho=(.38, 0, 0), cab=(.05, 0, 0))),
          (126, 's', p(CRUZA2, CRUZA2, cad=(0, -.9, -.6), cad_r=(.18, 0, 0), pecho=(.38, 0, 0), cab=(.1, 0, 0))), (146, 's', p())]
    return 146, K
ATAQUES['combo_largo'] = largo()
# 9. dos tajos al aire que sueltan una medialuna cada uno, la segunda agachada y al ras del piso, y ella se tira atrás de la segunda
ATAQUES['medialunas'] = (126, [(0, 's', p()), (14, 's', lado('L', cruza((82, 34), (120, 8)), FLOTA, cad=(.1, .5, -.2), cad_r=(-.05, 0, .2), pecho=(-.14, 0, .6), cab=(.1, 0, 0))), (18, 's', lado('L', cruza((82, 34), (126, 8)), FLOTA, cad=(.1, .55, -.22), cad_r=(-.05, 0, .22), pecho=(-.15, 0, .65), cab=(.1, 0, 0))),
    (23, 'a', lado('L', CRUZA, AFUERA, cad=(0, -.3, -.2), cad_r=(.08, 0, -.14), pecho=(.14, 0, -.45), cab=(.08, 0, 0))), (27, 'f', lado('L', CRUZA2, AFUERA, cad=(0, -.35, -.22), cad_r=(.08, 0, -.18), pecho=(.16, 0, -.62), cab=(.08, 0, 0))), (33, 's', lado('R', cruza((92, -12), (134, -20)), CRUZA2, cad=(.1, .3, -.85), cad_r=(.06, 0, .22), pecho=(.12, 0, .70), cab=(.02, 0, 0))),
    (38, 'a', lado('R', cruza((40, -16), (4, -24)), FLOTA, cad=(0, -.3, -.95), cad_r=(.1, 0, -.1), pecho=(.2, 0, -.25), cab=(.02, 0, 0))), (42, 'f', lado('R', cruza((14, -16), (-58, -22)), FLOTA, cad=(0, -.35, -.9), cad_r=(.1, 0, -.18), pecho=(.2, 0, -.62), cab=(.02, 0, 0))),
    (74, 's', p(ATRAS, ATRAS, cad=(0, .5, -.6), cad_r=(.02, 0, 0), pecho=(-.1, 0, 0), cab=(.12, 0, 0))), (79, 's', p(ATRAS, ATRAS, cad=(0, -.6, -.4), cad_r=(.12, 0, 0), pecho=(-.12, 0, 0), cab=(.05, 0, 0))), (85, 'a', p(DOBLE, DOBLE, cad=(0, -1., -.6), cad_r=(.2, 0, 0), pecho=(.44, 0, 0), cab=(.02, 0, 0))), (89, 'f', p(DOBLE2, DOBLE2, cad=(0, -1.05, -.7), cad_r=(.22, 0, 0), pecho=(.50, 0, 0), cab=(.02, 0, 0))), (104, 's', p(DOBLE2, DOBLE2, cad=(0, -.95, -.65), cad_r=(.2, 0, 0), pecho=(.46, 0, 0), cab=(.05, 0, 0))), (126, 's', p())])
# 10. la roja: se estira con las dos arriba, las clava, y salen del piso donde está la araña. Tarda en arrancarlas
ATAQUES['clavada'] = (112, [(0, 's', p()), (14, 's', p(CIELO, CIELO, cad=(0, .45, .35), cad_r=(-.12, 0, 0), pecho=(-.34, 0, 0), cab=(.2, 0, 0))), (30, 's', p(baja((-30, 104), (6, 84)), baja((-30, 104), (6, 84)), cad=(0, .55, .42), cad_r=(-.13, 0, 0), pecho=(-.38, 0, 0), cab=(.24, 0, 0))),
    (35, 'a', p(CLAVA, CLAVA, cad=(0, -.7, -.85), cad_r=(.24, 0, 0), pecho=(.46, 0, 0), cab=(.12, 0, 0))), (39, 'r', p(CLAVA, CLAVA, cad=(0, -.68, -.80), cad_r=(.23, 0, 0), pecho=(.44, 0, 0), cab=(.12, 0, 0))), (70, 's', p(CLAVA, CLAVA, cad=(0, -.66, -.86), cad_r=(.24, 0, 0), pecho=(.46, 0, 0), cab=(.02, 0, 0))),
    (78, 's', p(baja((14, 34), (0, -58)), baja((14, 34), (0, -58)), cad=(0, -.3, -.95), cad_r=(.18, 0, 0), pecho=(.40, 0, 0), cab=(.05, 0, 0))), (86, 'f', p(ALTA, ALTA, cad=(0, .35, 0), cad_r=(-.05, 0, 0), pecho=(-.18, 0, 0), cab=(.1, 0, 0))), (112, 's', p())])
# 11. un tajo, el gancho que la levanta, y el segundo golpe que la espera en el aire
ATAQUES['gancho'] = (102, [(0, 's', p()), (10, 's', lado('L', cruza((78, 32), (112, 6)), FLOTA, cad=(.05, .35, -.1), cad_r=(0, 0, .15), pecho=(-.06, 0, .5), cab=(.08, 0, 0))), *cruzado('L', 17, GANCHO0)[1:],
    (30, 's', lado('R', GANCHO0, FLOTA, cad=(.2, .3, -.95), cad_r=(.08, .06, .25), pecho=(.22, .12, .55), cab=(.02, 0, 0))), (35, 's', lado('R', GANCHO0, FLOTA, cad=(.2, .35, -1.05), cad_r=(.08, .06, .28), pecho=(.24, .12, .6), cab=(.02, 0, 0))),
    (40, 'a', lado('R', GANCHO1, FLOTA, cad=(0, -.6, -.3), cad_r=(.02, 0, -.05), pecho=(.08, 0, -.05), cab=(0, 0, 0))), (44, 'f', lado('R', GANCHO2, ALTA, cad=(-.05, -.5, .5), cad_r=(-.12, 0, -.18), pecho=(-.36, 0, -.35), cab=(-.2, 0, 0))),
    (54, 's', p(ATRAS, ATRAS, cad=(0, -.2, .55), cad_r=(-.14, 0, 0), pecho=(-.42, 0, 0), cab=(-.25, 0, 0))), (60, 'a', p(DOBLE, DOBLE, cad=(0, -.8, -.4), cad_r=(.16, 0, 0), pecho=(.38, 0, 0), cab=(.05, 0, 0))), (64, 'f', p(DOBLE2, DOBLE2, cad=(0, -.9, -.65), cad_r=(.2, 0, 0), pecho=(.48, 0, 0), cab=(.05, 0, 0))), (80, 's', p(DOBLE2, DOBLE2, cad=(0, -.85, -.6), cad_r=(.2, 0, 0), pecho=(.44, 0, 0), cab=(.05, 0, 0))), (102, 's', p())])

# las poses que anuncian cada combo (ver ataques.py): las dos echadas atrás, una arrastrando el piso, y las dos bien abiertas
def pose(q, r): return (45, [(0, 's', p()), (6, 'f', q), (45, 's', r)])
ALAS, RASTRA, ABANICO = baja((60, 150), (40, 165)), (110, -20, 128, -26, 60, 10), cruza((84, -14), (70, -8))
ATAQUES['pose_combo_largo'] = pose(p(ALAS, ALAS, cad=(0, .25, -.85), cad_r=(.16, 0, 0), pecho=(.34, 0, 0), cab=(-.12, 0, 0)), p(ALAS, ALAS, cad=(0, .40, -.95), cad_r=(.17, 0, 0), pecho=(.38, 0, 0), cab=(-.12, 0, 0)))
ATAQUES['pose_gancho'] = pose(lado('R', RASTRA, FLOTA, cad=(.2, .3, -.7), cad_r=(.06, .05, .3), pecho=(.20, .12, .6), cab=(.02, 0, 0)), lado('R', RASTRA, FLOTA, cad=(.2, .38, -.8), cad_r=(.07, .06, .34), pecho=(.22, .14, .66), cab=(.02, 0, 0)))
ATAQUES['pose_medialunas'] = pose(p(ABANICO, ABANICO, cad=(0, .3, .1), cad_r=(0, 0, 0), pecho=(.02, 0, 0), cab=(.1, 0, 0)), p(ABANICO, ABANICO, cad=(0, .36, .14), cad_r=(0, 0, 0), pecho=(.02, 0, 0), cab=(.12, 0, 0)))
# 12. el empujón: cruza las dos contra el cuerpo y las abre de golpe hacia adelante, para sacarse de encima a la que está pegada
CERRADA, ABRE = cruza((40, 40), (-60, 20)), cruza((62, 6), (62, 0))
ATAQUES['empujon'] = (44, [(0, 's', p()), (10, 's', p(CERRADA, CERRADA, cad=(0, .55, -.45), cad_r=(-.05, 0, 0), pecho=(-.24, 0, 0), cab=(.16, 0, 0))), (15, 's', p(CERRADA, CERRADA, cad=(0, .62, -.52), cad_r=(-.06, 0, 0), pecho=(-.28, 0, 0), cab=(.18, 0, 0))),
    (20, 'a', p(ABRE, ABRE, cad=(0, -.95, -.35), cad_r=(.12, 0, 0), pecho=(.30, 0, 0), cab=(-.05, 0, 0))), (24, 'f', p(AFUERA, AFUERA, cad=(0, -1., -.38), cad_r=(.12, 0, 0), pecho=(.32, 0, 0), cab=(-.05, 0, 0))), (44, 's', p())])

# 13. el combo de dos respuestas: dos cortes, se agacha y barre el piso con una (la medialuna baja, que se salta), y remata con las dos
BARRE0, BARRE1, BARRE2 = cruza((92, -12), (134, -20)), cruza((40, -16), (4, -24)), cruza((14, -16), (-58, -22))
def segada():
    K = [(0, 's', p()), (10, 's', lado('R', ALTA, FLOTA, cad=(.1, .35, .05), cad_r=(-.06, 0, .12), pecho=(-.16, .06, .4), cab=(.08, 0, .1)))]
    K += tajo('R', 17, AFUERA) + cruzado('L', 27)[1:]
    return 144, K + [(43, 's', lado('R', BARRE0, FLOTA, cad=(.15, .35, -.95), cad_r=(.08, .05, .28), pecho=(.16, .10, .75), cab=(.02, 0, 0))), (53, 's', lado('R', BARRE0, FLOTA, cad=(.15, .42, -1.08), cad_r=(.09, .06, .32), pecho=(.18, .12, .82), cab=(.02, 0, 0))),
        (58, 'a', lado('R', BARRE1, FLOTA, cad=(0, -.35, -1.05), cad_r=(.12, 0, -.05), pecho=(.22, 0, -.20), cab=(.02, 0, 0))), (62, 'f', lado('R', BARRE2, FLOTA, cad=(0, -.42, -1.0), cad_r=(.12, 0, -.2), pecho=(.22, 0, -.65), cab=(.02, 0, 0))),
        (88, 's', p(ATRAS, ATRAS, cad=(0, .5, .3), cad_r=(-.1, 0, 0), pecho=(-.34, 0, 0), cab=(.1, 0, 0))), (101, 's', p(ATRAS, ATRAS, cad=(0, .6, .36), cad_r=(-.11, 0, 0), pecho=(-.38, 0, 0), cab=(.12, 0, 0))),
        (106, 'a', p(DOBLE, DOBLE, cad=(0, -.9, -.55), cad_r=(.2, 0, 0), pecho=(.42, 0, 0), cab=(.05, 0, 0))), (109, 'f', p(DOBLE2, DOBLE2, cad=(0, -.95, -.65), cad_r=(.2, 0, 0), pecho=(.46, 0, 0), cab=(.05, 0, 0))), (122, 's', p(DOBLE2, DOBLE2, cad=(0, -.85, -.6), cad_r=(.2, 0, 0), pecho=(.44, 0, 0), cab=(.05, 0, 0))), (144, 's', p())]
ATAQUES['segada'] = segada()
# 14. el último cruce: guarda las dos hoces al costado del cuerpo, agachada, y no se mueve (el juego la frena ahí lo que quiera);
#     después un solo tajo que cruza la arena
VAINA = cruza((140, -26), (172, -44))
ATAQUES['cruce'] = (104, [(0, 's', p()), (16, 's', p(VAINA, VAINA, cad=(0, .45, -1.0), cad_r=(.12, 0, .16), pecho=(.42, 0, .30), cab=(.10, 0, 0))), (40, 's', p(VAINA, VAINA, cad=(0, .52, -1.08), cad_r=(.12, 0, .2), pecho=(.45, 0, .36), cab=(.12, 0, 0))),
    (43, 'a', p(FLOTA, AFUERA, cad=(0, -.7, -.85), cad_r=(.18, 0, .1), pecho=(.36, 0, .35), cab=(0, 0, 0))), (46, 'a', p(ATRAS, CRUZA, cad=(0, -1.0, -.8), cad_r=(.18, 0, -.2), pecho=(.34, 0, -.40), cab=(0, 0, 0))), (49, 'f', p(ATRAS, CRUZA2, cad=(0, -1.0, -.82), cad_r=(.16, 0, -.3), pecho=(.30, 0, -.75), cab=(.1, 0, 0))),
    (70, 's', p(ATRAS, CRUZA2, cad=(0, -.9, -.8), cad_r=(.14, 0, -.28), pecho=(.28, 0, -.70), cab=(.2, 0, 0))), (104, 's', p())])


# ---------- las hoces ----------
def armar_hoces():
    o = H.malla(); ad = bpy.data.armatures.new('esqueleto_hoces'); arm = bpy.data.objects.new('hoces_fantasma', ad); bpy.context.scene.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm; arm.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); e = ad.edit_bones.new('espalda'); e.head, e.tail = (0, .4, 3.7), (0, .4, 4.7); H.poner_huesos(ad, 'espalda'); bpy.ops.object.mode_set(mode='OBJECT')
    o.parent = arm; o.modifiers.new('esqueleto', 'ARMATURE').object = arm; arm.animation_data_create(); nueva(arm, 'flotar')
    for t in range(0, 151, 5): H.clavar(arm, H.flotar(t, 150), t)
    return arm

def nueva(arm, nombre): ac = bpy.data.actions.new(nombre); ac.use_fake_user = True; arm.animation_data.action = ac; return ac

def animar_hoces(arm, nombre, N, claves):
    ac = nueva(arm, nombre); T, M = [c[0] for c in claves], [c[1] for c in claves]; B = arm.data.bones; G = {n: [Quaternion()] * (N + 1) for n in H.NOMBRES}; llega = nombre.startswith('contesta'); sale = nombre.startswith('guardia')
    for l, k in (('L', 1), ('R', -1)):
        J = [B[f'hoz{i}_{l}'].head_local.copy() for i in (1, 3)] + [B[f'hoz4_{l}'].tail_local.copy()]; b0, h0 = (J[1] - J[0]).normalized(), (J[2] - J[1]).normalized(); medio = B[f'hoz4_{l}'].head_local
        lomo = medio - (J[1] + J[2]) / 2; d0 = -(lomo - lomo.dot(h0) * h0).normalized(); M0 = marco(h0, d0)                      # el filo es la panza de la curva
        az, el = angulos(b0, k); quieta = (az - 180, 180 - el, *angulos(h0, k), 0, angulos(h0, k)[1] - 90)
        V = [c[2]['h' + l] or quieta for c in claves]; f = [_curva(T, [v[i] for v in V], M) for i in range(6)]; Mq = None
        def en(t):
            a = [g(t) for g in f]; h = hacia(a[2], a[3], k); return b0.rotation_difference(hacia(a[0], a[1], k)), (marco(h, hacia(a[4], a[5], k)) @ M0.transposed()).to_quaternion()
        b1, h1 = b0.rotation_difference(hacia(quieta[0], quieta[1], k)), (marco(hacia(quieta[2], quieta[3], k), hacia(quieta[4], quieta[5], k)) @ M0.transposed()).to_quaternion()
        for t in range(N + 1):
            b, h = en(t); punta = en(max(0, t - .8))[1]; b, h, punta = b @ b1.inverted(), h @ h1.inverted(), punta @ h1.inverted()   # en su lugar, exactamente como flota
            for n, q in (('hoz1', b), ('hoz2', b.slerp(h, .18)), ('hoz3', h), ('hoz4', punta)): G[f'{n}_{l}'][t] = q
    for t in range(N + 1):
        for n in H.NOMBRES:
            R = B[n].matrix_local.to_quaternion(); padre = B[n].parent.name; Qp = G[padre][t] if padre in G else Quaternion(); q = Qp.inverted() @ G[n][t]
            pb = arm.pose.bones[n]; pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = R.inverted() @ q @ R; pb.keyframe_insert('rotation_quaternion', frame=t, group=n)
    A.alisar(ac)

# ---------- la medialuna y la hoz que sale del piso ----------
def efecto(nombre, puntos, ancho, lomo):
    """una hoja de las mismas hoces, suelta. Mira a -Y, como la mantis; el origen es el medio de la medialuna o el piso"""
    for l in (H.V, H.F, H.C, H.W): l.clear()
    n = 60; t = np.linspace(0, 1, n); c = H.curva(puntos, n); w = np.interp(t, *ancho); lo = np.tile(np.array(lomo, float), (n, 1)); largo = np.full(n, .7)
    H.lente(c, w, w * .55, w, .03 + .16 * w, lo, largo, 0, 1, largo); r = np.random.default_rng(3)
    for i in range(7):
        f = (i + .7) / 8; p0 = c[int(f * 59)]; ta = np.gradient(c, axis=0)[int(f * 59)]; ta /= np.linalg.norm(ta); d = np.array(lomo, float) - ta * .5; g = r.uniform(.6, 1.2); u = np.linspace(0, 1, 20)
        q = H.curva([p0, p0 + d * .4 * g, p0 + d * g - ta * .2, p0 + d * 1.6 * g + np.array([0, 0, .2])], 20); a = .24 * (1 - u) ** .8 + .004; H.lente(q, u, a, a, a * .3, np.tile(ta, (20, 1)), .7 + 0 * u, 1, 1, .7 + 0 * u)
    o = H.malla(nombre); o.vertex_groups.clear(); return o


if __name__ == '__main__':
    SAL = os.path.abspath(sys.argv[1]); os.makedirs(SAL, exist_ok=True); bpy.context.preferences.filepaths.save_version = 0
    ex = dict(export_format='GLB', export_animation_mode='ACTIONS', export_yup=True)
    bpy.ops.wm.open_mainfile(filepath=os.path.dirname(F) + '/mantis.blend'); arm = bpy.data.objects['mantis']
    for n, (N, K) in ATAQUES.items(): A.animar(arm, n, N, K); print(n, round(N / A.FPS, 2), 's')
    A.Cuerpo(arm); bpy.ops.wm.save_as_mainfile(filepath=SAL + '/mantis.blend', compress=True); bpy.ops.export_scene.gltf(filepath=SAL + '/mantis.glb', export_image_format='JPEG', export_jpeg_quality=92, **ex)
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps = A.FPS; arm = armar_hoces()
    for n, (N, K) in ATAQUES.items(): animar_hoces(arm, n, N, K)
    print('largo de la punta', (arm.data.bones['hoz4_L'].tail_local - arm.data.bones['hoz4_L'].head_local).length)
    arm.animation_data.action = bpy.data.actions['flotar']; bpy.ops.wm.save_as_mainfile(filepath=SAL + '/hoces.blend', compress=True); bpy.ops.export_scene.gltf(filepath=SAL + '/hoces.glb', export_vertex_color='ACTIVE', **ex)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    efecto('medialuna', [(-4.2, 2.6, 0), (-2.6, .4, .1), (0, -.6, 0), (2.6, .4, -.1), (4.2, 2.6, 0)], ([0, .5, 1], [.01, 1.0, .01]), (0, 1, 0))
    efecto('hoz_del_piso', [(0, 1.0, -1.2), (0, 1.5, 1.5), (0, 1.1, 4.2), (0, -.4, 6.6), (0, -2.2, 7.6)], ([0, .3, .7, 1], [.9, 1.0, .6, .01]), (0, 1, .2))
    bpy.ops.export_scene.gltf(filepath=SAL + '/efectos_hoces.glb', export_vertex_color='ACTIVE', **ex)
