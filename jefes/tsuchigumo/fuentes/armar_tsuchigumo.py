"""Arma a la tsuchigumo entera: mallas, textura, esqueleto y animaciones.
Uso: python3 armar_tsuchigumo.py CARPETA      (pip install bpy numpy pillow)
Deja tsuchigumo.glb y tsuchigumo.blend en CARPETA. En el .blend se ve con el borde de tinta; el .glb va sin tinta, porque la pone el juego."""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import piezas_tsuchigumo as Z, pintura_tsuchigumo as pintura, movimientos_tsuchigumo as movimientos
SAL = sys.argv[1]; os.makedirs(SAL, exist_ok=True); ESC = Z.ESCALA
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.fps = 30

def solo(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
def material(nom, im, rugoso=.8):
    m = bpy.data.materials.new(nom); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rugoso
    i = t.nodes.new('ShaderNodeTexImage'); i.image = im; t.links.new(i.outputs[0], b.inputs['Base Color']); return m
IM = bpy.data.images.load(pintura.textura(os.path.join('/tmp', 'tsuchigumo_pintura.png'))); IM.pack()
def objeto(nombre, piezas, rugoso=.8):
    v, f, uv, w, base = [], [], [], {}, 0
    for p in piezas:
        v.append(p.v * ESC); f += [tuple(i + base for i in c) for c in p.f]; uv += [q for c in p.uv for q in c]
        for h, x in p.w.items(): w.setdefault(h, []).extend(range(base, base + len(p.v)))
        base += len(p.v)
    me = bpy.data.meshes.new(nombre); me.from_pydata(np.vstack(v).tolist(), [], f); o = bpy.data.objects.new(nombre, me); S.collection.objects.link(o)
    me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.array(uv, np.float32).ravel())
    for h, idx in w.items(): o.vertex_groups.new(name=h).add(idx, 1.0, 'REPLACE')
    b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free()
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.materials.append(material(nombre, IM, rugoso)); return o

C, PELO = Z.cuerpo()
objeto('cuerpo', C); objeto('pelos', PELO); objeto('katana', Z.katana(), .35)
for n, negra in (('blanca', False), ('negra', True)):
    base, pint, ojos = Z.mascara(negra); objeto('mascara_' + n, base, .45); objeto('ojos_' + n, pint + ojos, .4)
MALLAS = [o for o in S.objects if o.type == 'MESH']

ad = bpy.data.armatures.new('esqueleto'); arm = bpy.data.objects.new('tsuchigumo', ad); S.collection.objects.link(arm); solo(arm); bpy.ops.object.mode_set(mode='EDIT')
for n, a, b, p in Z.huesos():
    e = ad.edit_bones.new(n); e.head, e.tail = Vector(a) * ESC, Vector(b) * ESC; d = e.tail - e.head; e.align_roll(Vector((0, 1, 0)) if abs(d.z) > .6 * d.length else Vector((0, 0, 1)))
    if p: e.parent = ad.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
for o in MALLAS: o.parent = arm; o.modifiers.new('esqueleto', 'ARMATURE').object = arm

movimientos.armar(arm)
tri = 0
for o in MALLAS: o.data.calc_loop_triangles(); tri += len(o.data.loop_triangles); print(o.name, len(o.data.loop_triangles))
print('TRIÁNGULOS', tri, 'HUESOS', len(ad.bones)); S.frame_set(0)
bpy.ops.export_scene.gltf(filepath=SAL + '/tsuchigumo.glb', export_format='GLB', export_animation_mode='ACTIONS', export_image_format='JPEG', export_jpeg_quality=95, export_yup=True)

# ---------- el .blend para mirarlo: tinta, luz, cámara y piso ----------
tin = bpy.data.materials.new('tinta'); tin.use_nodes = True; tin.use_backface_culling = True; t = tin.node_tree; t.nodes.clear(); e, g, tr, mx, ou = [t.nodes.new('ShaderNode' + x) for x in ('Emission', 'NewGeometry', 'BsdfTransparent', 'MixShader', 'OutputMaterial')]; e.inputs[0].default_value = (.004, .004, .010, 1)
lp, no, ma = [t.nodes.new('ShaderNode' + x) for x in ('LightPath', 'Math', 'Math')]; no.operation, ma.operation = 'SUBTRACT', 'MAXIMUM'; no.inputs[0].default_value = 1; tin.use_transparent_shadow = True
t.links.new(lp.outputs['Is Camera Ray'], no.inputs[1]); t.links.new(no.outputs[0], ma.inputs[0]); t.links.new(g.outputs['Backfacing'], ma.inputs[1]); t.links.new(ma.outputs[0], mx.inputs[0]); t.links.new(e.outputs[0], mx.inputs[1]); t.links.new(tr.outputs[0], mx.inputs[2]); t.links.new(mx.outputs[0], ou.inputs[0])
for o in MALLAS:
    if o.name.startswith(('ojos', 'pelos')): continue
    o.data.materials.append(tin); s = o.modifiers.new('tinta', 'SOLIDIFY'); s.thickness = .03; s.offset = 1; s.use_flip_normals = True; s.use_rim = False; s.material_offset = 1
for n in ('mascara_negra', 'ojos_negra'): bpy.data.objects[n].hide_viewport = bpy.data.objects[n].hide_render = True          # la máscara de la fase 2
pi = bpy.data.meshes.new('piso'); pi.from_pydata([(-40, -40, 0), (40, -40, 0), (40, 40, 0), (-40, 40, 0)], [], [(0, 1, 2, 3)]); pm = bpy.data.materials.new('piso'); pm.use_nodes = True; pm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.22, .22, .24, 1); pi.materials.append(pm); S.collection.objects.link(bpy.data.objects.new('piso', pi))
l = bpy.data.lights.new('sol', 'SUN'); l.energy = 3.2; l.angle = .02; lo = bpy.data.objects.new('sol', l); lo.rotation_euler = (.8, 0, -.55); S.collection.objects.link(lo)
S.world = bpy.data.worlds.new('mundo'); S.world.use_nodes = True; S.world.node_tree.nodes['Background'].inputs[0].default_value = (.16, .18, .26, 1)
c = bpy.data.cameras.new('camara'); c.lens = 45; co = bpy.data.objects.new('camara', c); co.location = (14, -24, 11); co.rotation_euler = (Vector((0, 1, 5)) - co.location).to_track_quat('-Z', 'Y').to_euler(); S.collection.objects.link(co); S.camera = co
S.render.engine = 'BLENDER_EEVEE'; S.view_settings.view_transform = 'Standard'; S.render.resolution_x, S.render.resolution_y = 1400, 1400; solo(arm); arm.data.display_type = 'STICK'
arm.animation_data.action = bpy.data.actions['reposo']
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=SAL + '/tsuchigumo.blend', compress=True)
