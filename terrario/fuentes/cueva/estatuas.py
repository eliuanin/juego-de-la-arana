"""Las estatuas de piedra de los jefes, para la cueva de los portales: el mismo modelo de la pelea, quieto en una pose.
De cada una salen dos: la entera y la "_rota", que es como queda cuando ya se le gano al jefe.
Uso: python estatuas.py juego [jefe ...]   (sin jefes, las hace todas)
Para sumar un jefe: una linea mas en JEFES (y en ROTURAS, si las comunes no le quedan bien) y otro PortalJefe en terrarios/cueva.tscn. Si cambia el .glb de un jefe, volver a correrlo.
Mira a +Z, con el centro del pedestal en 0,0. Mismas herramientas y ejes que ../escorpion/modelos.py."""
import json, os, sys
JUEGO, CUALES = os.path.abspath(sys.argv[1]), sys.argv[2:]
SALIDA = JUEGO+'/terrarios/cueva'
sys.argv[1:] = [SALIDA, SALIDA]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
from modelos import *
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

MEDIDAS = {'gekko': (5.6, 7.2, 8.4, -.7), 'serpiente': (7.4, 7.4, 8.4, 0), 'suigetsu': (7.6, 7.6, 8.4, 0)}      # las que no entran con esas: alto, ancho, largo y cuanto se corre para adelante
ALTO, ANCHO, LARGO = 6.6, 7.2, 8.4          # hasta donde puede llegar la figura, sin el pedestal
TRIANGULOS = 16000
# jefe: animacion, en que parte de ella se queda (0 a 1), lo que no va
JEFES = {
    'escorpion': ('amenaza', .5, ()),
    'sapo': ('golpe_tambor', .38, ()),
    'mantis': ('tijera', .45, ()),
    'gekko': ('ronda', .55, ()),
    'serpiente': (None, 0, ('capucha', 'puntas')),     # lo de la fase 2
    'kuroyama': ('pisoton', .3, ('delantal',)),        # el delantal es solo de la entrada
    'suigetsu': (None, 0, ()),                         # son dos peces: los pone dos_peces
    'tsuchigumo': ('reposo', .25, ('pelos', 'mascara_negra', 'ojos_negra')),   # fase 1: la katana clavada; sin pelos, que en piedra son puas
}
ARCHIVO = {'serpiente': 'kiyohime'}         # si el .glb no se llama como el jefe
PEDESTAL = {'serpiente': 3.6}               # radio, si no le alcanza el que sale solo
ROSCA = {'serpiente': (2.95, 4.4)}          # la que tiene la figura enroscada abajo: radio y hasta que altura llega. Es otro choque, y se trepa
SUBE_CAMPANA = 1.                           # en la estatua asoma un poco mas que en la pelea, para que de frente se vea la luz
# cuantos triangulos lleva cada malla. Si no esta, se reparten TRIANGULOS por igual: a ella le quedaria el cuerpo en puntas
REPARTO = {'serpiente': {'cuerpo': 7500, 'cara': 3600, 'boca': 300, 'ojos': 400, 'antifaz': 2200, 'cordon': 300, 'obi': 3200, 'cordon_obi': 500, 'lazo': 2200, 'campana': 3600, 'lumbre': 500}}
REPARTO['suigetsu'] = {'getsu_aletas': 9000, 'getsu_cuerpo': 2200, 'getsu_agallas': 500, 'getsu_ojos': 800, 'getsu_adorno': 2600, 'sui_aletas': 3800, 'sui_cuerpo': 2200, 'sui_agallas': 500, 'sui_ojos': 800, 'sui_adorno': 1600, 'sui_abanico': 4200}
REPARTO['tsuchigumo'] = {'cuerpo': 15000, 'katana': 2200, 'mascara_blanca': 2000, 'ojos_blanca': 900, 'pintura_mascara': 1100}
MEDIDAS['tsuchigumo'] = (7.4, 7.8, 8.2, 0)          # es el ultimo: mas grande que los demas
# lo que brilla ademas de los ojos
BRILLA = ('ojos', 'papel', 'lumbre', 'getsu_ojos', 'sui_ojos', 'ojos_blanca')
# lo que va en una piedra mas oscura: de lejos se tiene que ver que lleva ropa
OSCURA = {'serpiente': ('obi', 'cordon_obi', 'lazo'), 'kuroyama': ('faja', 'soga', 'flecos'), 'tsuchigumo': ('pintura_mascara',)}
# el pez negro, en una que se despegue de la pared de la cueva
NOCHE = {'suigetsu': ('sui_aletas', 'sui_cuerpo', 'sui_agallas', 'sui_adorno', 'sui_abanico')}
# y lo que va en una mas clara: el pez blanco contra el negro
CLARA = {'suigetsu': ('getsu_aletas', 'getsu_cuerpo', 'getsu_agallas', 'getsu_adorno'), 'tsuchigumo': ('mascara_blanca', 'katana')}
# la cola del gekko, levantada al costado para que el farol se vea de frente: para donde va cada hueso (ejes de Blender)
COLA_GEKKO = [(.15, 1, .15), (.55, .7, .7), (.6, .3, 1), (.45, .05, 1), (.35, -.1, 1), (.30, -.3, 1), (.55, -.5, .7), (.8, -.5, .1)]
MIRA_GEKKO = .32                            # cuanto baja la cabeza en cada uno de los dos huesos del cuello
# por donde se rompe cada una: (punto, para donde se va lo que se cae, medio ancho del corte). El punto va en partes de la
# figura: x y z de -1 a 1 desde el medio, y de 0 (los pies) a 1. Lo que se corta queda tirado al pie. Que la cara se reconozca
COMUNES = [((.45, .62, 0), (1, .5, 0), 2.2), ((-.5, .85, 0), (-.6, 1, 0), 1.6)]
ROTURAS = {
    'escorpion': [((.0, .62, -.2), (.1, 1, -.1), 1.5), ((-.45, .55, .3), (-.4, 1, .2), 1.5)],
    'sapo': [((.42, .58, 0), (.9, .8, -.1), 3.2), ((-.45, .66, .2), (-.9, 1, .2), 2.2)],
    'mantis': [((.34, .60, 0), (1, .35, 0), 2.6), ((-.72, .8, 0), (-.8, .8, 0), 1.2)],
    'gekko': [((.62, .60, -.5), (1, .25, 0), 2.0), ((.35, .50, -.8), (.3, 1, 0), 1.6), ((.52, .36, .45), (.5, -.45, .8), 1.3)],
    'tsuchigumo': [((.55, .62, .25), (1, .6, .3), 1.7), ((-.7, .55, -.2), (-1, .6, 0), 1.6)],     # la punta de dos patas
    'suigetsu': [((.55, .86, 0), (.7, 1, 0), 2.6), ((-.72, .30, 0), (-1, -.3, 0), 2.2)],     # un pedazo del abanico y uno de los velos
    'serpiente': [((.20, .86, -.12), (1, .55, -.15), 1.5), ((-.62, .30, .35), (-1, .5, .3), 1.5)],
}
# a que altura la cruzan las rajaduras, de 0 a 1. Al escorpion no por el medio: ahi estan los ojos y el sombrero
GRIETAS = {'escorpion': (.60,), 'tsuchigumo': (.28, .45), 'suigetsu': (.30, .62)}
# como en modelo_escorpion.gd: la cola exagerada y donde lleva el sombrero
COLA = {'cola1': (1.1, 1.2, 1.1), 'cola2': (1.15, 1.3, 1.15), 'cola3': (1.2, 1.4, 1.2), 'cola4': (1.25, 1.5, 1.25), 'cola5': (1.3, 1.6, 1.3), 'aguijon': (1.45, 1.9, 1.45)}


