"""Arma a Yamori entero: mallas, texturas, esqueleto y la animación de reposo.
Uso: python3 armar_gekko.py CARPETA      (pip install bpy numpy scipy scikit-image opencv-python-headless)
Deja gekko.glb, gekko.blend y las dos texturas en CARPETA."""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector, Quaternion, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import piezas_gekko as Z, pintura_gekko as pintura
from formas import juntar
SAL = sys.argv[1]; os.makedirs(SAL, exist_ok=True); TAM = 2048
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.fps = 30


def solo(*os_):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_: o.select_set(True)
    bpy.context.view_layer.objects.active = os_[0]

def objeto(nombre, p):
    me = bpy.data.meshes.new(nombre); me.from_pydata(p.v.tolist(), [], p.f); o = bpy.data.objects.new(nombre, me); S.collection.objects.link(o)
    if p.uv is not None:
        l = me.uv_layers.new(name='UVMap'); l.data.foreach_set('uv', np.array([q for c in p.uv for q in c], np.float32).ravel())
    if p.datos is not None: me.attributes.new('datos', 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', p.datos.astype(np.float32).ravel())
    for h, w in p.w.items():
        g = o.vertex_groups.new(name=h); w = np.round(w, 2)
        for val in np.unique(w[w > .004]): g.add(np.nonzero(w == val)[0].tolist(), float(val), 'REPLACE')
    b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free()   # hacia afuera: de esto depende el borde de tinta
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); return o

# ---------- mallas ----------
# piel, ojos y cola comparten una textura; la cola va aparte para poder soltarla, y los ojos para encenderlos
pc = Z.vertebras(juntar(Z.cuerpo() + [Z.cola()])); cuerpo = objeto('cuerpo', pc)
solo(cuerpo); m = cuerpo.modifiers.new('m', 'DECIMATE'); m.ratio = .5; bpy.ops.object.modifier_apply(modifier='m'); cuerpo.data.polygons.foreach_set('use_smooth', [True] * len(cuerpo.data.polygons))
papel, resto = Z.farol()
puestos = dict(armadura=Z.armadura() + Z.hombreras(), casco=Z.casco(), farol=resto, papel=[papel], soga_cola=Z.anillo(), cadena=Z.cadena())
puestos = {n: objeto(n, Z.vertebras(juntar(p))) for n, p in puestos.items()}

# ---------- texturas ----------
solo(cuerpo); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.0015); bpy.ops.object.mode_set(mode='OBJECT')
me = cuerpo.data; me.uv_layers.active.name = 'UVMap'; k = len(me.vertices)
co = np.empty(k * 3, np.float32); me.vertices.foreach_get('co', co); no = np.empty(k * 3, np.float32); me.vertices.foreach_get('normal', no)
for nom, x in (('lugar', co), ('hacia', no), ('usado', np.ones(k * 3, np.float32))): me.attributes.new(nom, 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', x)
S.render.engine = 'CYCLES'; S.cycles.samples = 1
hor = bpy.data.materials.new('hornear'); hor.use_nodes = True; nt = hor.node_tree; nt.nodes.clear()
at, em, ou, ti = [nt.nodes.new('ShaderNode' + x) for x in ('Attribute', 'Emission', 'OutputMaterial', 'TexImage')]; nt.links.new(at.outputs['Vector'], em.inputs[0]); nt.links.new(em.outputs[0], ou.inputs[0]); nt.nodes.active = ti
me.materials.append(hor); F = {}
for nom in ('datos', 'lugar', 'hacia', 'usado'):
    im = bpy.data.images.new('t', TAM, TAM, float_buffer=True); im.colorspace_settings.name = 'Non-Color'; ti.image = im; at.attribute_name = nom; solo(cuerpo); bpy.ops.object.bake(type='EMIT', margin=0)
    a = np.empty(TAM * TAM * 4, np.float32); im.pixels.foreach_get(a); F[nom] = a.reshape(TAM, TAM, 4)[..., :3]; bpy.data.images.remove(im)
def imagen(nom, T):
    im = bpy.data.images.new(nom, TAM, TAM); q = np.ones((TAM, TAM, 4), np.float32); q[..., :3] = T; im.pixels.foreach_set(q.ravel()); im.filepath_raw = f'{SAL}/{nom}.png'; im.file_format = 'PNG'; im.save(); im.pack(); return im
IC, IP = imagen('gekko_piel', pintura.piel(F['datos'], F['lugar'], F['hacia'], F['usado'][..., 0] > .5)), imagen('gekko_puesto', pintura.puesto(TAM))
def material(nom, im):
    m = bpy.data.materials.new(nom); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .85; i = t.nodes.new('ShaderNodeTexImage'); i.image = im; t.links.new(i.outputs[0], b.inputs['Base Color']); return m
me.materials.clear(); [me.materials.append(material(n, IC)) for n in ('cuerpo', 'ojos', 'cola')]
parte = np.empty(k * 3, np.float32); me.attributes['datos'].data.foreach_get('vector', parte); parte = np.rint(parte[::3]); par = np.array([parte[p.vertices[0]] for p in me.polygons])
me.polygons.foreach_set('material_index', np.select([par == Z.OJO, par == Z.COLA], [1, 2], 0).astype(np.int32)); bpy.data.materials.remove(hor)
solo(cuerpo); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='MATERIAL'); bpy.ops.object.mode_set(mode='OBJECT')
for o in list(S.objects):
    if o.name.startswith('cuerpo'): nom = [o.data.materials[o.data.polygons[0].material_index].name][0]; o.name = o.data.name = nom
