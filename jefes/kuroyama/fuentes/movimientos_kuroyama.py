"""Las animaciones de Kuroyama: reposo (en bucle) y pisoton (el shiko del sumo: levanta la pierna y la baja con todo).
En los ejes de Blender: mira hacia -Y. Girar en X positivo lo inclina hacia adelante; en Y positivo, hacia su izquierda (+X)."""
import bpy, math
import numpy as np
from mathutils import Vector, Quaternion, Matrix
import piezas_kuroyama as Z
E = Z.ESCALA
eul = lambda x=0., y=0., z=0.: Quaternion((0, 0, 1), z) @ Quaternion((0, 1, 0), y) @ Quaternion((1, 0, 0), x)
s = math.sin
def paso(t, a, b): k = min(max((t - a) / (b - a), 0), 1); return k * k * (3 - 2 * k)
def curva(t, K):
    """valores en cuadros clave, con llegada suave o de golpe ('g')"""
    for (a, x, *_), (b, y, *m) in zip(K, K[1:]):
        if t <= b: k = min(max((t - a) / (b - a), 0), 1); k = k ** 3 if m else k * k * (3 - 2 * k); return x + (y - x) * k
    return K[-1][1]


def armar(arm):
    ad = arm.data; B = ad.bones; CAB = {b.name: b.head_local.copy() for b in B}; PADRE = {b.name: b.parent.name if b.parent else None for b in B}; S = bpy.context.scene
    for pb in arm.pose.bones: pb.rotation_mode = 'QUATERNION'
    arm.animation_data_create()

    DOBLA = {}                                                               # para dónde venía doblado cada codo y cada rodilla
    def clave(t, q, mueve, pies, manos=None, medio=None, polo=0., anota=True):
        """q: giros de cada hueso; mueve: corrimiento de huesos; pies: a dónde va cada pie (lugar, giro). manos: a dónde va cada mano de adelante
        (lugar, giro); si no, los brazos van con q. medio: lo mismo para las del medio, y cuánto (0 a 1): si no, quedan en las rodillas.
        Todo lo que se pone por lugar gira junto con la raíz: cuando se cae, va con él. polo: en seis patas, codos y rodillas van para arriba."""
        G = {None: (Quaternion(), Vector())}
        def fk(n): p = PADRE[n]; Q, T = G[p]; k = q.get(n, Quaternion()); Q2 = Q @ k; G[n] = (Q2, Q @ (CAB[n] + mueve.get(n, Vector())) + T - Q2 @ CAB[n])
        def ik(n, m, h, f, giro):
            Q, T = G[PADRE[n]]; a, e, w = CAB[n], CAB[m], CAB[h]; A = Q @ a + T; la, lb = (e - a).length, (w - e).length; d = f - A; D = min(d.length, (la + lb) * .999); u = d.normalized(); x = (la * la + D * D - lb * lb) / (2 * la * D)
            # para dónde dobla: hacia donde lo hace parado, pero nunca de un salto. Si la mano pasa justo por ahí, sigue como venía
            quiere = Q @ e + T - A; largo = quiere.length; quiere = quiere + Vector((.45 if n[-1] == 'L' else -.45, 0, 1.3)) * largo * polo; quiere = quiere - quiere.dot(u) * u; vale = min(quiere.length / (.45 * largo), 1); quiere.normalize(); pol = quiere
            if n in DOBLA:
                pol = DOBLA[n] - DOBLA[n].dot(u) * u; pol = pol.normalized() if pol.length > 1e-4 else quiere
                falta = math.atan2(pol.cross(quiere).dot(u), pol.dot(quiere)); pol = Quaternion(u, max(-.12, min(.12, falta * .16)) * vale) @ pol
            DOBLA[n] = pol; K = A + u * la * x + pol * la * math.sqrt(max(0, 1 - x * x)); f2 = A + u * D
            eje0 = (e - a).cross(w - e).normalized(); eje = -u.cross(pol)
            def lleva(d0, d1):                                                # codo y rodilla son bisagras: el eje no se tuerce
                m = lambda d, k: Matrix((d, k, d.cross(k))).transposed()
                return (m(d1.normalized(), eje) @ m(d0.normalized(), eje0).inverted()).to_quaternion()
            q1, q2 = lleva(e - a, K - A), lleva(w - e, f2 - K); q[n], q[m], q[h] = Q.inverted() @ q1, q1.inverted() @ q2, q2.inverted() @ giro
            G[n] = (q1, A - q1 @ a); G[m] = (q2, K - q2 @ e); G[h] = (giro, f2 - giro @ w)
        manos, medio = manos or {}, medio or {}
        def con_raiz(p, g): Q, T = G['raiz']; return Q @ p + T, Q @ g
        orden = [b.name for b in B if not b.name.startswith(('brazo2', 'antebrazo2', 'mano2', 'garra2'))] + [f'{n}_{l}' for l in 'LR' for n in ('brazo2', 'antebrazo2', 'mano2', 'garra2')]
        for n in orden:
            if n in G: continue
            l = n[-1]
            if n in ('muslo_L', 'muslo_R'): f, g = pies.get(l, (Vector(), Quaternion())); ik(n, f'canilla_{l}', f'pie_{l}', *con_raiz(CAB[f'pie_{l}'] + f, g))
            elif n in ('brazo_L', 'brazo_R') and l in manos: ik(n, f'antebrazo_{l}', f'mano_{l}', *con_raiz(*manos[l]))
            elif n in ('brazo2_L', 'brazo2_R'): 
                Q, T = G[f'muslo_{l}']; f, g = Q @ CAB[f'mano2_{l}'] + T, Q
                if medio.get(l, (0,))[0] > 0: k, p2, g2 = medio[l]; p2, g2 = con_raiz(p2, g2); f, g = f.lerp(p2, k), g.slerp(g2, k)
                ik(n, f'antebrazo2_{l}', f'mano2_{l}', f, g)
            else: fk(n)
        if not anota: return
        for n, k in q.items(): R = B[n].matrix_local.to_quaternion(); pb = arm.pose.bones[n]; pb.rotation_quaternion = R.inverted() @ k @ R; pb.keyframe_insert('rotation_quaternion', frame=t, group=n)
        for n, m in mueve.items(): pb = arm.pose.bones[n]; pb.location = B[n].matrix_local.to_quaternion().inverted() @ m; pb.keyframe_insert('location', frame=t, group=n)

    S.render.fps = 60
    def accion(nombre, n, como, cada=2, a_60=1, gira_solo=False):
        a = bpy.data.actions.new(nombre); a.use_fake_user = True; arm.animation_data.action = a; DOBLA.clear()
        if gira_solo:
            for t in range(0, n, cada): clave(0, *como(t), anota=False)
        for t in sorted({*range(0, n, cada), n}): clave(t * a_60, *como(t))
        return a

    def telas(q, x, y, w, amp=1.):
        """lo que cuelga: x lo lleva adelante y atrás, y para los costados; w: la fase de un vaivén suave"""
        for i in range(Z.N_FLECOS): q[f'fleco{i + 1}'] = eul(x + .035 * amp * s(w - .5 * i), y + .02 * amp * s(w * 2 + i))
        for i in range(5): q[f'papel{i + 1}a'] = eul(x * 1.2 + .06 * amp * s(w - .9 * i), y * 1.2, .10 * amp * s(w * 2 - i)); q[f'papel{i + 1}b'] = eul(x + .10 * amp * s(w - .9 * i - .8), y, .16 * amp * s(w * 2 - i - .8))
        for c in range(Z.N_COL):
            for f in range(Z.N_FIL): q[f'pano{f + 1}{c + 1}'] = eul(x * .5 + .022 * amp * s(w - .7 * f - .4 * c), y * .35)
        for l, d in (('L', 1), ('R', -1)):
            q[f'lazo1_{l}'] = eul(.02 * amp * s(w - .4), .03 * amp * s(w) * d); q[f'lazo2_{l}'] = eul(.03 * amp * s(w - 1), .04 * amp * s(w - .7) * d)
            q[f'punta1_{l}'] = eul(x * .6 + .03 * amp * s(w), y * .7); q[f'punta2_{l}'] = eul(x * .6 + .04 * amp * s(w - .8), y * .7)
        q['borla1'] = eul(x + .10 * amp * s(w - .5), y + .08 * amp * s(w)); q['borla2'] = eul(x + .12 * amp * s(w - 1.2), y + .10 * amp * s(w - .7))

    # ---------- reposo, 6 s: respira hondo con toda la panza, pasa el peso de una pata a la otra, y te mira tranquilo ----------
    N = 180
    def reposo(t):
        w = 2 * math.pi * t / N; r = .5 - .5 * math.cos(2 * w); v = s(w); ce = max(0, 1 - abs(t - 128) / 5)
        q = {'cadera': eul(.01 * r, .025 * v, .02 * v), 'lomo': eul(-.025 * r, -.012 * v), 'pecho': eul(-.035 * r, -.02 * v, .03 * v), 'cabeza': eul(.05 * r - .02, .03 * s(w - .5), .16 * s(w - .6)), 'mandibula': eul(.05 * r)}
        for l, d in (('L', 1), ('R', -1)):
            q[f'bigote1_{l}'] = eul(0, .05 * r * d + .02 * s(3 * w) * d); q[f'bigote2_{l}'] = eul(0, .09 * s(2 * w - 1.1) * d); q[f'antena_{l}'] = eul(.10 * s(3 * w + d) - .5 * ce, .10 * s(2 * w + d), .12 * s(w * 3 - d)); q[f'elitro_{l}'] = eul(.02 * r, 0, .025 * r * d)
        q['brazo_L'] = eul(-.05 * r, .03 * v, .04 * s(w - .4)); q['antebrazo_L'] = eul(-.05 * s(2 * w - .5)); q['mano_L'] = eul(.10 * s(2 * w - .9)); q['garra1_L'] = eul(.08 * s(2 * w - 1.3))
        q['brazo_R'] = eul(-.04 * r, -.03 * r, .02 * v); q['antebrazo_R'] = eul(.03 * s(2 * w - .5), .03 * v); q['mano_R'] = eul(.05 * s(2 * w - .9), .05 * s(w - .8)); telas(q, .02 * v, -.03 * v, w)
        return q, {'cadera': Vector((.10 * v, 0, -.05 * r)) * E, 'panza': Vector((0, -.13 * r, .03 * r)) * E, 'pecho': Vector((0, 0, .06 * r)) * E}, {}
    rep = accion('reposo', N, reposo, 2, 2)

    # ---------- pisotón (shiko), 3,3 s: se vuelca sobre la izquierda, sube la otra bien alto, aguanta, y la baja ----------
    def pisoton(t):
        L = curva(t, [(0, 0), (20, .55), (40, 1), (56, 1.04), (63, 0, 'g'), (100, 0)]); A = curva(t, [(0, 0), (14, 0), (40, 1), (56, 1.05), (63, 0, 'g'), (100, 0)]); G = curva(t, [(0, 0), (62, 0), (65, 1), (76, .55), (100, 0)]); te = math.exp(-max(t - 63, 0) / 6) * (t >= 63); z = te * s((t - 63) * 1.25)
        q = {'cadera': eul(.10 * G, .40 * L, .05 * L), 'lomo': eul(.10 * G, .10 * L - .04 * z), 'pecho': eul(.10 * G - .06 * L, -.14 * L + .05 * z), 'cabeza': eul(-.22 * G + .05 * L, -.30 * L, -.10 * L), 'mandibula': eul(.35 * G)}
        for l, d in (('L', 1), ('R', -1)): q[f'bigote1_{l}'] = eul(0, (-.10 * L + .35 * z) * d); q[f'bigote2_{l}'] = eul(0, (.10 * L + .55 * z) * d); q[f'antena_{l}'] = eul(.5 * z, .3 * z * d); q[f'elitro_{l}'] = eul(.05 * abs(z), 0, .10 * abs(z) * d)
        q['brazo_L'] = eul(-.15 * L, .10 * L, .20 * L); q['antebrazo_L'] = eul(-.10 * L + .1 * z); q['mano_L'] = eul(.2 * z); q['garra1_L'] = eul(-.2 * G); q['brazo_R'] = eul(0, .22 * L + .05 * z, 0); q['antebrazo_R'] = eul(.08 * z, .10 * L); q['mano_R'] = eul(.1 * z, .08 * L); telas(q, .15 * z - .04 * L, -.35 * L + .25 * z, t * .3, .4)
        mu = {'cadera': Vector((1.55 * L, 0, .42 * L - .42 * G)) * E, 'panza': Vector((-.1 * L, -.10 * L, -.34 * G + .22 * z)) * E, 'pecho': Vector((0, 0, -.12 * G + .08 * z)) * E}
        return q, mu, {'R': (Vector((-2.5 * A, -.3 * A, 4.3 * A)) * E, eul(-.25 * A, .95 * A))}
    accion('pisoton', 100, pisoton, 1, 2)
    import golpes_kuroyama; golpes_kuroyama.armar(accion, telas, CAB)
    arm.animation_data.action = rep; S.frame_start, S.frame_end = 0, N * 2; S.frame_set(0)
