"""Junta las dos fases en un solo archivo de Blender, lado a lado y con el estilo cómic del juego, para verlas y editarlas.
Uso: python3 fases.py mantis.blend CARPETA [render]      (mantis.blend lo hace armar.py)
Deja mantis_fases.blend. Con "render" saca también una imagen de cada fase y una de las dos."""
import bpy, math, os, sys
from mathutils import Vector, Quaternion
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hoces as H
ENT, SAL = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]); os.makedirs(SAL, exist_ok=True)
SEPARA, CRECE = 13.0, 1.25
bpy.ops.wm.open_mainfile(filepath=ENT); S = bpy.context.scene; N = S.frame_end
lin = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)) + (1,)
arm1 = bpy.data.objects['mantis']; piezas = [o for o in S.objects if o.type == 'MESH']


def solo(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o

# ---------- materiales ----------
def nuevo(nombre):
    m = bpy.data.materials.new(nombre); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); return m, t, lambda n, **k: _nodo(t, n, k)
def _nodo(t, n, k):
    x = t.nodes.new('ShaderNode' + n)
    for a, b in k.items(): setattr(x, a, b)
    return x

def comic(nombre, imagen, tinte=None):
    """luz o sombra, sin degradé, como estilo/comic.gdshader (necesita EEVEE)"""
    m, t, n = nuevo(nombre); im = n('TexImage', image=imagen); em, ou = n('Emission'), n('OutputMaterial'); t.links.new(em.outputs[0], ou.inputs[0]); color = im.outputs[0]
    if tinte:
        mu = n('Mix', data_type='RGBA', blend_type='MULTIPLY'); mu.inputs[0].default_value = 1; mu.inputs[7].default_value = tinte; t.links.new(color, mu.inputs[6]); t.links.new(mu.outputs[2], em.inputs[0]); em.inputs[1].default_value = 1.6; return m
    d, a, r = n('BsdfDiffuse'), n('ShaderToRGB'), n('ValToRGB'); r.color_ramp.interpolation = 'CONSTANT'; r.color_ramp.elements[0].color = (.30, .31, .40, 1); r.color_ramp.elements[1].position = .22; r.color_ramp.elements[1].color = (1, 1, 1, 1)
    d.inputs[0].default_value = (1, 1, 1, 1); mu = n('Mix', data_type='RGBA', blend_type='MULTIPLY'); mu.inputs[0].default_value = 1
    t.links.new(d.outputs[0], a.inputs[0]); t.links.new(a.outputs[0], r.inputs[0]); t.links.new(color, mu.inputs[6]); t.links.new(r.outputs[0], mu.inputs[7]); t.links.new(mu.outputs[2], em.inputs[0]); return m

def liso(nombre, color, fuerza=1.):
    m, t, n = nuevo(nombre); e, o = n('Emission'), n('OutputMaterial'); e.inputs[0].default_value = color; e.inputs[1].default_value = fuerza; t.links.new(e.outputs[0], o.inputs[0]); m.use_backface_culling = True; m.use_backface_culling_shadow = True; return m

def fantasma():
    """violeta translúcido en tonos planos, con fuego que sube (como hoz_fantasma.gdshader)"""
    m, t, n = nuevo('fantasma'); L = t.links.new; geo, mp, ru, la, r = n('TexCoord'), n('Mapping'), n('TexNoise'), n('LayerWeight'), n('ValToRGB'); ru.inputs['Scale'].default_value = 1.3; ru.inputs['Detail'].default_value = 1.5
    L(geo.outputs['Object'], mp.inputs[0]); L(mp.outputs[0], ru.inputs[0]); mv = mp.inputs['Location']
    for f, z in ((0, 0), (N, -6)): mv.default_value = (0, 0, z); mv.keyframe_insert('default_value', frame=f)
    s1 = n('Math', operation='MULTIPLY_ADD'); s1.inputs[1].default_value = .35; L(la.outputs['Facing'], s1.inputs[0]); L(ru.outputs[0], s1.inputs[2])
    r.color_ramp.interpolation = 'CONSTANT'; e = r.color_ramp.elements; e[0].color = lin('33106B'); e[1].position = .56; e[1].color = lin('8A3FFC'); x = e.new(.80); x.color = lin('D8B4FF'); L(s1.outputs[0], r.inputs[0])
    em, tr, mi, ou = n('Emission'), n('BsdfTransparent'), n('MixShader'), n('OutputMaterial'); mi.inputs[0].default_value = .80; em.inputs[1].default_value = 1.3
    L(r.outputs[0], em.inputs[0]); L(tr.outputs[0], mi.inputs[1]); L(em.outputs[0], mi.inputs[2]); L(mi.outputs[0], ou.inputs[0]); m.surface_render_method = 'BLENDED'; m.use_transparency_overlap = False; return m