for o in S.objects:
    if o.name in ('cuerpo', 'ojos', 'cola') and len(o.data.materials) > 1:
        m = bpy.data.materials[o.name]; o.data.materials.clear(); o.data.materials.append(m)
for n, o in puestos.items(): o.data.materials.append(material(n, IP))

for o in S.objects:                                                  # el tronco se alarga acá: la pintura ya está hecha
    v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('co', v); o.data.vertices.foreach_set('co', Z.estirar(v.reshape(-1, 3)).astype(np.float32).ravel()); o.data.update()

# ---------- esqueleto ----------
ad = bpy.data.armatures.new('esqueleto'); arm = bpy.data.objects.new('gekko', ad); S.collection.objects.link(arm); solo(arm); bpy.ops.object.mode_set(mode='EDIT'); PADRE = {}
for n, a, b, p in Z.huesos():
    a, b = Z.estirar(a), Z.estirar(b); e = ad.edit_bones.new(n); e.head, e.tail = a, b; d = Vector(b) - Vector(a); e.align_roll(Vector((0, 1, 0)) if abs(d.z) > .6 * d.length else Vector((0, 0, 1))); PADRE[n] = p
    if p: e.parent = ad.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
for o in [o for o in S.objects if o.type == 'MESH']:
    for a in [a.name for a in o.data.attributes if a.name in ('datos', 'lugar', 'hacia', 'usado')]: o.data.attributes.remove(o.data.attributes[a])
    o.parent = arm; o.modifiers.new('esqueleto', 'ARMATURE').object = arm; solo(o)
    bpy.ops.object.vertex_group_limit_total(limit=4); bpy.ops.object.vertex_group_normalize_all(lock_active=False)

# ---------- reposo: respira hondo, pasa el peso de una pata a la otra, mira para todos lados con sacudones cortos, y el farol se hamaca ----------
N = 180; arm.animation_data_create(); ac = bpy.data.actions.new('reposo'); ac.use_fake_user = True; arm.animation_data.action = ac
for pb in arm.pose.bones: pb.rotation_mode = 'QUATERNION'
eul = lambda x=0., y=0., z=0.: Quaternion((0, 0, 1), z) @ Quaternion((0, 1, 0), y) @ Quaternion((1, 0, 0), x)
def mira(t):
    """a dónde mira: se queda quieto y de golpe cambia, como un bicho"""
    M = [(0, .0, .0), (40, .42, -.02), (85, -.38, .06), (120, -.30, -.12), (150, 0, 0), (N, 0, 0)]
    for (a, g, c), (b, g2, c2) in zip(M, M[1:]):
        if a <= t <= b: s = np.clip((t - b + 7) / 7, 0, 1); s = s * s * (3 - 2 * s); return g + (g2 - g) * s, c + (c2 - c) * s