def a_godot(o, mat):
    """los triangulos de esa malla como se ve ahora, soldados, en ejes de Godot"""
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bm = bmesh.new(); bm.from_mesh(me); bm.transform(mat)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    return me


def achicar(me, ratio):
    o = bpy.data.objects.new('t', me); bpy.context.scene.collection.objects.link(o); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(ratio, 1)
    bpy.context.view_layer.update(); r = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    return np.array([(v.co.x, v.co.z, -v.co.y) for v in r.vertices]), [tuple(p.vertices) for p in r.polygons]


def pedestal(m, r=2.75):
    """tres escalones de piedra de ocho lados, gastados"""
    k = np.random.default_rng(5); n = 8
    for y0, y1, q in ((-.3, .45, 1.), (.45, .75, .9), (.75, 1.3, .8)):
        V = [((q*r-(.1 if e in (0, 3) else 0))*cos(a)+k.uniform(-.05, .05), y, (q*r-(.1 if e in (0, 3) else 0))*sin(a)+k.uniform(-.05, .05))
             for e, y in enumerate((y0, y0+.08, y1-.1, y1)) for a in pi/8+np.arange(n)*2*pi/n]
        F = [(i*n+j, (i+1)*n+j, (i+1)*n+(j+1) % n, i*n+(j+1) % n) for i in range(3) for j in range(n)]+[tuple(range(3*n, 4*n))[::-1]]
        m.sumar(V, F, 'pedestal')
    return 1.3


