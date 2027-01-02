"""Las animaciones de la tsuchigumo. Se piensan como en el boceto (puntos en el espacio) y se pasan a los huesos.
reposo y camina: fase 1, con la katana clavada. arranca: el lomo la escupe y la agarra. guardia, camina2 y tajo: fase 2."""
import bpy, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion
import piezas_tsuchigumo as Z

A, uni, ESC = Z.A, Z.uni, Z.ESCALA
V = lambda p: Vector(tuple(float(x) for x in p))
suave = lambda t: t * t * (3 - 2 * t)
mezcla = lambda a, b, t: a + (b - a) * t
def tramo(t, a, b): return suave(min(1, max(0, (t - a) / (b - a))))


def alcanza(puntos, largos, raiz, meta_punta):
    """FABRIK: parte de los puntos deseados y respeta el largo de cada tramo, con la raíz fija y la punta en meta_punta"""
    p = [np.array(q, float) for q in puntos]
    for _ in range(30):
        p[-1] = meta_punta
        for i in range(len(p) - 2, -1, -1): p[i] = p[i + 1] + uni(p[i] - p[i + 1]) * largos[i]
        p[0] = raiz
        for i in range(1, len(p)): p[i] = p[i - 1] + uni(p[i] - p[i - 1]) * largos[i - 1]
    return p


class Pose:
    """una pose en medidas del boceto: dónde está cada punto de cada pata y dónde la katana"""
    def __init__(s):
        s.patas = {(n, l): [Z.esc(sg, q) for q in pts] for sg, l in ((1, 'L'), (-1, 'R')) for n, pts in Z.PATAS.items()}
        s.cuerpo = A(0, 0, 0); s.cabeceo = 0.0; s.panza = 1.0; s.alza_panza = 0.0; s.cabeza = 0.0; s.pinzas = 0.0
        s.katana = None         # None: clavada (sigue al lomo). Si no: (punto del agarre, eje hacia el mango, hacia dónde mira el filo)


def _base_katana(agarre, eje, filo):
    y = uni(-eje); x = uni(filo - y * filo.dot(y)); return np.column_stack([x, y, np.cross(x, y)]), agarre


# cómo está la katana en reposo: su hueso va del agarre hacia la punta
REPOSO_K, REPOSO_P = _base_katana(Z.E(Z.AGARRE), Z.EJE, -Z.LADO)


def poner(arm, P, cuadro):
    pb = arm.pose.bones; R = {b.name: b.bone.matrix_local for b in pb}; M = {}
    def set_(n, m):
        M[n] = m; b = pb[n]; p = b.parent
        base = (M[p.name] @ R[p.name].inverted() @ R[n]) if p else R[n]
        b.matrix_basis = base.inverted() @ m
    def sigue(n):           # el hueso se queda como en reposo respecto de su padre
        p = pb[n].parent.name; set_(n, M[p] @ R[p].inverted() @ R[n])
    def gira(n, ang, eje='X', corre=(0, 0, 0), escala=1.0):
        p = pb[n].parent.name; m = M[p] @ R[p].inverted() @ R[n]; h = m.translation.copy()
        set_(n, Matrix.Translation(h + V(corre) * ESC) @ Matrix.Rotation(ang, 4, eje) @ Matrix.Scale(escala, 4) @ Matrix.Translation(-h) @ m)
    set_('raiz', R['raiz'])
    gira('torax', P.cabeceo, corre=P.cuerpo)
    gira('abdomen', P.alza_panza, escala=P.panza)
    gira('cabeza', P.cabeza)
    for sg, l in ((1, 'L'), (-1, 'R')):
        gira(f'quelicero_{l}', -.18 * P.pinzas, 'Z' if False else 'X'); gira(f'colmillo_{l}', -sg * .35 * P.pinzas, 'Y')
        for n in Z.PATAS:
            pts = P.patas[(n, l)]; rest = [Z.esc(sg, q) for q in Z.PATAS[n]]
            largos = [np.linalg.norm(rest[i + 1] - rest[i]) for i in range(len(rest) - 1)]
            m0 = M['torax'] @ R['torax'].inverted(); raiz = np.array(m0 @ (V(rest[0]) * ESC)) / ESC
            q = alcanza(pts, largos, raiz, pts[-1])
            for i in range(len(q) - 1):
                hueso = f'{n}{Z.LETRA[i]}_{l}'; p = pb[hueso].parent.name; m = M[p] @ R[p].inverted() @ R[hueso]
                y = m.to_3x3().col[1].normalized(); giro = y.rotation_difference(V(q[i + 1] - q[i]).normalized())
                rot = giro.to_matrix() @ m.to_3x3().normalized()
                set_(hueso, Matrix.Translation(m.translation) @ rot.to_4x4())
    m = M['abdomen'] @ R['abdomen'].inverted() @ R['sable']
    if P.katana is not None:
        B, ag = _base_katana(*P.katana); giro = Matrix((B @ REPOSO_K.T).tolist())
        m = Matrix.Translation(V(ag) * ESC) @ (giro @ R['sable'].to_3x3()).to_4x4()
    set_('sable', m)
    for b in pb:
        b.rotation_mode = 'QUATERNION'
        b.keyframe_insert('location', frame=cuadro, group=b.name); b.keyframe_insert('rotation_quaternion', frame=cuadro, group=b.name)
        b.keyframe_insert('scale', frame=cuadro, group=b.name)


