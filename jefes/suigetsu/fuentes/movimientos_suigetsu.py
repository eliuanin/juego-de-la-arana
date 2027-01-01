"""Los movimientos de los dos peces. En los ejes de Blender: miran hacia -Y.
Cada cuadro es una lista de números (cuánto ondula, cuánto abre las agallas, cuánto cierra el abanico...) y de ahí salen los giros de todos los huesos.
  reposo, nada   en bucle
  agallas        abre las agallas de golpe y las deja abiertas un rato: es el aviso rojo
  giro           una vuelta entera, con los velos que llegan tarde
  abanico        (Sui) cierra el abanico como un palo, aguanta y lo abre de un latigazo"""
import math, re
import bpy
from mathutils import Quaternion, Vector
FPS = 30; TAU = 2 * math.pi; rad = math.radians; sen = math.sin
def paso(t, a, b): k = min(max((t - a) / (b - a), 0), 1); return k * k * (3 - 2 * k)
def golpe(t, a, b): k = min(max((t - a) / (b - a), 0), 1); return k ** 3
def rebota(t, a, f=3.2, d=5.): return 0 if t <= a else math.exp(-d * (t - a)) * sen(TAU * f * (t - a))       # sigue de largo y vuelve
BASE = dict(fase=0., cuerpo=.05, aleta=1., cola=1., agalla=0., boca=0., abre=0., cierra=0., cae=0., sube=0., cabecea=0., mira=0., vuelta=0., gira=0., tiembla=0., recoge=0.)


def reposo(t, T): w = TAU * t / T; return dict(fase=w, sube=.16 * sen(w), cabecea=.025 * sen(w + .8), mira=.05 * sen(w), agalla=.07 + .06 * sen(2 * w), boca=.10 + .10 * sen(2 * w + .5), abre=.02 * sen(w + 1))
def nada(t, T): w = TAU * t / T; return dict(fase=w, cuerpo=.15, aleta=1.35, cola=1.5, sube=.10 * sen(2 * w), cabecea=.03, agalla=.05, boca=.08, recoge=.22)
def agallas(t, T):
    w = TAU * t / T; a = paso(t, .05, .45) * (1 - paso(t, .45, .5)); b = golpe(t, .42, .56) * (1 - paso(t, 1.9, 2.5)); c = rebota(t, .56) * (t < 1.9)
    return dict(fase=w, aleta=1 - .55 * b, agalla=.10 * a + 1.06 * b + .10 * c, boca=.25 * a + .9 * b, abre=-.05 * a + .13 * b + .05 * c, cabecea=-.14 * a + .16 * b + .05 * c, sube=.35 * a - .2 * b, tiembla=b * (1 - paso(t, 1.5, 1.9)))
def giro(t, T):
    v = lambda t: paso(t, .35, 1.75); w = TAU * t / T; vel = (v(t + .03) - v(t - .03)) / .06; tarde = (v(t - .16 + .03) - v(t - .16 - .03)) / .06; carga = paso(t, 0, .35) * (1 - paso(t, .35, .7))
    return dict(fase=w, vuelta=TAU * v(t) - .30 * carga, gira=.62 * tarde + .15 * rebota(t, 1.75, 1.6, 2.6) - .25 * carga, mira=.22 * vel, sube=.5 * vel, abre=.10 * vel, cabecea=-.06 * vel, agalla=.06)
def abanico(t, T):
    w = TAU * t / T; c = paso(t, .1, .75) * (1 - golpe(t, 1.15, 1.34)); r = rebota(t, 1.34, 2.6, 4.); carga = paso(t, .75, 1.1) * (1 - golpe(t, 1.12, 1.3))
    return dict(fase=w, cierra=c - .05 * r, cae=rad(62) * c + rad(16) * carga - rad(20) * r, cabecea=-.10 * c - .05 * carga + .07 * r, sube=.3 * c + .2 * carga, agalla=.06, boca=.05, aleta=1 - .4 * c, cuerpo=.05)
DE = dict(getsu=dict(reposo=(reposo, 4.), nada=(nada, 2.), agallas=(agallas, 2.8), giro=(giro, 2.8)), sui=dict(reposo=(reposo, 4.), nada=(nada, 2.), agallas=(agallas, 2.8), giro=(giro, 2.8), abanico=(abanico, 2.6)))
CADENA = re.compile(r'(dorsal|falda|cola|manga|cinta|vara)(\d+)([a-f])(_[LR])?$')