def halo():
    m, t, n = nuevo('resplandor'); em, tr, mi, ou = n('Emission'), n('BsdfTransparent'), n('MixShader'), n('OutputMaterial'); em.inputs[0].default_value = lin('6A2BE0'); em.inputs[1].default_value = 1.5; mi.inputs[0].default_value = .22
    t.links.new(tr.outputs[0], mi.inputs[1]); t.links.new(em.outputs[0], mi.inputs[2]); t.links.new(mi.outputs[0], ou.inputs[0]); m.surface_render_method = 'BLENDED'; m.use_transparency_overlap = False; m.use_backface_culling = True; return m

TINTA, BORDE_VIOLETA = liso('tinta', lin('0b080c')), liso('borde_fantasma', lin('D8B4FF'), 1.6)
def borde(o, mat, grosor, solo_borde=False):
    """contorno: la malla inflada y dada vuelta"""
    o.data.materials.append(mat); s = o.modifiers.new('contorno', 'SOLIDIFY'); s.thickness = grosor; s.offset = 1; s.use_flip_normals = True; s.use_rim = False; s.material_offset = len(o.data.materials) - 1; s.use_quality_normals = True

# ---------- fase 1 ----------
F1, F2 = [bpy.data.collections.new(n) for n in ('Fase 1', 'Fase 2')]
for c in (F1, F2): S.collection.children.link(c)
imagenes = {}
for o in [arm1] + piezas:
    for c in list(o.users_collection): c.objects.unlink(o)
    F1.objects.link(o)
for o in piezas:
    im = next(n.image for n in o.data.materials[0].node_tree.nodes if n.type == 'TEX_IMAGE'); nombre = o.data.materials[0].name; o.data.materials.clear(); o.data.materials.append(comic('comic_' + nombre, im)); imagenes[o] = (nombre, im)

# ---------- fase 2: copia sin brazos, ojos rojos, más grande, con las hoces en la espalda ----------
arm2 = arm1.copy(); arm2.data = arm1.data.copy(); arm2.name = 'mantis_fase2'; arm2.data.name = 'esqueleto_fase2'; arm2.animation_data_clear(); F2.objects.link(arm2)
for o in piezas:
    nombre, im = imagenes[o]
    if nombre == 'patas': continue
    c = o.copy(); c.name = nombre + '_fase2'; F2.objects.link(c); c.parent = arm2; c.modifiers['esqueleto'].object = arm2
    c.data = o.data.copy()
    if nombre == 'ojos': c.data.materials[0] = comic('ojos_rojos', im, (1., .012, .008, 1))
    borde(c, TINTA, .032 if nombre != 'ojos' else .02)
for o in piezas: borde(o, TINTA, .032 if imagenes[o][0] != 'ojos' else .02)
solo(arm2); bpy.ops.object.mode_set(mode='EDIT'); H.poner_huesos(arm2.data, 'pecho'); bpy.ops.object.mode_set(mode='OBJECT')
hoz = H.malla('hoces_fantasma'); S.collection.objects.unlink(hoz); F2.objects.link(hoz); hoz.data.materials.append(fantasma())
brillo = hoz.copy(); brillo.data = hoz.data.copy(); brillo.name = 'hoces_resplandor'; F2.objects.link(brillo); brillo.data.materials.clear(); brillo.data.materials.append(halo())
for o in (hoz, brillo): o.parent = arm2; o.modifiers.new('esqueleto', 'ARMATURE').object = arm2; o.visible_shadow = False
borde(hoz, BORDE_VIOLETA, .05)
d = brillo.modifiers.new('inflar', 'DISPLACE'); d.strength = .15; d.mid_level = 0
arm2.animation_data_create(); ac = bpy.data.actions.new('reposo_fase2'); ac.use_fake_user = True; arm2.animation_data.action = ac
for t in range(0, N + 1, 5):
    S.frame_set(t)
    for pb in arm1.pose.bones:
        q = arm2.pose.bones[pb.name]; q.rotation_mode = 'QUATERNION'; q.location = pb.location; q.rotation_quaternion = pb.rotation_quaternion
        if pb.name.startswith('coxa'):                                     # las mangas vacías cuelgan
            R = pb.bone.matrix_local.to_quaternion(); q.rotation_quaternion = q.rotation_quaternion @ (R.inverted() @ Quaternion((1, 0, 0), .75) @ R)
        q.keyframe_insert('rotation_quaternion', frame=t, group=pb.name)
        if pb.name == 'cadera': q.keyframe_insert('location', frame=t, group=pb.name)
    H.clavar(arm2, H.flotar(t, N), t)
