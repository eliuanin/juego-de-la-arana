"""Arma a Kiyohime (las dos fases) y su campana: mallas, texturas y esqueleto.
Uso: python3 armar_kiyohime.py CARPETA      (pip install bpy numpy scipy pillow)
Deja kiyohime.glb, campana.glb y kiyohime.blend en CARPETA. No trae animaciones: el cuerpo lo mueve el juego."""
import bpy, os, sys
import numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import piezas_kiyohime as Z, pintura_kiyohime as pintura
SAL = sys.argv[1]; os.makedirs(SAL, exist_ok=True); bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene
a_blender = lambda v: np.stack([v[..., 0], -v[..., 2], v[..., 1]], -1)


def imagen(nom, T):
    al, an = T.shape[:2]; im = bpy.data.images.new(nom, an, al); q = np.ones((al, an, 4), np.float32); q[..., :3] = T[::-1] / 255; im.pixels.foreach_set(q.ravel()); im.filepath_raw = f'/tmp/{nom}.png'; im.file_format = 'PNG'; im.save(); im.pack(); return im
def material(nom, im):
    m = bpy.data.materials.new(nom); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .85; i = t.nodes.new('ShaderNodeTexImage'); i.image = im; t.links.new(i.outputs[0], b.inputs['Base Color']); return m
def objeto(nombre, partes, mat):
    p = Z.juntar(partes); a, b, c = (p.v[p.f[:, i]] for i in range(3)); f = p.f[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-9]      # sin triángulos aplastados
    me = bpy.data.meshes.new(nombre); me.from_pydata(a_blender(p.v).tolist(), [], f.tolist()); o = bpy.data.objects.new(nombre, me); S.collection.objects.link(o)
    me.uv_layers.new(name='UVMap').data.foreach_set('uv', p.uv[f.ravel()].astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', [True] * len(f)); me.materials.append(mat)
    if 'x' not in p.w:
        W = np.stack(list(p.w.values()), 1); W[W < .01] = 0; W /= W.sum(1, keepdims=True); assert (W > 0).sum(1).max() <= 4, nombre
        for h, w in zip(p.w, W.T):
            if not w.any(): continue
            g = o.vertex_groups.new(name=h); w = np.round(w, 3)
            for val in np.unique(w[w > 0]): g.add(np.nonzero(w == val)[0].tolist(), float(val), 'REPLACE')
    return o

mat = {n: material(n, imagen('piel_' + n, getattr(pintura, n)())) for n in ('cuerpo', 'cabeza', 'ojo', 'tela', 'piezas', 'capucha')}
M = [objeto('cuerpo', [Z.cuerpo()], mat['cuerpo']), objeto('cara', Z.cabeza(), mat['cabeza']), objeto('boca', Z.boca(), mat['piezas']), objeto('ojos', Z.ojos(), mat['ojo']), objeto('antifaz', Z.mascara(), mat['piezas']), objeto('cordon', Z.cordones(), mat['piezas']), objeto('cordon_obi', Z.cordones_faja(), mat['piezas']), objeto('obi', [Z.faja()], mat['tela']), objeto('lazo', Z.mono(), mat['tela']), objeto('puntas', Z.puntas(), mat['tela'])]
cap, abierta = Z.capucha(); o = objeto('capucha', [cap], mat['capucha']); M.append(o); o.shape_key_add(name='cerrada'); o.shape_key_add(name='abierta').data.foreach_set('co', a_blender(abierta).astype(np.float32).ravel())
ad = bpy.data.armatures.new('esqueleto'); arm = bpy.data.objects.new('kiyohime', ad); S.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
for n, a, b, p in Z.huesos():
    e = ad.edit_bones.new(n); e.head, e.tail = a_blender(a), a_blender(b); d = e.tail - e.head; e.align_roll(Vector((0, 1, 0)) if abs(d.z) > .6 * d.length else Vector((0, 0, 1)))
    if p: e.parent = ad.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
for o in M: o.parent = arm; o.modifiers.new('esqueleto', 'ARMATURE').object = arm
def exportar(archivo, objetos):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objetos]
    bpy.ops.export_scene.gltf(filepath=f'{SAL}/{archivo}', export_format='GLB', use_selection=True, export_animations=False, export_morph_normal=True, export_image_format='JPEG', export_jpeg_quality=90, export_yup=True)
exportar('kiyohime.glb', M + [arm]); cam = objeto('campana', Z.campana_templo(), material('bronce', imagen('bronce', pintura.bronce()))); luz = objeto('lumbre', Z.lumbre(), material('lumbre', imagen('lumbre', pintura.lumbre()))); exportar('campana.glb', [cam, luz])
for o in M + [cam, luz]: print(o.name, len(o.data.polygons))
print('TRIÁNGULOS', sum(len(o.data.polygons) for o in M), 'HUESOS', len(ad.bones)); cam.location.x = luz.location.x = 8
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=SAL + '/kiyohime.blend', compress=True)