COLA = [.16, .42, .50, .46, .42, .36, .30]; LADO = [.05, .05, .06, .08, .10, .10, .08]
def pose(t):
    w = 2 * math.pi * t / N; s = math.sin; g, c = mira(t); r = .5 + .5 * s(3 * w)
    v = s(2 * w)
    q = {'cadera': eul(.02 + .015 * v, .05 * v, .10 + .07 * v), 'lomo': eul(-.05 - .035 * r, -.02 * v, -.10 - .07 * v), 'pecho': eul(-.10 - .05 * r, -.03 * v, -.12 - .05 * v + g * .15), 'cuello': eul(-.10 + .04 * r, 0, .02 + g * .35), 'cabeza': eul(.16 + c, .10 * g, .04 + g * .65), 'mandibula': eul(.03 * r), 'cola0': eul(.05, 0, .03), 'yelmo': eul(.02 * s(3 * w), .05 * g)}
    ac_ = q['cadera'] @ q['cola0']
    for i in range(Z.N_COLA): q[f'cola{i + 1}'] = eul(COLA[i] + .022 * s(w - .5 * i), 0, LADO[i] + .03 * s(w - .6 * i)); ac_ = ac_ @ q[f'cola{i + 1}']
    q['soga'] = ac_.inverted() @ eul(.10 * s(w - 1.2), .09 * s(w), 0); q['cuelga'] = eul(.05 * s(w - 1.9), .05 * s(w - .7), .25 * s(w))
    for l in 'LR': q['hombrera_' + l] = eul(0, .03 * s(3 * w - .6) * (1 if l == 'L' else -1), 0)
    return q
B = ad.bones; CAB = {b.name: b.head_local.copy() for b in B}
def clavar(q, baja, pies={}, dobla={}):
    """acomoda las patas para que las manos y los pies queden donde estaban"""
    G = {None: (Quaternion(), Vector())}
    def lugar(n, p): Q, T = G[n]; return Q @ p + T
    for b in B:
        n = b.name; p = PADRE[n]; Q, T = G[p]; k = q.get(n, Quaternion()); Q2 = Q @ k; T2 = Q @ CAB[n] + T - Q2 @ CAB[n] + (baja if n == 'cadera' else Vector()); G[n] = (Q2, T2)
        if n.split('_')[0] in ('brazo', 'muslo'):
            l = n[-1]; m, h = (f'antebrazo_{l}', f'mano_{l}') if n[0] == 'b' else (f'canilla_{l}', f'pie_{l}'); a, e, f = CAB[n], CAB[m], CAB[h]; A = lugar(p, a); la, lb = (e - a).length, (f - e).length; f = f + pies.get(h, Vector()); d = f - A; D = min(d.length, (la + lb) * .999); u = d.normalized()
            x = (la * la + D * D - lb * lb) / (2 * la * D); pol = e - A; pol = (pol - pol.dot(u) * u).normalized(); K = A + u * la * x + pol * la * math.sqrt(max(0, 1 - x * x)); q1 = (e - a).rotation_difference(K - A); q2 = (CAB[h] - e).rotation_difference(f - K)
            q[n], q[m], q[h] = Q.inverted() @ q1, q1.inverted() @ q2, q2.inverted() @ dobla.get(h, Quaternion()); G[n] = (q1, A - q1 @ a)
    return G
def bajos():
    """los puntos que podrían tocar el piso: de cada hueso del cuerpo y de la cola, los más bajos y los de adelante"""
    P = {}
    for o in S.objects:
        if o.name not in ('cuerpo', 'casco', 'armadura', 'cola'): continue
        g = {v.index: v.name for v in o.vertex_groups}
        for v in o.data.vertices:
            h, w = max(((g[x.group], x.weight) for x in v.groups), key=lambda x: x[1], default=('', 0))
            if h in TRONCO or h in LA_COLA: P.setdefault(h, []).append(v.co.copy())
    return {h: list({min(range(len(v)), key=lambda i: v[i].dot(Vector(d))): v[min(range(len(v)), key=lambda i: v[i].dot(Vector(d)))] for d in ((0, 0, 1), (.5, 0, 1), (-.5, 0, 1), (0, .6, 1), (0, -.6, 1), (0, 1.5, 1))}.values()) for h, v in P.items()}
