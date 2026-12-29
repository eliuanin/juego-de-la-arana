"""Arma a Kuroyama entero: mallas, texturas, esqueleto y animaciones.
Uso: python3 armar_kuroyama.py CARPETA      (pip install bpy numpy scipy scikit-image opencv-python-headless)
Deja kuroyama.glb y kuroyama.blend en CARPETA. En el .blend se ve con el borde de tinta; el .glb va sin tinta, porque la pone el juego."""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector, Quaternion
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import piezas_kuroyama as Z, pintura_kuroyama as pintura, movimientos_kuroyama as movimientos
from formas import juntar
SAL = sys.argv[1]; os.makedirs(SAL, exist_ok=True); TAM = 2048; ESC = Z.ESCALA
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.fps = 30

def solo(*os_):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in os_]; bpy.context.view_layer.objects.active = os_[0]
def objeto(nombre, p):
    me = bpy.data.meshes.new(nombre); me.from_pydata(p.v.tolist(), [], p.f); o = bpy.data.objects.new(nombre, me); S.collection.objects.link(o)
    if p.uv is not None: me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.array([q for c in p.uv for q in c], np.float32).ravel())
    if p.uv is None: me.attributes.new('datos', 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', p.datos.astype(np.float32).ravel())
    for h, w in p.w.items():
        g = o.vertex_groups.new(name=h); w = np.round(w, 2)
        for val in np.unique(w[w > .004]): g.add(np.nonzero(w == val)[0].tolist(), float(val), 'REPLACE')
    b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free()
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); return o

# ---------- mallas y texturas: la piel se hornea, lo que lleva puesto ya viene con su lugar en la textura ----------
cuerpo = objeto('piel', juntar(Z.piel())); solo(cuerpo); m = cuerpo.modifiers.new('m', 'DECIMATE'); m.ratio = .46; bpy.ops.object.modifier_apply(modifier='m')
puestos = {n: objeto(n, juntar(p)) for n, p in Z.puesto().items()}
solo(cuerpo); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.0012); bpy.ops.object.mode_set(mode='OBJECT')
me = cuerpo.data; me.uv_layers.active.name = 'UVMap'; k = len(me.vertices); co = np.empty(k * 3, np.float32); me.vertices.foreach_get('co', co); no = np.empty(k * 3, np.float32); me.vertices.foreach_get('normal', no)
for nom, x in (('lugar', co), ('hacia', no), ('usado', np.ones(k * 3, np.float32))): me.attributes.new(nom, 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', x)
S.render.engine = 'CYCLES'; S.cycles.samples = 1; hor = bpy.data.materials.new('hornear'); hor.use_nodes = True; nt = hor.node_tree; nt.nodes.clear()
at, em, ou, ti = [nt.nodes.new('ShaderNode' + x) for x in ('Attribute', 'Emission', 'OutputMaterial', 'TexImage')]; nt.links.new(at.outputs['Vector'], em.inputs[0]); nt.links.new(em.outputs[0], ou.inputs[0]); nt.nodes.active = ti; me.materials.append(hor); F = {}
for nom in ('datos', 'lugar', 'hacia', 'usado'):
    im = bpy.data.images.new('t', TAM, TAM, float_buffer=True); im.colorspace_settings.name = 'Non-Color'; ti.image = im; at.attribute_name = nom; solo(cuerpo); bpy.ops.object.bake(type='EMIT', margin=0)
    a = np.empty(TAM * TAM * 4, np.float32); im.pixels.foreach_get(a); F[nom] = a.reshape(TAM, TAM, 4)[..., :3]; bpy.data.images.remove(im)
def imagen(nom, T): im = bpy.data.images.new(nom, TAM, TAM); q = np.ones((TAM, TAM, 4), np.float32); q[..., :3] = T; im.pixels.foreach_set(q.ravel()); im.filepath_raw = f'/tmp/{nom}.png'; im.file_format = 'PNG'; im.save(); im.pack(); return im
IC, IP = imagen('piel', pintura.piel(F['datos'], F['lugar'], F['hacia'], F['usado'][..., 0] > .5)), imagen('puesto', pintura.puesto(TAM))
BRILLA = dict(cuerpo=.22, elitros=.18, ojos=.08, gunbai=.35)
def material(nom, im): m = bpy.data.materials.new(nom); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = BRILLA.get(nom, .8); i = t.nodes.new('ShaderNodeTexImage'); i.image = im; t.links.new(i.outputs[0], b.inputs['Base Color']); return m
NOM = list(dict.fromkeys(Z.MALLAS.values())); me.materials.clear(); [me.materials.append(material(n, IC)) for n in NOM]
parte = np.empty(k * 3, np.float32); me.attributes['datos'].data.foreach_get('vector', parte); parte = np.rint(parte[::3]).astype(int)
me.polygons.foreach_set('material_index', np.array([NOM.index(Z.MALLAS[parte[p.vertices[0]]]) for p in me.polygons], np.int32)); bpy.data.materials.remove(hor)
solo(cuerpo); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='MATERIAL'); bpy.ops.object.mode_set(mode='OBJECT')
for o in [o for o in S.objects if o.name.startswith('piel')]:
    m = o.data.materials[o.data.polygons[0].material_index]; o.name = o.data.name = m.name; o.data.materials.clear(); o.data.materials.append(m)
for n, o in puestos.items(): o.data.materials.append(material(n, IP))
MALLAS = [o for o in S.objects if o.type == 'MESH']

