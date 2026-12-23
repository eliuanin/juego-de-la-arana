"""Le pone huesos a arana.glb para poder animarla en Godot.
Uso: blender -b -P esqueleto.py -- arana.glb SALIDA.glb
Cada pata tiene dos huesos (femur y tibia) y una marca en la punta (pie). La malla no cambia, solo se le suman pesos."""
import bpy, sys, os, numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import modelo3d as M
entrada, salida = sys.argv[sys.argv.index('--')+1:][:2]

# las articulaciones salen del mismo script que genero el modelo
J = {}
_leg = M.leg
def leg(nombre, pts, *a, **k): J[nombre] = np.array([np.asarray(p, float) for p in pts]); return _leg(nombre, pts, *a, **k)
M.leg = leg; M.IRIS = True
partes = M.build(eye=1.75, chunk=1.06)

# a = lado -X, b = lado +X
PATAS = {'p1i': 'brazo_a', 'p1d': 'brazo_b'}
for n in (2, 3, 4): PATAS[f'p{n}-1'] = f'pata{n}_a'; PATAS[f'p{n}1'] = f'pata{n}_b'
def grupo(n):
    if n in PATAS: return PATAS[n]
    if n.startswith('palpo'): return 'palpo_a' if n.endswith('-1') else 'palpo_b'
    if n in ('hoja', 'empunadura', 'pomo', 'tsuba'): return 'katana'
    if n.startswith(('abdomen', 'hilera', 'obi', 'nudo', 'mono', 'cinta', 'vaina', 'sageo')): return 'abdomen'
    return 'cuerpo'

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=entrada)
mallas = [o for o in bpy.context.scene.objects if o.type == 'MESH']

# ---- huesos
ar = bpy.data.armatures.new('esqueleto'); ob = bpy.data.objects.new('esqueleto', ar); bpy.context.scene.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob; bpy.ops.object.mode_set(mode='EDIT')
def hueso(n, a, b, padre=None):
    h = ar.edit_bones.new(n); h.head, h.tail = Vector(a), Vector(b)
    if padre: h.parent = ar.edit_bones[padre]
hueso('cuerpo', (0, 0, .95), (0, -.4, .95)); hueso('abdomen', (0, .42, .82), (0, 1.2, .78), 'cuerpo')
g0 = np.array([.14, -1.06, .66]); hueso('katana', g0, g0+np.array([.2, -.05, .34]), 'cuerpo')
for q, l in ((-1, 'a'), (1, 'b')): p = J[f'palpo{q}']; hueso(f'palpo_{l}', p[0], p[3], 'cuerpo')
rodilla = {}
for viejo, n in PATAS.items():
    p = J[viejo]; k = (p[2]+p[3])/2; rodilla[n] = (p[0], k, p[6])
    hueso(n+'_femur', p[0], k, 'cuerpo'); hueso(n+'_tibia', k, p[6], n+'_femur')
    d = p[6]-k; hueso(n+'_pie', p[6], p[6]+d/np.linalg.norm(d)*.08, n+'_tibia')
bpy.ops.object.mode_set(mode='OBJECT')

# ---- a que parte pertenece cada vertice: la mas cercana del modelo original
quien = np.concatenate([[i]*len(p['V']) for i, p in enumerate(partes)]); todos = np.concatenate([p['V'] for p in partes])
es_pelo = np.array([p['mat'] == 'fur' for p in partes])[quien]
def arbol(cuales):     # el pelo solo busca entre partes con pelo, y el resto entre las demas
    kd = KDTree(len(cuales))
    for i in cuales: kd.insert(todos[i], int(i))
    kd.balance(); return kd
arboles = {True: arbol(np.flatnonzero(es_pelo)), False: arbol(np.flatnonzero(~es_pelo))}
lejos = 0
for o in mallas:
    kd = arboles[o.name.startswith('pelo')]
    me = o.data; mat = np.array(o.matrix_world); V = np.empty(len(me.vertices)*3); me.vertices.foreach_get('co', V)
    V = V.reshape(-1, 3) @ mat[:3, :3].T + mat[:3, 3]; n = len(V)
    # islas: cada mechon de pelo se mueve entero (el glb repite vertices en las costuras, se juntan por posicion)
    _, junto = np.unique(np.round(V, 4), axis=0, return_inverse=True); junto = junto.ravel()
    raiz = list(range(junto.max()+1))
    def r(x):
        while raiz[x] != x: raiz[x] = raiz[raiz[x]]; x = raiz[x]
        return x
    E = np.empty(len(me.edges)*2, int); me.edges.foreach_get('vertices', E)
    for a, b in E.reshape(-1, 2): a, b = r(junto[a]), r(junto[b]); raiz[a] = b
    isla = np.array([r(x) for x in junto])
    P = {}
    def peso(h, i, w): 
        if w > .001: P.setdefault(h, []).append((i, w))
    orden = np.argsort(isla, kind='stable'); cortes = np.flatnonzero(np.diff(isla[orden]))+1
    for idx in np.split(orden, cortes):
        c = [kd.find(V[i]) for i in idx]; dist = np.array([x[2] for x in c]); ids = quien[[x[1] for x in c]]
        mechon = len(set(junto[idx])) <= 9
        g = grupo(partes[ids[dist.argmin()] if mechon else np.bincount(ids).argmax()]['name'])
        if not mechon: lejos = max(lejos, float(np.median(dist)))
        if g+'_femur' not in ar.bones:
            for i in idx: peso(g, int(i), 1.)
            continue
        a, k, f = rodilla[g]; t = (k-a)/np.linalg.norm(k-a)+(f-k)/np.linalg.norm(f-k); t /= np.linalg.norm(t)
        X = np.repeat(V[idx[dist.argmin()]][None], len(idx), 0) if mechon else V[idx]
        w = np.clip(((X-k) @ t)/.16+.5, 0, 1); w = w*w*(3-2*w)
        for i, x in zip(idx, w): peso(g+'_femur', int(i), float(1-x)); peso(g+'_tibia', int(i), float(x))
    for h, L in P.items():
        vg = o.vertex_groups.new(name=h)
        for i, w in L: vg.add([i], w, 'REPLACE')
    print(o.name, n, {h: len(L) for h, L in P.items()})
    m = o.modifiers.new('esqueleto', 'ARMATURE'); m.object = ob; mw = o.matrix_world.copy(); o.parent = ob; o.matrix_world = mw
print('distancia mediana maxima a la parte original:', round(lejos, 4))
bpy.ops.export_scene.gltf(filepath=salida, export_format='GLB', export_animations=False, export_skins=True)