def pose_gekko(arm):
    """de guardia: la cola con el farol colgando derecho, y devuelve donde apoya cada mano"""
    for i, d in enumerate(COLA_GEKKO):
        h = arm.pose.bones[f'cola{i}']; bpy.context.view_layer.update(); d = Vector(d).normalized(); q = h.matrix.to_3x3().normalized(); giro = q.col[1].rotation_difference(d)
        h.matrix = Matrix.Translation(h.matrix.translation)@(giro.to_matrix()@q).to_4x4()
    bpy.context.view_layer.update(); h = arm.pose.bones['soga']; h.matrix = Matrix.Translation(h.matrix.translation)@arm.data.bones['soga'].matrix_local.to_3x3().to_4x4(); arm.pose.bones['cuelga'].matrix_basis = Matrix()
    for h in ('cuello', 'cabeza'):                                      # que mire al que llega, y no al techo
        h = arm.pose.bones[h]; h.matrix = Matrix.Translation(h.matrix.translation)@Matrix.Rotation(MIRA_GEKKO, 4, 'X')@h.matrix.to_3x3().to_4x4(); bpy.context.view_layer.update()
    return [arm.matrix_world@((arm.pose.bones[h].head+arm.pose.bones[h].tail*2)/3) for h in ('mano_L', 'mano_R')]


def almena(m, manos, r):
    """el pedazo de muralla donde el gekko apoya las manos: un muro bajo con dos dientes"""
    k = np.random.default_rng(8); z = float(np.mean([q[2] for q in manos])); n = len(m.V); cajas = [((0, .7, z), (1.55, 1., .5))]
    for x, y, _ in manos: cajas.append(((x, (y-.3)/2, z), (.62, (y+.3)/2, .58)))
    for c, h in cajas:
        V = [np.array(c)+[sx*h[0]*g, sy*h[1], sz*h[2]*g]+k.uniform(-.035, .035, 3)*[1, 0, 1] for sy, g in ((-1, 1.04), (.8, 1), (1, .9)) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        m.sumar(V, [(i*4+j, i*4+4+j, i*4+4+(j+1) % 4, i*4+(j+1) % 4) for i in range(2) for j in range(4)]+[(0, 1, 2, 3), (11, 10, 9, 8)], 'pedestal')
    return m.V[n:]


def bultos(jefe, V):
    """los choques de la figura"""
    if jefe not in ROSCA: return [bulto(V, aprieta=90)]
    r, y = ROSCA[jefe]; return [prisma_pedestal(r, 1., 1.2, y), bulto(V[V[:, 1] > y-.1], aprieta=90)]


def quedarse(arm, a, parte):
    for t in arm.animation_data.nla_tracks: t.mute = True
    arm.animation_data.action = a; arm.animation_data.action_slot = a.slots[0]
    q = a.frame_range[0]+(a.frame_range[1]-a.frame_range[0])*parte; bpy.context.scene.frame_set(int(q), subframe=q % 1)
    arm.animation_data.action = None                                    # la pose queda; ahora se puede tocar


def pose_serpiente(arm):
    """enroscada en su campana. No tiene animaciones: la pose la guarda jefes/serpiente/pruebas/pose_estatua.gd del juego"""
    pose = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pose_serpiente.json'))); g = Matrix.Rotation(pi/2, 4, 'X')
    tanda = [h for h in arm.pose.bones if not h.parent]
    while tanda:                                                        # de los padres a los hijos
        for h in tanda:
            if h.name in pose: x, y, z, o = pose[h.name]; h.matrix = g@Matrix([(x[i], y[i], z[i], o[i]) for i in range(3)]+[(0, 0, 0, 1)])@g.inverted()@h.bone.matrix_local
        bpy.context.view_layer.update(); tanda = [c for h in tanda for c in h.children]


def separar_ojos():
    """en la tsuchigumo la malla de los ojos trae tambien lo pintado en la mascara: eso va aparte, en piedra y sin brillo"""
    o = bpy.data.objects['ojos_blanca']; im = o.data.materials[0].node_tree.nodes; im = next(n.image for n in im if n.type == 'TEX_IMAGE')
    w, h = im.size; px = np.array(im.pixels[:], np.float32).reshape(h, w, 4)[..., :3]; uv = o.data.uv_layers[0].data
    def brasa(p):       # naranja y amarillo de la brasa, o el brillito blanco
        u, v = uv[p.loop_start].uv; r, g, b = px[min(int((v % 1)*h), h-1), min(int((u % 1)*w), w-1)]; return r > .75 and (g < .75 or b < .75) and not (g > .75 and b > .6) or min(r, g, b) > .97
    es = [brasa(p) for p in o.data.polygons]; otra = o.copy(); otra.data = o.data.copy(); otra.name = 'pintura_mascara'; bpy.context.scene.collection.objects.link(otra)
    for q, quedan in ((o, True), (otra, False)):
        bm = bmesh.new(); bm.from_mesh(q.data); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for f, e in zip(bm.faces, es) if e != quedan], context='FACES'); bm.to_mesh(q.data); bm.free()
    print('  brasa', sum(es), 'caras de', len(es))