TRONCO, LA_COLA = ('cadera', 'lomo', 'lomo2', 'pecho', 'pecho2', 'cuello', 'cuello2', 'cabeza', 'mandibula', 'yelmo'), tuple(f'cola{i}' for i in range(Z.N_COLA + 1)); BAJOS = bajos(); PISO = .05; hundido = [0., 0.]
def clave(t, q, baja, pies={}, dobla={}, piso=False):
    for n in Z.VERTEBRAS:                                            # las poses dicen cuánto dobla cada tramo: lo hacen entre las dos vértebras
        if n in q: q[n] = q[n + '2'] = Quaternion().slerp(q[n], .5)
    G = clavar(q, baja, pies, dobla)
    if piso:                                                         # lo que se mete en el piso: si es de adelante se endereza el lomo; si no, se levanta entero
        for _ in range(12):
            z, h, x = min((((G[h][0] @ p + G[h][1]).z, h, p) for h in TRONCO for p in BAJOS.get(h, [])), key=lambda k: k[0])
            hundido[0] = max(hundido[0], PISO - z)
            if z > PISO - .004: break
            largo = -(G[h][0] @ x + G[h][1] - G['lomo'][0] @ CAB['lomo'] - G['lomo'][1]).y
            if largo > .8: q['lomo'] = Quaternion((1, 0, 0), -(PISO - z) * .8 / largo) @ q['lomo']
            else: baja = baja + Vector((0, 0, PISO - z))
            G = clavar(q, baja, pies, dobla)
        hundido[1] = max(hundido[1], PISO - min((G[h][0] @ p + G[h][1]).z for h in LA_COLA for p in BAJOS.get(h, [])))
    pb = arm.pose.bones['cadera']; pb.location = B['cadera'].matrix_local.to_quaternion().inverted() @ baja; pb.keyframe_insert('location', frame=t, group='cadera')
    for n, k in q.items(): R = B[n].matrix_local.to_quaternion(); pb = arm.pose.bones[n]; pb.rotation_quaternion = R.inverted() @ k @ R; pb.keyframe_insert('rotation_quaternion', frame=t, group=n)
for t in range(0, N + 1, 3): clave(t, pose(t), Vector((.13 * math.sin(4 * math.pi * t / N), .05 * math.sin(4 * math.pi * t / N + 1), -.07 + .055 * math.sin(6 * math.pi * t / N))))

# ---------- dos poses quietas para mirar la fase 2: él al acecho, y la cola parada sola como una cobra ----------
def quieta(nombre, q, baja):
    a = bpy.data.actions.new(nombre); a.use_fake_user = True; arm.animation_data.action = a
    for t in (0, 10): clave(t, dict(q), baja)
quieta('acecho', {'cadera': eul(.04, 0, .20), 'lomo': eul(-.02, 0, -.22), 'pecho': eul(.02, 0, -.24), 'cuello': eul(-.42, 0, .12), 'cabeza': eul(-.50, .08, .16), 'mandibula': eul(.42), 'cola0': eul(.10, 0, .10)}, Vector((0, .15, -.22)))
su, ac_ = {'cadera': eul(), 'cola0': eul()}, Quaternion()
for i, (x, z) in enumerate([(-.02, .5), (.15, -.5), (.75, -.4), (.70, .1), (.35, .2), (.35, .1), (.45, .1)]): su[f'cola{i + 1}'] = eul(x, 0, z); ac_ = ac_ @ su[f'cola{i + 1}']
su['soga'] = ac_.inverted() @ eul(.14, .10, 0); quieta('cola_suelta', su, Vector())

# ---------- los movimientos del juego ----------
def accion(nombre, n, como, cada=2):
    """como(t) devuelve la pose, cuánto se mueve la cadera y cuánto se corre cada mano o pie de su lugar"""
    a = bpy.data.actions.new(nombre); a.use_fake_user = True; arm.animation_data.action = a
    hundido[:] = 0., 0.
    for t in sorted({*range(0, n, cada), n}): clave(t, *como(t), piso=nombre not in EN_EL_AIRE)
    print('piso', nombre, 'se metía:', 'cuerpo %.2f cola %.2f' % tuple(hundido))
EN_EL_AIRE = ('cuelga', 'aire', 'vuela', 'cae')
import types, movimientos_gekko
movimientos_gekko.armar(types.SimpleNamespace(eul=eul, accion=accion)); arm.animation_data.action = ac
S.frame_start, S.frame_end = 0, N; S.frame_set(0)

tri = 0
for o in S.objects:
    if o.type == 'MESH': o.data.calc_loop_triangles(); tri += len(o.data.loop_triangles); print(o.name, len(o.data.loop_triangles))
print('TRIÁNGULOS', tri, 'HUESOS', len(ad.bones))
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=SAL + '/gekko.blend', compress=True)
bpy.ops.export_scene.gltf(filepath=SAL + '/gekko.glb', export_format='GLB', export_animation_mode='ACTIONS', export_image_format='JPEG', export_jpeg_quality=92, export_yup=True)