def armar(arm, pez, EJES, cadenas):
    """EJES: {hueso: (con qué eje aletea, con cuál se despliega)}; cadenas: {aleta: cuántas}"""
    B = arm.data.bones; S = bpy.context.scene; arm.animation_data_create(); Q = lambda e, a: Quaternion(Vector(e), a); X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
    for pb in arm.pose.bones: pb.rotation_mode = 'QUATERNION'
    def pose(p):
        q, m = {}, {}; f = p['fase']; am = p['aleta']; tie = p['tiembla'] * .025 * sen(f * 31)
        q['raiz'] = Q(Z, p['vuelta']) @ Q(X, p['cabecea'] * .4); m['raiz'] = Vector((0, 0, p['sube']))
        for k in range(4): q[f'cola{k + 1}'] = Q(Z, p['cuerpo'] * (.5 + .35 * k) * sen(f - .6 * (k + 1)) + .10 * p['gira'] * (k + 1) / 2.5)
        q['cabeza'] = Q(Z, p['mira'] - p['cuerpo'] * .6 * sen(f) + tie) @ Q(X, p['cabecea']); q['mandibula'] = Q(X, .28 * p['boca'])
        for l, t in ((1, '_L'), (-1, '_R')):
            # la bisagra está adelante: la tapa sale para el costado
            q['agalla' + t] = Q(EJES['agalla' + t][0], -rad(62) * p['agalla'] + tie); q['branquia' + t] = Q(EJES['branquia' + t][0], -rad(44) * p['agalla'] + tie * 1.5)
        for n in ('halo', 'corona'):
            if n in EJES: q[n] = Q(X, -.03 * sen(f - .7) - .3 * p['cabecea'])
        for k, n in enumerate(('hilo1_L', 'hilo2_L', 'hilo1_R', 'hilo2_R', 'cuentas1', 'cuentas2')):
            if n in EJES: q[n] = Q(X, .10 * sen(f - 1.2 - .3 * k) - p['cabecea'] * .7) @ Q(Y, .07 * sen(f - k) - .3 * p['gira'])
        for n, (al, ab) in EJES.items():
            c = CADENA.match(n)
            if not c: continue
            g, k, j, l = c[1], int(c[2]) - 1, 'abcdef'.index(c[3]), {'_L': 1, '_R': -1}.get(c[4], 0); tot = cadenas[g]; u = k / max(tot - 1, 1) - .5
            if g in ('dorsal', 'falda', 'cola'):
                A = (.05, .11, .17)[j] * am * (p['cola'] if g == 'cola' else 1); d = f - 2.6 * u - .85 * j - {'dorsal': .6, 'falda': 1.2, 'cola': 2.4}[g]; s = -1 if g == 'falda' else 1
                q[n] = Q(al, A * sen(d) + .30 * p['gira'] * (.5 + .4 * j) * (1 if g != 'dorsal' else .7)) @ Q(ab, -s * (u * 1.1 + .25) * p['abre'] * (1.6 if j == 0 else .5) - s * (p['recoge'] * (.55 if j == 0 else .3) * (1 if g != 'cola' else 0)))
            elif g == 'manga': q[n] = Q(al, l * ((.20, .24)[j] * am * sen(f * (1 if pez == 'getsu' else 2) - .9 * j - .8 * k + (0 if l > 0 else .5)) + .5 * p['abre'] + .12 * p['gira'] * l))
            elif g == 'cinta': q[n] = Q(al, (.05 + .025 * j) * am * sen(f - .7 * j + (0 if l > 0 else .7)) - .10 * p['gira']) @ Q(X, -(.03 + .02 * j) * sen(f - .6 * j - 1) - .12 * p['recoge'] * 2)
            elif g == 'vara':
                ce = p['cierra']; w = 360 / (tot - 1)
                q[n] = Q(al, (.035, .075)[j] * am * (1 - ce) * sen(f - 1.1 * j - TAU * k / (tot - 1)) * p['cola']) @ (Q(ab, rad((tot // 2 - k) * (w - 1.8)) * ce) if j == 0 else Quaternion())
                if j == 0: m[n] = Vector(ab) * (k - tot // 2) * .05 * max(ce, 0)
        if 'abanico' in EJES: q['abanico'] = Q(Z, .10 * p['cola'] * sen(f - 2.6)) @ Q(X, p['cae'] * CAE)
        return q, m
    for nom, (fn, T) in DE[pez].items():
        ac = bpy.data.actions.new(f'{pez}_{nom}'); arm.animation_data.action = ac; n = int(round(T * FPS))
        for i in range(n + 1):
            q, m = pose({**BASE, **fn(i / FPS, T)})
            for h, k in q.items():
                R = B[h].matrix_local.to_quaternion(); pb = arm.pose.bones[h]; pb.rotation_quaternion = R.inverted() @ k @ R; pb.keyframe_insert('rotation_quaternion', frame=i, group=h)
            for t in ('_L', '_R'):          # cerrada, la parte roja se achica y no asoma
                pb = arm.pose.bones['branquia' + t]; a = {**BASE, **fn(i / FPS, T)}['agalla']; pb.scale = (min(max((a - .16) * 4, .03), 1),) * 3; pb.keyframe_insert('scale', frame=i, group=pb.name)
            for h, v in m.items(): pb = arm.pose.bones[h]; pb.location = B[h].matrix_local.to_quaternion().inverted() @ v; pb.keyframe_insert('location', frame=i, group=h)
        ac.use_fake_user = True; t = arm.animation_data.nla_tracks.new(); t.name = nom; t.strips.new(nom, 0, ac); t.mute = True
        for pb in arm.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0); pb.scale = (1, 1, 1)
    arm.animation_data.action = bpy.data.actions[pez + '_reposo']
# para dónde se acuesta el abanico: con la X de Blender, la parte de arriba hacia la cola (+Y)
CAE = -1