# los dos peces en redondo, de perfil: cada uno curva el cuerpo por un espiral que va de la cabeza, cerca del medio, a la cola, en el borde
CABEZA_R, COLA_R, VUELTA, GIRO_YIN = 2.9, 7.4, 3.9, 2.25
LARGO_PEZ = {'getsu': 22., 'sui': 21.}
def espiral(t):
    """el punto y para donde queda el lomo, con t de 0 (la trompa) a 1 (la punta de la cola)"""
    def f(t): r, a = CABEZA_R+(COLA_R-CABEZA_R)*t, GIRO_YIN+VUELTA*t; return np.stack([r*np.cos(a), r*np.sin(a)], -1)
    p = f(t); d = f(t+1e-3)-p; d /= np.linalg.norm(d, axis=-1, keepdims=True); return p, np.stack([d[..., 1], -d[..., 0]], -1), d


def dos_peces():
    """Getsu y Sui uno al lado del otro, persiguiendose en redondo como un yin y yang. Los dos tienen el mismo lugar: uno es el otro dado media vuelta"""
    partes = []
    for pez, parte in (('getsu', .30), ('sui', .10)):
        antes, acciones = set(bpy.data.objects), set(bpy.data.actions); bpy.ops.import_scene.gltf(filepath=f'{JUEGO}/jefes/suigetsu/{pez}.glb'); nuevos = set(bpy.data.objects)-antes
        arm = next(o for o in nuevos if o.type == 'ARMATURE'); quedarse(arm, next(a for a in set(bpy.data.actions)-acciones if a.name.startswith('reposo')), parte); bpy.context.view_layer.update()
        hueso = lambda n: np.array(arm.matrix_world@arm.pose.bones[n].head)
        cabeza, cola = hueso('cabeza'), hueso('cola4'); eje = cola-cabeza; baja = np.arctan2(-eje[2], eje[1]); c, s = cos(baja), sin(baja); largo = LARGO_PEZ[pez]
        def recto(V):
            """con el cuerpo acostado: a lo largo desde la trompa, para el lomo y de costado"""
            y, z = V[:, 1]-cabeza[1], V[:, 2]-cabeza[2]; return np.stack([y*c-z*s+1.9, y*s+z*c, V[:, 0]], 1)
        for o in sorted(nuevos, key=lambda o: o.name):
            n = o.name.split('.')[0]
            if o.type != 'MESH' or n == 'branquias' or not any(x.type == 'ARMATURE' for x in o.modifiers): continue
            me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); me.transform(o.matrix_world); V = np.array([v.co for v in me.vertices])
            if pez == 'getsu' and n == 'adorno':                        # el halo, de cara: es el circulo de la cabeza
                V = np.stack([V[:, 0]+2.3, V[:, 2]-11.2, (V[:, 1]-cabeza[1])+1.3], 1); rigido = 2.3
            elif n == 'abanico':                                        # y el abanico tambien, abierto para atras
                q = recto(cola[None])[0]; a, b = V[:, 0]-cola[0], V[:, 2]-cola[2]; V = np.stack([q[0]+2.4+.95*b, q[1]-.9*a, (V[:, 1]-cola[1])*.6+1.6], 1); rigido = None
            else: V = recto(V); V[:, 2] *= .95; rigido = None
            if pez == 'sui': V = V*1.12
            if (pez, n) == ('sui', 'cuerpo'):                           # la cola se afina hasta el medio del abanico: si no, termina cortada
                fin = V[:, 0].max(); f = np.clip((V[:, 0]-fin*.5)/(fin*.5), 0, 1); m = V[V[:, 0] > fin-.5].mean(0); V[:, 1:] = m[1:]*f[:, None]+V[:, 1:]*(1-f[:, None])+(V[:, 1:]-m[1:])*.22*f[:, None]; V[:, 0] += 1.9*f*f; V[:, 2] += 1.2*f*f
            u, h, x = V.T
            if rigido is not None:
                p, lomo, d = espiral(np.array(rigido/largo)); P = p+np.outer(u-rigido, d)+np.outer(h, lomo)
            else:
                t = u/largo; p, lomo, d = espiral(np.clip(t, 0, None)); p = p+d*np.minimum(u, 0)[:, None]
                h = h*(1-.45*np.clip(t, 0, 1)**1.5); h = np.where(h < 0, -3.6*np.tanh(-h/3.6), h); P = p+lomo*h[:, None]
            g = 1 if pez == 'getsu' else -1
            me.vertices.foreach_set('co', np.stack([g*P[:, 0], x, g*P[:, 1]], 1).ravel()); me.update()
            q = bpy.data.objects.new(f'{pez}_{n}', me); bpy.context.scene.collection.objects.link(q); partes.append((q, Matrix()))
    bpy.context.view_layer.update(); return partes