arm1.location.x, arm2.location.x = -SEPARA / 2, SEPARA / 2; arm2.scale = (CRECE,) * 3
for a in (arm1, arm2): a.show_in_front = False; a.hide_render = True; a.data.display_type = 'STICK'

# ---------- escena ----------
E = bpy.data.collections.new('Escena'); S.collection.children.link(E)
me = bpy.data.meshes.new('piso'); me.from_pydata([(x, y, 0) for x, y in ((-60, -60), (60, -60), (60, 60), (-60, 60))], [], [(0, 1, 2, 3)]); piso = bpy.data.objects.new('piso', me); E.objects.link(piso)
m, t, n = nuevo('piso'); df, a, r, em, ou = n('BsdfDiffuse'), n('ShaderToRGB'), n('ValToRGB'), n('Emission'), n('OutputMaterial'); r.color_ramp.interpolation = 'CONSTANT'; r.color_ramp.elements[0].color = lin('26313f'); r.color_ramp.elements[1].position = .22; r.color_ramp.elements[1].color = lin('4a5a70')
for x, y in ((df, a), (a, r), (r, em), (em, ou)): t.links.new(x.outputs[0], y.inputs[0])
me.materials.append(m)
l = bpy.data.lights.new('luna', 'SUN'); l.energy = 3.1; l.angle = 0; sol = bpy.data.objects.new('luna', l); E.objects.link(sol); sol.rotation_euler = Vector((-.45, .62, -.85)).to_track_quat('-Z', 'Y').to_euler()
w = bpy.data.worlds.new('noche'); S.world = w; w.use_nodes = True; f = next(x for x in w.node_tree.nodes if x.type == 'BACKGROUND'); f.inputs[0].default_value = lin('2a2f45'); f.inputs[1].default_value = 1
def camara(nombre, desde, hacia, lente):
    c = bpy.data.cameras.new(nombre); c.lens = lente; c.clip_end = 300; o = bpy.data.objects.new(nombre, c); E.objects.link(o); o.location = desde; o.rotation_euler = (Vector(hacia) - Vector(desde)).to_track_quat('-Z', 'Y').to_euler(); return o
x = SEPARA / 2
CAM = [camara('camara_las_dos', (25, -36, 8.5), (1.2, 0, 7.2), 38), camara('camara_fase1', (-x + 12, -20, 6), (-x, 0, 4.6), 42), camara('camara_fase2', (x + 25, -23, 7), (x, 0, 8), 33)]
S.camera = CAM[0]; S.render.engine = 'BLENDER_EEVEE'; S.eevee.taa_render_samples = 16; S.render.resolution_x, S.render.resolution_y, S.render.resolution_percentage = 1920, 1080, 100; S.view_settings.view_transform = 'Standard'; S.frame_set(0)
for sc in bpy.data.screens:                                                 # que al abrirlo ya se vea con los colores
    for ar in sc.areas:
        for sp in ar.spaces:
            if sp.type == 'VIEW_3D': sp.shading.type = 'RENDERED'; sp.region_3d.view_perspective = 'CAMERA'; sp.clip_end = 500
for im in bpy.data.images:
    if im.has_data and not im.packed_file: im.pack()
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=SAL + '/mantis_fases.blend', compress=True)
print('pantallas', [(s.name, [a.type for a in s.areas]) for s in bpy.data.screens])
if 'render' in sys.argv:
    for c in CAM: S.camera = c; S.render.filepath = f'{SAL}/{c.name}.png'; bpy.ops.render.render(write_still=True)