# ---------- esqueleto, ya en la medida del juego ----------
ad = bpy.data.armatures.new('esqueleto'); arm = bpy.data.objects.new('kuroyama', ad); S.collection.objects.link(arm); solo(arm); bpy.ops.object.mode_set(mode='EDIT')
for n, a, b, p in Z.huesos():
    e = ad.edit_bones.new(n); e.head, e.tail = Vector(a) * ESC, Vector(b) * ESC; d = e.tail - e.head; e.align_roll(Vector((0, 1, 0)) if abs(d.z) > .6 * d.length else Vector((0, 0, 1)))
    if p: e.parent = ad.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
for o in MALLAS:
    v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('co', v); o.data.vertices.foreach_set('co', v * ESC); o.data.update()
    for a in [a.name for a in o.data.attributes if a.name in ('datos', 'lugar', 'hacia', 'usado')]: o.data.attributes.remove(o.data.attributes[a])
    o.parent = arm; o.modifiers.new('esqueleto', 'ARMATURE').object = arm; solo(o); bpy.ops.object.vertex_group_limit_total(limit=4); bpy.ops.object.vertex_group_normalize_all(lock_active=False)

# ---------- más liviano: cuánto queda de cada malla. En el juego se dibuja, se le pone tinta y se le hace sombra, todo junto ----------
LIVIANO = dict(cuerpo=.52, elitros=.5, vientre=.5, soga=.38, faja=.5, pelos=.5, gunbai=.5, alas=.3, estela=.15, venas=.5)
for o in MALLAS:
    if o.name in LIVIANO: solo(o); m = o.modifiers.new('m', 'DECIMATE'); m.ratio = LIVIANO[o.name]; bpy.ops.object.modifier_move_to_index(modifier='m', index=0); bpy.ops.object.modifier_apply(modifier='m')

movimientos.armar(arm)
tri = 0
for o in MALLAS: o.data.calc_loop_triangles(); tri += len(o.data.loop_triangles); print(o.name, len(o.data.loop_triangles))
print('TRIÁNGULOS', tri, 'HUESOS', len(ad.bones)); S.frame_set(0)
bpy.ops.export_scene.gltf(filepath=SAL + '/kuroyama.glb', export_format='GLB', export_animation_mode='ACTIONS', export_image_format='JPEG', export_jpeg_quality=92, export_yup=True)

if os.environ.get('SOLO'): sys.exit()

# ---------- el .blend para mirarlo: tinta, luz, cámara y piso ----------
tin = bpy.data.materials.new('tinta'); tin.use_nodes = True; tin.use_backface_culling = True; t = tin.node_tree; t.nodes.clear(); e, g, tr, mx, ou = [t.nodes.new('ShaderNode' + x) for x in ('Emission', 'NewGeometry', 'BsdfTransparent', 'MixShader', 'OutputMaterial')]; e.inputs[0].default_value = (.004, .004, .010, 1)
lp, no, ma = [t.nodes.new('ShaderNode' + x) for x in ('LightPath', 'Math', 'Math')]; no.operation, ma.operation = 'SUBTRACT', 'MAXIMUM'; no.inputs[0].default_value = 1; tin.use_transparent_shadow = True       # la tinta no hace sombra
t.links.new(lp.outputs['Is Camera Ray'], no.inputs[1]); t.links.new(no.outputs[0], ma.inputs[0]); t.links.new(g.outputs['Backfacing'], ma.inputs[1]); t.links.new(ma.outputs[0], mx.inputs[0]); t.links.new(e.outputs[0], mx.inputs[1]); t.links.new(tr.outputs[0], mx.inputs[2]); t.links.new(mx.outputs[0], ou.inputs[0])
for o in MALLAS:
    if o.name == 'ojos': continue
    o.data.materials.append(tin); s = o.modifiers.new('tinta', 'SOLIDIFY'); s.thickness = .028; s.offset = 1; s.use_flip_normals = True; s.use_rim = False; s.material_offset = 1
for n in ('alas', 'venas', 'estela'): bpy.data.objects[n].hide_viewport = bpy.data.objects[n].hide_render = True          # las alas de la fase 2
bpy.data.objects['delantal'].hide_viewport = bpy.data.objects['delantal'].hide_render = True          # en la entrada: mostrar este y esconder los flecos
pi = bpy.data.meshes.new('piso'); pi.from_pydata([(-30, -30, 0), (30, -30, 0), (30, 30, 0), (-30, 30, 0)], [], [(0, 1, 2, 3)]); pm = bpy.data.materials.new('piso'); pm.use_nodes = True; pm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.42, .26, .11, 1); pi.materials.append(pm); S.collection.objects.link(bpy.data.objects.new('piso', pi))
l = bpy.data.lights.new('sol', 'SUN'); l.energy = 3.2; l.angle = .02; lo = bpy.data.objects.new('sol', l); lo.rotation_euler = (.8, 0, -.55); S.collection.objects.link(lo)
S.world = bpy.data.worlds.new('mundo'); S.world.use_nodes = True; S.world.node_tree.nodes['Background'].inputs[0].default_value = (.10, .13, .22, 1)
c = bpy.data.cameras.new('camara'); c.lens = 42; co = bpy.data.objects.new('camara', c); co.location = (6, -17, 6.2); co.rotation_euler = (Vector((-.2, 0, 4.7)) - co.location).to_track_quat('-Z', 'Y').to_euler(); S.collection.objects.link(co); S.camera = co
S.render.engine = 'BLENDER_EEVEE'; S.view_settings.view_transform = 'Standard'; S.render.resolution_x, S.render.resolution_y = 1400, 1400; solo(arm); arm.data.display_type = 'STICK'
for a in list(bpy.data.actions):                                                # los movimientos de la pelea pesan 35 MB: van solo en el .glb
    if a.name not in ('reposo', 'pisoton'): bpy.data.actions.remove(a)
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=SAL + '/kuroyama.blend', compress=True)