# ---------- las poses de la fase 2, como en el boceto aprobado ----------
def manos(cual):
    if cual == 'baja':
        m = {'R': [(-2, -1.2, 4.5), (-5, -3.4, 7.4), (-4.9, -5.9, 6.9), (-2.9, -7.5, 5.5), (-.95, -7.65, 4.75)],
             'L': [(2, -1.2, 4.5), (4.8, -3.4, 6.8), (4.5, -5.7, 5.9), (2.6, -7, 4.5), (.7, -6.9, 4.1)]}
        k = (A(0, -7.25, 4.35), -uni(A(-.8, -.36, .48)), None)
    elif cual == 'alta':
        m = {'R': [(-2, -1.2, 4.5), (-5.1, -2.8, 9.2), (-4.9, -4, 12.9), (-2.8, -4.6, 13.9), (-.75, -4.65, 13.1)],
             'L': [(2, -1.2, 4.5), (5.1, -2.8, 8.8), (4.9, -4, 11.9), (2.8, -4.6, 12.2), (.55, -4.75, 11.55)]}
        k = (A(0, -4.7, 12.2), -uni(A(-.62, .03, .78)), None)
    else:       # el final del tajo, abajo y cruzado
        m = {'R': [(-2, -1.2, 4.5), (-4.4, -3.8, 6.6), (-3.6, -6.4, 5.4), (-1.6, -7.8, 3.6), (.2, -8.0, 2.9)],
             'L': [(2, -1.2, 4.5), (5.2, -3.2, 6.2), (5.4, -5.6, 5.0), (3.8, -7.2, 3.2), (1.9, -7.6, 2.4)]}
        k = (A(1.1, -7.8, 2.65), -uni(A(.74, -.62, -.08)), None)
    return {l: [A(*q) for q in v] for l, v in m.items()}, k


def katana_de(ag, punta, cae=A(0, -.5, -1)):
    """(agarre, eje hacia el mango, filo): la punta va hacia `punta`, el filo hacia abajo y afuera"""
    return ag, -uni(punta), uni(cae)


# el eje que usa katana_de es el mismo que el de la katana clavada: EJE apunta de la punta al mango
G_BAJA = katana_de(A(0, -7.25, 4.35), A(-.8, -.36, .48))
G_ALTA = katana_de(A(0, -4.7, 12.2), A(-.62, .03, .78), A(0, -1, -.2))
G_TAJO = katana_de(A(1.1, -7.8, 2.65), A(.74, -.62, -.08), A(.1, -.2, -1))


def respira(P, t, fuerza=1.0):
    s = math.sin(math.tau * t); P.cuerpo = A(0, 0, .14 * s * fuerza); P.panza = 1 + .012 * math.sin(math.tau * t - .6) * fuerza
    P.cabeza = .04 * math.sin(math.tau * t - 1.2); P.pinzas = .35 * max(0, math.sin(math.tau * t * 2)) ** 3
    for sg, l in ((1, 'L'), (-1, 'R')):
        p = P.patas[('palpo', l)]; p[-1] = p[-1] + A(0, 0, .35 * math.sin(math.tau * t * 2 + sg))


def paso(P, t, cuales=('pata2', 'pata3', 'pata4'), alto=1.5, largo=1.8):
    for sg, l in ((1, 'L'), (-1, 'R')):
        for n in cuales:
            k = int(n[-1]); fase = (t + (.5 if (k + (sg > 0)) % 2 else 0)) % 1
            if fase < .4: u = fase / .4; dy, dz = mezcla(largo / 2, -largo / 2, suave(u)), alto * math.sin(math.pi * u)
            else: u = (fase - .4) / .6; dy, dz = mezcla(-largo / 2, largo / 2, u), 0.0
            p = P.patas[(n, l)]
            for i, peso in ((1, .2), (2, .45), (3, .85), (4, 1.0)): p[i] = p[i] + A(0, dy * peso, dz * peso)
    P.cuerpo = P.cuerpo + A(0, 0, .18 * math.sin(math.tau * t * 2))


def reposo(t):
    P = Pose(); respira(P, t)
    for sg, l in ((1, 'L'), (-1, 'R')):
        p = P.patas[('pata1', l)]
        for i, peso in ((2, .4), (3, .8), (4, 1.0)): p[i] = p[i] + A(.15 * sg, .25 * math.sin(math.tau * t + sg), .45 * math.sin(math.tau * t + sg * 1.3)) * peso
    return P


def camina(t):
    P = Pose(); P.cabeza = .03 * math.sin(math.tau * t * 2); paso(P, t)
    for sg, l in ((1, 'L'), (-1, 'R')):
        p = P.patas[('pata1', l)]; s = math.sin(math.tau * t + (0 if sg > 0 else math.pi))
        for i, peso in ((1, .3), (2, .7), (3, 1), (4, 1.2)): p[i] = p[i] + A(0, -.9 * s * peso, .8 * max(0, s) * peso)
    return P


