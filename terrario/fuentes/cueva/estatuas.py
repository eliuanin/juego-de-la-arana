"""Las estatuas de piedra de los jefes, para la cueva de los portales: el mismo modelo de la pelea, quieto en una pose.
Uso: python estatuas.py juego [jefe ...]   (sin jefes, las hace todas)
Para sumar un jefe: una linea mas en JEFES y otro PortalJefe en terrarios/cueva.tscn. Si cambia el .glb de un jefe, volver a correrlo.
Mira a +Z, con el centro del pedestal en 0,0. Mismas herramientas y ejes que ../escorpion/modelos.py."""
import os, sys
JUEGO, CUALES = os.path.abspath(sys.argv[1]), sys.argv[2:]
SALIDA = JUEGO+'/terrarios/cueva'
sys.argv[1:] = [SALIDA, SALIDA]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
from modelos import *
from mathutils import Matrix

ALTO, ANCHO, LARGO = 6.6, 7.2, 8.4          # hasta donde puede llegar la figura, sin el pedestal
TRIANGULOS = 16000
# jefe: animacion, en que parte de ella se queda (0 a 1), lo que no va
JEFES = {
    'escorpion': ('amenaza', .5, ()),
    'sapo': ('golpe_tambor', .38, ()),
    'mantis': ('tijera', .45, ()),
}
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


def estatua(jefe):
    anima, parte, sin = JEFES[jefe]
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{JUEGO}/jefes/{jefe}/{jefe}.glb')
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); a = bpy.data.actions[anima]
    for t in arm.animation_data.nla_tracks: t.mute = True
    arm.animation_data.action = a; arm.animation_data.action_slot = a.slots[0]
    q = a.frame_range[0]+(a.frame_range[1]-a.frame_range[0])*parte; bpy.context.scene.frame_set(int(q), subframe=q % 1)
    arm.animation_data.action = None                                    # la pose queda; ahora se puede tocar
    if jefe == 'escorpion':
        for h, e in COLA.items(): arm.data.bones[h].inherit_scale = 'NONE'; arm.pose.bones[h].scale = e
    bpy.context.view_layer.update()
    partes = [(o, o.matrix_world.copy(), 'ojos' if o.name == 'ojos' else 'estatua') for o in bpy.data.objects
              if o.type == 'MESH' and any(x.type == 'ARMATURE' for x in o.modifiers) and o.name not in sin]
    if jefe == 'escorpion':
        lugar = arm.matrix_world@arm.pose.bones['cuerpo'].matrix; antes = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=f'{JUEGO}/jefes/escorpion/sombrero.glb')
        g = Matrix.Rotation(pi/2+.27, 4, 'X')@Matrix.Rotation(.17, 4, 'Z')@Matrix.Scale(.74, 4); g = Matrix.Translation((.04, .82, .50))@g
        for o in set(bpy.data.objects)-antes:
            if o.type == 'MESH' and o.name.startswith('sombrero'): partes.append((o, lugar@g@Matrix.Rotation(-pi/2, 4, 'X'), 'estatua'))
    mallas = [(a_godot(o, t), mat) for o, t, mat in partes]; total = sum(len(me.polygons) for me, _ in mallas)
    P = [(achicar(me, TRIANGULOS/total), mat) for me, mat in mallas]
    T = np.concatenate([V for (V, _), _ in P]); a, b = T.min(0), T.max(0); e = min(ALTO/(b[1]-a[1]), ANCHO/(b[0]-a[0]), LARGO/(b[2]-a[2]))
    print(jefe, 'mide', (b-a).round(2), 'escala', round(e, 2)); c = np.array([(a[0]+b[0])/2, a[1], (a[2]+b[2])/2])
    m = Malla(); piso = pedestal(m, max(2.75, min(3.3, e*max(b[0]-a[0], b[2]-a[2])*.46)))
    for (V, F), mat in P: m.sumar((V-c)*e+[0, piso-.04, 0], F, mat)
    for x in list(bpy.data.materials): bpy.data.materials.remove(x)      # si no, la estatua se lleva la pintura del jefe
    cuerpo = (T-c)*e+[0, piso, 0]
    m.guardar(f'{SALIDA}/estatua_{jefe}', [m.V[0], m.V[1], m.V[2], bulto(cuerpo, aprieta=90)])


for j in CUALES or JEFES: estatua(j)
