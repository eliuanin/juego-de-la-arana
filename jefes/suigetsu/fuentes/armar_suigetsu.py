"""Arma a los dos peces de Suigetsu: mallas, texturas, esqueleto y movimientos.
Uso: python3 armar_suigetsu.py CARPETA [getsu|sui]      (pip install bpy numpy scipy scikit-image pillow)
Deja getsu.glb, sui.glb y suigetsu.blend en CARPETA (unos 20 segundos). En el .blend están los dos, cada uno de su lado del agua y con el borde de tinta;
los .glb van sin tinta, porque la pone el juego."""
import bpy, math, os, sys
import numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import piezas_suigetsu as Z, pintura_suigetsu as pintura, movimientos_suigetsu as movimientos
SAL = os.path.abspath(sys.argv[1]); os.makedirs(SAL, exist_ok=True); CUAL = sys.argv[2:] or ['getsu', 'sui']
BRILLA = dict(cuerpo=.25, agallas=.25, ojos=.08, adorno=.3)


def imagen(nom, T): h, w = T.shape[:2]; im = bpy.data.images.new(nom, w, h); q = np.ones((h, w, 4), np.float32); q[..., :3] = T / 255; im.pixels.foreach_set(q.ravel()); im.filepath_raw = f'/tmp/{nom}.png'; im.file_format = 'PNG'; im.save(); im.pack(); return im
def material(nom, im, brilla): m = bpy.data.materials.new(nom); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = brilla; i = t.nodes.new('ShaderNodeTexImage'); i.image = im; t.links.new(i.outputs[0], b.inputs['Base Color']); return m
def solo(*os_): bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in os_]; bpy.context.view_layer.objects.active = os_[0]


def armar(C):
    S = bpy.context.scene; pez = C['nombre']; P = Z.Pez(C); mallas, huesos, ejes = P.listo()
    ims = {'piel': imagen(pez + '_piel', pintura.piel(pez))}; T = np.zeros((pintura.TAM, pintura.TAM, 3)); al = pintura.TAM // Z.TIRAS
    for k, (r, o) in enumerate(P.T_): y = round(k * pintura.TAM / Z.TIRAS); t = pintura.tira(pez, k, r, Z.TIRAS, o); T[y:y + len(t)] = t; T[y + len(t):y + len(t) + 2] = t[-1:]
    ims['aletas'] = imagen(pez + '_aletas', T)
    if 'abanico' in mallas: ims['abanico'] = imagen(pez + '_abanico', pintura.abanico(Z.PLIEGUES))
    ad = bpy.data.armatures.new(pez); arm = bpy.data.objects.new(pez, ad); S.collection.objects.link(arm); solo(arm); bpy.ops.object.mode_set(mode='EDIT')
    for n, a, b, p in huesos:
        e = ad.edit_bones.new(n); e.head, e.tail = a, b; d = e.tail - e.head; e.align_roll(Vector((0, 1, 0)) if abs(d.z) > .6 * d.length else Vector((0, 0, 1)))
        if p: e.parent = ad.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT'); obs = []; tri = 0
    for n, p in mallas.items():
        me = bpy.data.meshes.new(f'{n}'); me.from_pydata(p.v.tolist(), [], p.f); o = bpy.data.objects.new(n, me); S.collection.objects.link(o); me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.array([q for c in p.uv for q in c], np.float32).ravel())
        for h, w in p.w.items():
            g = o.vertex_groups.new(name=h); w = np.round(w, 2)
            for val in np.unique(w[w > .004]): g.add(np.nonzero(w == val)[0].tolist(), float(val), 'REPLACE')
        solo(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0002) if n != 'abanico' else None; bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.materials.append(material(f'{pez}_{n}', ims.get(n, ims['piel']), BRILLA.get(n, .85)))
        o.parent = arm; o.modifiers.new('esqueleto', 'ARMATURE').object = arm; solo(o); bpy.ops.object.vertex_group_limit_total(limit=4); bpy.ops.object.vertex_group_normalize_all(lock_active=False); me.calc_loop_triangles(); tri += len(me.loop_triangles); obs.append(o)
    cad = {}
    for n in ejes:
        c = movimientos.CADENA.match(n)
        if c: cad[c[1]] = max(cad.get(c[1], 0), int(c[2]))
    movimientos.armar(arm, pez, ejes, cad); print(pez, 'TRIÁNGULOS', tri, 'HUESOS', len(ad.bones)); S.frame_set(0)
    return arm, obs