def estatua(jefe):
    anima, parte, sin = JEFES[jefe]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if jefe == 'suigetsu': peces = dos_peces()
    else: bpy.ops.import_scene.gltf(filepath=f'{JUEGO}/jefes/{jefe}/{ARCHIVO.get(jefe, jefe)}.glb')
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    if anima: quedarse(arm, bpy.data.actions[anima], parte)
    if jefe == 'serpiente': pose_serpiente(arm)
    if jefe == 'escorpion':
        for h, e in COLA.items(): arm.data.bones[h].inherit_scale = 'NONE'; arm.pose.bones[h].scale = e
    manos = pose_gekko(arm) if jefe == 'gekko' else []
    if jefe == 'tsuchigumo': separar_ojos()
    bpy.context.view_layer.update()
    sueltas = peces if jefe == 'suigetsu' else [(o, o.matrix_world.copy()) for o in bpy.data.objects if o.type == 'MESH' and any(x.type == 'ARMATURE' for x in o.modifiers) and o.name not in sin]
    partes = [(o, t, 'ojos' if o.name in BRILLA else 'estatua_oscura' if o.name in OSCURA.get(jefe, ()) else 'estatua_noche' if o.name in NOCHE.get(jefe, ()) else 'estatua_clara' if o.name in CLARA.get(jefe, ()) else 'estatua') for o, t in sueltas]
    if jefe == 'escorpion':
        lugar = arm.matrix_world@arm.pose.bones['cuerpo'].matrix; antes = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=f'{JUEGO}/jefes/escorpion/sombrero.glb')
        g = Matrix.Rotation(pi/2+.27, 4, 'X')@Matrix.Rotation(.17, 4, 'Z')@Matrix.Scale(.74, 4); g = Matrix.Translation((.04, .82, .50))@g
        for o in set(bpy.data.objects)-antes:
            if o.type == 'MESH' and o.name.startswith('sombrero'): partes.append((o, lugar@g@Matrix.Rotation(-pi/2, 4, 'X'), 'estatua'))
    if jefe == 'serpiente':
        antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{JUEGO}/jefes/serpiente/campana.glb')
        partes += [(o, Matrix.Translation((0, 0, SUBE_CAMPANA))@o.matrix_world, 'ojos' if o.name in BRILLA else 'estatua') for o in set(bpy.data.objects)-antes if o.type == 'MESH' and o.name in ('campana', 'lumbre')]
    mallas = [(a_godot(o, t), mat) for o, t, mat in partes]; total = sum(len(me.polygons) for me, _ in mallas); cuantos = REPARTO.get(jefe, {})
    P = [(achicar(me, cuantos[o.name]/len(me.polygons) if o.name in cuantos else TRIANGULOS/total), mat) for (me, mat), (o, _, _) in zip(mallas, partes)]
    T = np.concatenate([V for (V, _), _ in P]); a, b = T.min(0), T.max(0); alto, ancho, largo, corre = MEDIDAS.get(jefe, (ALTO, ANCHO, LARGO, 0)); e = min(alto/(b[1]-a[1]), ancho/(b[0]-a[0]), largo/(b[2]-a[2]))
    print(jefe, 'mide', (b-a).round(2), 'escala', round(e, 2)); c = np.array([(a[0]+b[0])/2, a[1], (a[2]+b[2])/2-corre/e])
    global RADIO_PEDESTAL
    RADIO_PEDESTAL = PEDESTAL.get(jefe) or max(2.75, min(3.3, e*max(b[0]-a[0], b[2]-a[2])*.46)); m = Malla(); piso = pedestal(m, RADIO_PEDESTAL)
    if manos:                                                           # la altura justa abajo de cada palma
        cerca = lambda q: T[np.hypot(T[:, 0]-q[0], T[:, 2]-q[2]) < .5]; manos = [np.array([q.x, q.z, -q.y]) for q in manos]
        manos = [(np.array([q[0], cerca(q)[:, 1].min(), q[2]])-c)*e+[0, piso, 0] for q in manos]; almena(m, manos, RADIO_PEDESTAL)
        print('  manos', np.round(manos, 2).tolist())
    muros = [np.array(V) for V in m.V[3:]]
    for (V, F), mat in P: m.sumar((V-c)*e+[0, piso-.04, 0], F, mat)
    for x in list(bpy.data.materials): bpy.data.materials.remove(x)      # si no, la estatua se lleva la pintura del jefe
    cuerpo = (T-c)*e+[0, piso, 0]
    m.guardar(f'{SALIDA}/estatua_{jefe}', [m.V[0], m.V[1], m.V[2], *muros, *bultos(jefe, cuerpo)])
    romper(jefe, mallas, c, e, piso, manos)


