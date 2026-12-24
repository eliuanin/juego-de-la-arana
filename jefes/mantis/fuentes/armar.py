"""Arma la mantis entera: mallas, texturas, esqueleto y la animación de reposo.
Uso: python3 armar.py CARPETA      (pip install bpy numpy scipy scikit-image opencv-python-headless)
Deja mantis.glb, mantis.blend y las dos texturas en CARPETA."""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector, Quaternion
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import piezas as Z, pintura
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
    if p.datos is not None:
        me.attributes.new('datos', 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', p.datos.astype(np.float32).ravel())
    for h, w in p.w.items():
        g = o.vertex_groups.new(name=h); w = np.round(w, 3)
        for val in np.unique(w[w > .004]): g.add(np.nonzero(w == val)[0].tolist(), float(val), 'REPLACE')
    b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free()   # hacia afuera: de esto depende el borde de tinta
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); return o

# ---------- mallas ----------
organico = Z.cuerpo() + Z.cabeza() + Z.patas_de_andar(); caza = Z.patas_de_caza()
cuerpo = objeto('cuerpo', juntar(organico + caza)); n_cuerpo = sum(len(p.f) for p in organico)
falda, torso, mangas = Z.falda(), Z.torso(), Z.manga(); TELAS = [falda.P, torso.P, mangas[0].P]
kimono = objeto('kimono', juntar([falda, Z.falda(1), torso, *Z.cuellos(), *mangas, *Z.bufanda()]))
faja = objeto('faja', juntar(Z.faja() + Z.nudo()))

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
IC, IK = imagen('mantis_cuerpo', pintura.cuerpo(F['datos'], F['lugar'], F['hacia'], F['usado'][..., 0] > .5)), imagen('mantis_kimono', pintura.kimono(TELAS, TAM))
def material(nom, im):
    m = bpy.data.materials.new(nom); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .85; i = t.nodes.new('ShaderNodeTexImage'); i.image = im; t.links.new(i.outputs[0], b.inputs['Base Color']); return m
me.materials.clear(); me.materials.append(material('cuerpo', IC)); me.materials.append(material('patas', IC)); me.materials.append(material('ojos', IC))
es_ojo = np.rint(np.concatenate([p.datos[:, 0] for p in organico + caza])) == Z.OJO; ojo = np.array([es_ojo[p.vertices[0]] for p in me.polygons])      # los ojos, aparte: en la fase 2 se ponen rojos
me.polygons.foreach_set('material_index', np.where(ojo, 2, np.arange(len(me.polygons)) >= n_cuerpo).astype(np.int32)); bpy.data.materials.remove(hor)
solo(cuerpo); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='MATERIAL'); bpy.ops.object.mode_set(mode='OBJECT')
for o in list(S.objects):
    if o.name.startswith('cuerpo'): nom = [m.name for m in o.data.materials if m][0]; o.name = o.data.name = nom
kimono.data.materials.append(material('kimono', IK)); faja.data.materials.append(material('faja', IK))

# ---------- esqueleto ----------
ad = bpy.data.armatures.new('esqueleto'); arm = bpy.data.objects.new('mantis', ad); S.collection.objects.link(arm); solo(arm); bpy.ops.object.mode_set(mode='EDIT')
for n, a, b, p in Z.huesos():
    e = ad.edit_bones.new(n); e.head, e.tail = a, b; d = Vector(b) - Vector(a); e.align_roll(Vector((0, 1, 0)) if abs(d.z) > .6 * d.length else Vector((0, 0, 1)))
    if p: e.parent = ad.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
for o in [o for o in S.objects if o.type == 'MESH']:
    for a in [a.name for a in o.data.attributes if a.name in ('datos', 'lugar', 'hacia', 'usado')]: o.data.attributes.remove(o.data.attributes[a])
    o.parent = arm; o.modifiers.new('esqueleto', 'ARMATURE').object = arm; solo(o)
    bpy.ops.object.vertex_group_limit_total(limit=4); bpy.ops.object.vertex_group_normalize_all(lock_active=False)