def sostiene(P, m, k):
    for l in 'LR': P.patas[('pata1', l)] = [q.copy() for q in m[l]]
    P.katana = k


def guardia(t):
    P = Pose(); respira(P, t, .8); m, _ = manos('baja'); sube = A(0, 0, .22 * math.sin(math.tau * t - .5))
    for l in m: m[l] = [q + sube * (i / 4) for i, q in enumerate(m[l])]
    sostiene(P, m, (G_BAJA[0] + sube, G_BAJA[1], G_BAJA[2])); return P


def camina2(t):
    P = guardia(0); P.cuerpo = A(0, 0, 0); paso(P, t); return P


def _entre(a, b, u):
    m1, k1 = a; m2, k2 = b
    return {l: [mezcla(p, q, u) for p, q in zip(m1[l], m2[l])] for l in m1}, (mezcla(k1[0], k2[0], u), uni(mezcla(k1[1], k2[1], u)), uni(mezcla(k1[2], k2[2], u)))


def tajo(t):
    """de la guardia baja sube la katana a dos patas, aguanta arriba y baja de golpe cruzando"""
    B, Al, Ta = (manos('baja')[0], G_BAJA), (manos('alta')[0], G_ALTA), (manos('tajo')[0], G_TAJO)
    P = Pose()
    if t < .4: m, k = _entre(B, Al, tramo(t, 0, .34))
    elif t < .55: m, k = _entre(Al, Ta, tramo(t, .42, .55) ** 1.6)
    else: m, k = _entre(Ta, B, tramo(t, .72, 1))
    alza = tramo(t, 0, .34) * (1 - tramo(t, .42, .55)); golpe = tramo(t, .42, .55) * (1 - tramo(t, .72, 1))
    P.cabeceo = .14 * alza - .10 * golpe; P.cuerpo = A(0, .6 * alza - 1.0 * golpe, .5 * alza - .6 * golpe); P.pinzas = golpe
    sostiene(P, m, k); return P


def arranca(t):
    """el lomo la va escupiendo a tirones, salta dando vueltas por encima y la agarran las dos patas de adelante"""
    P = Pose()
    tiron = .25 * tramo(t, .08, .14) + .3 * tramo(t, .22, .28) + .45 * tramo(t, .36, .44)          # tres tirones
    aprieta = sum(math.sin(math.pi * min(1, max(0, (t - a) / .11))) for a in (.05, .19, .33))
    P.panza = 1 - .05 * aprieta; P.alza_panza = .09 * aprieta; P.cabeceo = -.07 * aprieta + .1 * tramo(t, .4, .6) * (1 - tramo(t, .8, 1))
    P.cuerpo = A(0, .25 * aprieta, -.5 * aprieta); P.pinzas = min(1, aprieta)
    m, _ = manos('alta'); B = manos('baja')[0]
    ini = {l: [Z.esc(1 if l == 'L' else -1, q) for q in Z.PATAS['pata1']] for l in 'LR'}
    sale = tiron * 2.9                                        # de acá para abajo la hoja estaba adentro
    if t <= .46:
        for l in 'LR': P.patas[('pata1', l)] = [q + A(0, 0, .6 * aprieta * i / 4) for i, q in enumerate(ini[l])]
        if t < .02: return P
        P.katana = (Z.E(Z.AGARRE) + Z.EJE * sale + Z.LADO * .05 * math.sin(t * 160) * aprieta, Z.EJE, -Z.LADO)
        return P
    libre = Z.E(Z.AGARRE) + Z.EJE * 2.9
    u = tramo(t, .46, .7)
    if t < .7:              # vuela en un arco y gira una vuelta
        pos = mezcla(libre, G_ALTA[0], u) + A(0, 0, 3.2 * math.sin(math.pi * u))
        eje = uni(mezcla(Z.EJE, G_ALTA[1], u)); filo = uni(mezcla(-Z.LADO, G_ALTA[2], u))
        giro = Matrix.Rotation(math.tau * u, 3, 'X')
        P.katana = (pos, np.array(giro @ V(eje)), np.array(giro @ V(filo)))
        for l in 'LR': P.patas[('pata1', l)] = [mezcla(p, q, tramo(t, .46, .68)) for p, q in zip(ini[l], m[l])]
        return P
    mm, k = _entre((m, G_ALTA), (B, G_BAJA), tramo(t, .76, 1))
    sostiene(P, mm, k); return P


MOVIMIENTOS = dict(reposo=(reposo, 90), camina=(camina, 48), arranca=(arranca, 105), guardia=(guardia, 80), camina2=(camina2, 48), tajo=(tajo, 60))


def armar(arm):
    arm.animation_data_create()
    for nombre, (f, n) in MOVIMIENTOS.items():
        act = bpy.data.actions.new(nombre); act.use_fake_user = True; arm.animation_data.action = act
        for i in range(n + 1): poner(arm, f(i / n), i)
    arm.animation_data.action = None
    for b in arm.pose.bones: b.matrix_basis = Matrix()