# ---- la rota
def objeto(V, F, mats=(), cuales=None):
    me = bpy.data.meshes.new('r'); me.from_pydata(np.asarray(V, float).tolist(), [], [list(map(int, f)) for f in F])
    for n in mats: me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
    if cuales is not None: me.polygons.foreach_set('material_index', cuales)
    o = bpy.data.objects.new('r', me); bpy.context.scene.collection.objects.link(o); return o
def aplicar(o, tipo, **k):
    m = o.modifiers.new('m', tipo)
    for a, v in k.items(): setattr(m, a, v)
    n = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = n; return o
def cortar(o, otro, como):
    n = o.copy(); n.data = o.data.copy(); bpy.context.scene.collection.objects.link(n)
    return aplicar(n, 'BOOLEAN', operation=como, solver='MANIFOLD', object=otro, material_mode='TRANSFER')
def datos(o):
    o.data.calc_loop_triangles(); V = np.array([v.co for v in o.data.vertices]).reshape(-1, 3)
    return V, [tuple(t.vertices) for t in o.data.loop_triangles], [o.data.materials[t.material_index].name for t in o.data.loop_triangles]
def sin_sueltos(o, menos=120):
    """saca las esquirlas que quedarian flotando"""
    bm = bmesh.new(); bm.from_mesh(o.data); vistos = set(); fuera = []
    for v in bm.verts:
        if v in vistos: continue
        isla, cola = [], [v]; vistos.add(v)
        while cola:
            x = cola.pop(); isla.append(x)
            for a in x.link_edges:
                y = a.other_vert(x)
                if y not in vistos: vistos.add(y); cola.append(y)
        if len(isla) < menos: fuera += isla
    bmesh.ops.delete(bm, geom=fuera, context='VERTS'); bm.to_mesh(o.data); bm.free()