def nueva(): bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.fps = movimientos.FPS; return S
for c in (Z.GETSU, Z.SUI):
    if c['nombre'] not in CUAL: continue
    nueva(); armar(c)
    bpy.ops.export_scene.gltf(filepath=f'{SAL}/{c["nombre"]}.glb', export_format='GLB', export_animation_mode='NLA_TRACKS', export_image_format='JPEG', export_jpeg_quality=92, export_yup=True)
if len(CUAL) < 2: sys.exit()

# ---------- el .blend para mirarlos: Getsu arriba, Sui abajo como si fuera su reflejo, con tinta, luz, cámara y agua ----------
S = nueva(); tin = bpy.data.materials.new('tinta'); tin.use_nodes = True; tin.use_backface_culling = True; t = tin.node_tree; t.nodes.clear(); e, g, tr, mx, ou = [t.nodes.new('ShaderNode' + x) for x in ('Emission', 'NewGeometry', 'BsdfTransparent', 'MixShader', 'OutputMaterial')]; e.inputs[0].default_value = (.004, .004, .010, 1)
lp, no, ma = [t.nodes.new('ShaderNode' + x) for x in ('LightPath', 'Math', 'Math')]; no.operation, ma.operation = 'SUBTRACT', 'MAXIMUM'; no.inputs[0].default_value = 1       # la tinta no hace sombra
t.links.new(lp.outputs['Is Camera Ray'], no.inputs[1]); t.links.new(no.outputs[0], ma.inputs[0]); t.links.new(g.outputs['Backfacing'], ma.inputs[1]); t.links.new(ma.outputs[0], mx.inputs[0]); t.links.new(e.outputs[0], mx.inputs[1]); t.links.new(tr.outputs[0], mx.inputs[2]); t.links.new(mx.outputs[0], ou.inputs[0]); tin.use_transparent_shadow = True
for c in (Z.GETSU, Z.SUI):
    arm, obs = armar(c); arm.data.display_type = 'STICK'; arm.show_in_front = True; arm.hide_render = True
    for o in obs:
        if o.name.startswith('ojos'): continue
        o.data.materials.append(tin); s = o.modifiers.new('tinta', 'SOLIDIFY'); s.thickness = .035; s.offset = 1; s.use_flip_normals = True; s.use_rim = False; s.material_offset = 1
    if c is Z.SUI: arm.rotation_euler = (0, math.pi, 0)          # cabeza abajo, del otro lado del agua
for a in bpy.data.armatures: a.pose_position = 'POSE'
me = bpy.data.meshes.new('agua'); me.from_pydata([(-40, -40, 0), (40, -40, 0), (40, 40, 0), (-40, 40, 0)], [], [(0, 1, 2, 3)]); m = bpy.data.materials.new('agua'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.008, .022, .069, 1); b.inputs['Alpha'].default_value = .35; m.surface_render_method = 'BLENDED'; me.materials.append(m); ag = bpy.data.objects.new('agua', me); ag.visible_shadow = False; S.collection.objects.link(ag)
for n, gi, en in (('luna', (.7, 0, .75), 3.6), ('luna_de_abajo', (math.pi - .7, 0, .75), 2.6)): l = bpy.data.lights.new(n, 'SUN'); l.energy = en; l.angle = .02; lo = bpy.data.objects.new(n, l); lo.rotation_euler = gi; S.collection.objects.link(lo)
S.world = bpy.data.worlds.new('noche'); S.world.use_nodes = True; S.world.node_tree.nodes['Background'].inputs[0].default_value = (.10, .13, .22, 1)
c = bpy.data.cameras.new('camara'); c.lens = 36; co = bpy.data.objects.new('camara', c); co.location = (26, -34, 9); co.rotation_euler = (Vector((0, 2, 1.5)) - co.location).to_track_quat('-Z', 'Y').to_euler(); S.collection.objects.link(co); S.camera = co
S.render.engine = 'BLENDER_EEVEE'; S.view_settings.view_transform = 'Standard'; S.render.resolution_x, S.render.resolution_y = 1600, 1400; S.frame_start, S.frame_end = 0, 120
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=SAL + '/suigetsu.blend', compress=True)