# ---------- reposo: respira, se hamaca como una hoja, mueve las antenas; los pies no se mueven ----------
N = 150; AGACHA = -.70; arm.animation_data_create(); ac = bpy.data.actions.new('reposo'); ac.use_fake_user = True; arm.animation_data.action = ac
def giros(t):
    w = 2 * math.pi * t / N; s = math.sin; G = {'pecho': (.20 + .018 * s(w), .035 * s(w), 0), 'cuello': (-.06, -.02 * s(w), 0), 'cabeza': (.12 + .03 * s(w - .5), -.02 * s(w), .10 * s(w - .8)), 'abdomen_1': (.02 * s(2 * w), 0, 0), 'abdomen_2': (.03 * s(2 * w - .5), 0, 0)}
    for i in (1, 2, 3): G[f'cola{i}'] = (.018 * s(w - .5 * i), 0, .015 * s(w - .6 * i))
    for i in (1, 2, 3): G[f'bufanda{i}'] = (.07 * s(2 * w - .9 * i), 0, .06 * s(w - .8 * i))
    G['falda1'] = (.02 * s(w - .5), 0, 0); G['falda2'] = (.035 * s(w - 1), 0, 0)
    for l, k in (('L', 1), ('R', -1)):
        for i in (1, 2, 3): G[f'antena{i}_{l}'] = (.05 * s(2 * w - .6 * i + k), .05 * k * s(3 * w - .7 * i + k), 0)
        G['coxa_' + l] = (.025 * s(w - .3), 0, 0); G['femur_' + l] = (.03 * s(w - .7 + .3 * k), 0, 0); G['hoja_' + l] = (.05 * s(2 * w + k), 0, 0); G['mandibula_' + l] = (0, 0, .10 * k * max(0, s(3 * w)))
        G['manga1_' + l] = (.03 * s(w - .8), -.03 * s(w - .6), 0); G['manga2_' + l] = (.05 * s(w - 1.3), -.05 * s(w - 1.1), 0); G['punta1_' + l] = (.02 * s(w - .7), 0, 0); G['punta2_' + l] = (.03 * s(w - 1.2), 0, 0)
    return G
def agachar(t):
    """baja la cadera y dobla las cuatro patas de andar para que los pies queden donde estaban"""
    baja = Vector((0, -.12, AGACHA)); B = ad.bones; pb = arm.pose.bones['cadera']
    pb.location = B['cadera'].matrix_local.to_quaternion().inverted() @ baja; pb.keyframe_insert('location', frame=t, group='cadera')
    for k in 'MT':
        for l in 'LR':
            m, c, p = [B[f'{n}{k}_{l}'] for n in ('muslo', 'canilla', 'pie')]; a, b, f = m.head_local, c.head_local, p.head_local; A = a + baja
            la, lb = (b - a).length, (f - b).length; d = f - A; D = d.length; u = d / D; x = (la * la + D * D - lb * lb) / (2 * la * D); pol = b - A; pol = (pol - pol.dot(u) * u).normalized(); K = A + u * la * x + pol * la * math.sqrt(max(0, 1 - x * x))
            q1, q2 = (b - a).rotation_difference(K - A), (f - b).rotation_difference(f - K)
            for h, q in ((m, q1), (c, q1.inverted() @ q2), (p, q2.inverted())):
                R = h.matrix_local.to_quaternion(); pb = arm.pose.bones[h.name]; pb.rotation_quaternion = R.inverted() @ q @ R; pb.keyframe_insert('rotation_quaternion', frame=t, group=h.name)
for pb in arm.pose.bones: pb.rotation_mode = 'QUATERNION'
for t in range(0, N + 1, 5):
    agachar(t)
    for n, g in giros(t).items():
        R = ad.bones[n].matrix_local.to_quaternion(); q = Quaternion((0, 0, 1), g[2]) @ Quaternion((0, 1, 0), g[1]) @ Quaternion((1, 0, 0), g[0]); pb = arm.pose.bones[n]; pb.rotation_quaternion = R.inverted() @ q @ R; pb.keyframe_insert('rotation_quaternion', frame=t, group=n)
S.frame_start, S.frame_end = 0, N; S.frame_set(0)

tri = 0
for o in S.objects:
    if o.type == 'MESH': o.data.calc_loop_triangles(); tri += len(o.data.loop_triangles); print(o.name, len(o.data.loop_triangles))
print('TRIÁNGULOS', tri, 'HUESOS', len(ad.bones))
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=SAL + '/mantis.blend', compress=True)
bpy.ops.export_scene.gltf(filepath=SAL + '/mantis.glb', export_format='GLB', export_animation_mode='ACTIONS', export_image_format='JPEG', export_jpeg_quality=92, export_yup=True)