def cuna(p, d, medio, k, mat, grueso=9., aspero=.16, n=9):
    """un bloque que empieza en p y va para d, con la cara de adelante quebrada: lo que toca se separa"""
    d = np.asarray(d, float)/np.linalg.norm(d); u = np.cross(d, (0, 0, 1) if abs(d[2]) < .8 else (1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(d, u); g = ruidos(.7, k.uniform(0, 90)); t = np.linspace(-1, 1, n)
    alto = np.array([[aspero*2.2*float(g(a*medio, b*medio, 0.))+k.uniform(-.5, .5)*aspero for b in t] for a in t])
    V = [np.asarray(p)+u*a*medio+v*b*medio+d*(alto[i, j]+q) for q in (0, grueso) for i, a in enumerate(t) for j, b in enumerate(t)]; N = n*n; F = []
    for i in range(n-1):
        for j in range(n-1): q = (i*n+j, (i+1)*n+j, (i+1)*n+j+1, i*n+j+1); F += [q[::-1], tuple(N+x for x in q)]
    b = [i*n for i in range(n)]+[(n-1)*n+j for j in range(1, n)]+[i*n+n-1 for i in range(n-2, -1, -1)]+[j for j in range(n-2, 0, -1)]
    F += [(x, y, N+y, N+x) for x, y in zip(b, b[1:]+b[:1])]; o = objeto(V, F, [mat]); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o


def romper(jefe, mallas, c, e, piso, manos):
    k = np.random.default_rng(3); V, F, ojos = [], [], []; n = 0
    for me, mat in mallas:
        q = np.array([(v.co.x, v.co.z, -v.co.y) for v in me.vertices]); V.append((q-c)*e+[0, piso-.04, 0]); ojos += [(V[-1]+.055*np.array([(v.normal.x, v.normal.z, -v.normal.y) for v in me.vertices]), [tuple(p.vertices) for p in me.polygons])] if mat == 'ojos' else []; F += [tuple(i+n for i in p.vertices) for p in me.polygons]; n += len(q)
    o = objeto(np.concatenate(V), F, ['estatua'])
    aplicar(o, 'SOLIDIFY', thickness=.08, offset=0)                             # las telas y las hojas no tienen grosor: sin esto quedan agujereadas
    aplicar(o, 'REMESH', mode='VOXEL', voxel_size=.035); aplicar(o, 'DECIMATE', ratio=min(1, TRIANGULOS*.8/len(o.data.polygons)/2))
    o.data.materials.clear(); cual = np.zeros(len(o.data.polygons), np.int32)
    piedras = ['estatua']+['estatua_oscura']*(jefe in OSCURA)+['estatua_noche']*(jefe in NOCHE)+['estatua_clara']*(jefe in CLARA)
    for n in piedras: o.data.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
    if len(piedras) > 1:                                                       # cada cara, de la piedra que tenia lo mas cercano
        eran = np.concatenate([[piedras.index(mat) if mat in piedras else 0]*len(me.polygons) for me, mat in mallas]); cerca = BVHTree.FromPolygons(np.concatenate(V).tolist(), F)
        cual[:] = [eran[cerca.find_nearest(p.center)[2]] for p in o.data.polygons]
    o.data.polygons.foreach_set('material_index', cual)
    A = np.array([v.co for v in o.data.vertices]); a, b = A.min(0), A.max(0); lugar = lambda p: np.array([(a[0]+b[0])/2+p[0]*(b[0]-a[0])/2, a[1]+p[1]*(b[1]-a[1]), (a[2]+b[2])/2+p[2]*(b[2]-a[2])/2])
    caidas = []
    for p, d, medio in ROTURAS.get(jefe, COMUNES):
        q = cuna(lugar(p), d, medio, k, 'estatua_quebrada'); caidas.append(cortar(o, q, 'INTERSECT')); o = cortar(o, q, 'DIFFERENCE')
    for y, d in zip(GRIETAS.get(jefe, (.30, .50)), ((.35, 1, .2), (-.5, 1, .15))):  # rajaduras que la cruzan
        o = cortar(o, cuna(lugar((0, y, 0)), d, 5., k, 'grieta', .11, .30, 13), 'DIFFERENCE')
    sin_sueltos(o)
    m = Malla(); pedestal(m, RADIO_PEDESTAL); muros = almena(m, manos, RADIO_PEDESTAL) if manos else []; ped = objeto(np.concatenate(m.V), m.F+[tuple(range(q, q+8)) for q in (0, 32, 64)], ['pedestal']); bm = bmesh.new(); bm.from_mesh(ped.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(ped.data); bm.free()
    r = RADIO_PEDESTAL; ped = cortar(ped, cuna((r*.60, .95, r*.52), (1, .75, .9), 2.4 if manos else 1.6, k, 'estatua_quebrada'), 'DIFFERENCE')
    ped = cortar(ped, cuna((-r*.35, .5, 0), (1, .12, -.25), 4., k, 'grieta', .07, .25, 13), 'DIFFERENCE')
    m = Malla(); choques = [np.concatenate(pedazo) for pedazo in [[prisma_pedestal(r, 1.0, -.3, .45)], [prisma_pedestal(r, .8, .4, 1.2)]]]+[np.minimum(V, [9, 1., 9]) if V[:, 0].min() > 0 else np.array(V) for V in muros]   # el diente de ese lado se quebro
    def poner(V, F, M):
        for mat in dict.fromkeys(M):
            f = [t for t, x in zip(F, M) if x == mat]; u = sorted({i for t in f for i in t}); w = {i: j for j, i in enumerate(u)}; m.sumar(V[u], [tuple(w[i] for i in t) for t in f], mat)
    poner(*datos(ped)); W = datos(o); poner(*W); choques += bultos(jefe, W[0])
    cuerpo = BVHTree.FromPolygons(W[0].tolist(), W[1])
    for O, T in ojos:                                                           # los ojos, encima de la piedra, donde todavia hay piedra
        hay = [cuerpo.find_nearest(q)[3] < .12 for q in O.tolist()]; T = [t for t in T if all(hay[i] for i in t)]
        if T: poner(O, T, ['ojos']*len(T))
    for i, q in enumerate(caidas):                                              # lo caido: acostado sobre su cara mas chata, al pie
        sin_sueltos(q, len(q.data.vertices)*.4); W, F, M = datos(q)
        if len(W) < 20: print('  corte vacio', jefe, i); continue
        g = np.linalg.svd(W-W.mean(0), full_matrices=False)[2]; g = np.array([g[0], g[2], np.cross(g[0], g[2])]); W = (W-W.mean(0))@g.T
        w = (.35, -.5)[i % 2]; cw, sw = cos(w), sin(w); W = W@np.array([[cw, 0, sw], [0, 1, 0], [-sw, 0, cw]]).T
        x = (1 if i % 2 == 0 else -1)*(r+.15+min(1., abs(W[:, 0]).max()*.45)); W += [x, -.06-W[:, 1].min(), 1.5-.5*i if i < 2 else 3.1]; poner(W, F, M); y = np.quantile(W[:, 1], .85); choques.append(np.concatenate([W*[1, 0, 1]+[0, h, 0] for h in (-.05, y)]))   # costados derechos y techo plano: se trepa
        print('  caido', i, np.ptp(W, axis=0).round(1), 'en', W.mean(0).round(1))
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1); I = np.array([v.co for v in bm.verts]); T = [tuple(v.index for v in f.verts) for f in bm.faces]; bm.free()
    for _ in range(34):                                                         # cascotes
        t, z = k.uniform(-.5, pi+.5), r+abs(k.normal(.2, .55)); q = min(k.gamma(2.2, .06)+.05, .34); arriba = k.random() < .25; y = 1.3 if arriba else 0; z = k.uniform(.45, .7)*r if arriba else z
        m.sumar(I*(1+k.uniform(-.3, .3, (12, 1)))*[q*1.3, q*.8, q]+[z*cos(t), y+q*.3, z*sin(t)], T, k.choice(['estatua', 'estatua_quebrada', 'pedestal'], p=[.5, .35, .15]))
    for x in list(bpy.data.materials): bpy.data.materials.remove(x)
    m.guardar(f'{SALIDA}/estatua_{jefe}_rota', choques)
def prisma_pedestal(r, q, y0, y1): return np.array([(q*r*cos(a), y, q*r*sin(a)) for a in pi/8+np.arange(8)*pi/4 for y in (y0, y1)])


for j in CUALES or JEFES: estatua(j)
