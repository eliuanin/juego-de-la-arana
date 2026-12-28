"""Lo que comparten los cuartos horneados (el dormitorio y el estudio de la serpiente): las mallas, los materiales y
el horno. Ejes de Godot (Y arriba); Blender se entera recien al crear cada objeto."""
import bpy, bmesh, sys, os, numpy as np
from math import pi, sin, cos, radians
from mathutils import Vector
RAPIDO = '--rapido' in sys.argv
rng = np.random.default_rng(5)
B = lambda p: (p[0], -p[2], p[1])
IMGS = {}
escena = None


def empezar(pinturas):
    """escena vacia y las pinturas ({nombre: imagen de PIL}) cargadas en Blender"""
    global escena
    bpy.ops.wm.read_factory_settings(use_empty=True); escena = bpy.context.scene
    for n, im in pinturas.items():
        i = bpy.data.images.new(n, *im.size); a = np.asarray(im.convert('RGBA'), 'f4')[::-1]/255; i.pixels.foreach_set(a.ravel()); i.pack(); IMGS[n] = i
    return escena


lin = lambda c: tuple(((int(c[i:i+2], 16)/255+.055)/1.055)**2.4 if int(c[i:i+2], 16) > 10 else int(c[i:i+2], 16)/255/12.92 for i in (1, 3, 5))


def material(n):
    """'madera' = pintura; '#aabbcc' = color plano; con '*3' al final, ademas alumbra con esa fuerza"""
    if n in bpy.data.materials: return bpy.data.materials[n]
    base, _, f = n.partition('*'); m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 1; b.inputs['Specular IOR Level'].default_value = 0
    if base[0] == '#': b.inputs['Base Color'].default_value = b.inputs['Emission Color'].default_value = (*lin(base), 1)
    else:
        q = t.nodes.new('ShaderNodeTexImage'); q.image = IMGS[base]; u = t.nodes.new('ShaderNodeUVMap'); u.uv_map = 'pintura'
        t.links.new(u.outputs[0], q.inputs[0]); t.links.new(q.outputs[0], b.inputs['Base Color']); t.links.new(q.outputs[0], b.inputs['Emission Color'])
    b.inputs['Emission Strength'].default_value = float(f or 0)
    return m


class Malla:
    def __init__(s, nombre): s.nombre, s.V, s.F, s.UV, s.M, s.mats, s.n = nombre, [], [], [], [], [], 0
    def sumar(s, V, F, mat, UV=None, giro=None):
        V = np.asarray(V, float)
        if giro:                                              # (centro, grados alrededor de Y)
            c, a = np.array(giro[0], float), radians(giro[1]); d = V-c; V = c+np.c_[d[:, 0]*cos(a)+d[:, 2]*sin(a), d[:, 1], -d[:, 0]*sin(a)+d[:, 2]*cos(a)]
        if mat not in s.mats: s.mats.append(mat)
        s.V.append(V); s.F += [tuple(int(i)+s.n for i in f) for f in F]; s.n += len(V)
        s.UV += UV if UV is not None else [(.5, .5)]*sum(len(f) for f in F); s.M += [s.mats.index(mat)]*len(F)
    def caja(s, a, b, mat, sin='', bis=.25, esc=40., giro=None):
        """caja con canto; 'sin' nombra las caras que nunca se ven: x X y Y z Z (mayuscula = lado positivo)"""
        a, b = np.minimum(a, b).astype(float), np.maximum(a, b).astype(float); L = int(np.argmax(b-a)); off = rng.random(2)
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts: v.co = Vector((a+b)/2+np.array(v.co)*(b-a))
        if bis: bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bis, (b-a).min()*.3), segments=1, affect='EDGES')
        bm.verts.index_update(); bm.normal_update(); F, UV = [], []; V = [tuple(v.co) for v in bm.verts]
        for f in bm.faces:
            e = int(np.argmax(np.abs(f.normal))); k = 'xyz'[e]
            if abs(f.normal[e]) > .99 and (k.upper() if f.normal[e] > 0 else k) in sin: continue
            lg = L if e != L else (L+1) % 3; tr = 3-e-lg; F.append([v.index for v in f.verts])
            UV += [(v.co[lg]/esc+off[0], v.co[tr]/(esc*.5)+off[1]) for v in f.verts]
        bm.free(); s.sumar(V, F, mat, UV, giro)
    def plano(s, c, u, v, mat, giro=None):
        """cuadro: centro, medio ancho hacia la derecha del que mira y medio alto hacia arriba"""
        c, u, v = (np.array(k, float) for k in (c, u, v)); s.sumar([c-u-v, c+u-v, c+u+v, c-u+v], [(0, 1, 2, 3)], mat, [(0, 0), (1, 0), (1, 1), (0, 1)], giro)
    def tubo(s, C, R, mat, lados=8, cerrar=True, giro=None, uv=(20., 1.)):
        C = np.asarray(C, float); R = np.broadcast_to(R, len(C)); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
        arr = np.array([0, 1., 0]) if abs(T[0][1]) < .9 else np.array([0, 0, 1.]); V, F, UV = [], [], []
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
        for c, t, r in zip(C, T, R):
            b = np.cross(t, arr); b /= np.linalg.norm(b); n = np.cross(b, t); arr = n
            V += [c+(b*cos(2*pi*j/lados)+n*sin(2*pi*j/lados))*r for j in range(lados)]
        for i in range(len(C)-1):
            for j in range(lados):
                k = (j+1) % lados; F.append((i*lados+j, (i+1)*lados+j, (i+1)*lados+k, i*lados+k)); UV += [(L[i]/uv[0], j/lados*uv[1]), (L[i+1]/uv[0], j/lados*uv[1]), (L[i+1]/uv[0], (j+1)/lados*uv[1]), (L[i]/uv[0], (j+1)/lados*uv[1])]
        if cerrar:
            F += [tuple(range(lados)), tuple(range((len(C)-1)*lados, len(C)*lados))[::-1]]; UV += [(.5, .5)]*(2*lados)
        s.sumar(V, F, mat, UV, giro)
    def torno(s, c, perfil, mat, n=14, giro=None):
        """gira un perfil (radio, alto) alrededor de Y, de abajo para arriba"""
        V = [(c[0]+r*cos(2*pi*j/n), c[1]+y, c[2]-r*sin(2*pi*j/n)) for r, y in perfil for j in range(n)]
        s.sumar(V, [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for i in range(len(perfil)-1) for j in range(n)]+[tuple(range((len(perfil)-1)*n, len(perfil)*n))], mat, None, giro)
    def tela(s, P, mat, uv=(1, 1), grueso=0.):
        """grilla de puntos P[i][j]; con grueso, tambien el reves"""
        P = np.asarray(P, float); a, b = P.shape[:2]; F, UV = [], []
        for i in range(a-1):
            for j in range(b-1): F.append((i*b+j, i*b+j+1, (i+1)*b+j+1, (i+1)*b+j)); UV += [(u/(a-1)*uv[0], v/(b-1)*uv[1]) for u, v in ((i, j), (i, j+1), (i+1, j+1), (i+1, j))]
        s.sumar(P.reshape(-1, 3), F, mat, UV)
        if grueso:
            n = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); n /= np.linalg.norm(n, axis=2)[..., None]+1e-9
            s.sumar((P+n*grueso).reshape(-1, 3), [f[::-1] for f in F], mat, [UV[4*i+k] for i in range(len(F)) for k in (3, 2, 1, 0)])
    def objeto(s):
        me = bpy.data.meshes.new(s.nombre); V = np.concatenate(s.V); me.from_pydata([B(p) for p in V], [], s.F)
        for m in s.mats: me.materials.append(material(m))
        uv = me.uv_layers.new(name='pintura'); uv.data.foreach_set('uv', np.array(s.UV, 'f4').ravel()); me.polygons.foreach_set('material_index', s.M); me.update()
        o = bpy.data.objects.new(s.nombre, me); escena.collection.objects.link(o); return o


def libros(m, x0, x1, y, z0, z1, alto, eje='z'):
    """una fila de lomos a lo largo de z, con huecos y alguno inclinado"""
    z = z0; col = ['#7c2028', '#2f5d63', '#3a3550', '#a8803e', '#4b5a3a', '#c8b48c', '#5a3a48', '#26384a']
    while z < z1-1.5:
        g = rng.uniform(1.6, 4.2); h = alto*rng.uniform(.62, .95); p = rng.uniform(9, 13)
        if z+g > z1: break
        m.caja((x0+1, y, z), (x0+1+p, y+h, z+g-.12), col[rng.integers(8)], 'xy', .12)
        if rng.random() < .4: m.caja((x0+1.1, y+h*.68, z-.01), (x0+1.08+p, y+h*.78, z+g-.11), '#d0a052', 'xyY', 0)
        z += g


def marco(m, c, u, v, mat, borde='#17141c', g=1.2, ancho=1.6):
    """cuadro colgado: u y v son los medios lados; el fondo mira a u x v"""
    c, u, v = (np.array(k, float) for k in (c, u, v)); n = np.cross(u, v); n /= np.linalg.norm(n); U, W = u/np.linalg.norm(u), v/np.linalg.norm(v)
    if borde:
        for s in (-1, 1):
            m.caja(c+s*v-u-U*ancho, c+s*(v+W*ancho)+u+U*ancho+n*g, borde, '', .2); m.caja(c+s*u-v, c+s*(u+U*ancho)+v+n*g, borde, '', .2)
    m.plano(c+n*(.35 if borde else .15), u, v, mat)


def luz(tipo, nombre, p, energia, color, hacia=None, **k):
    l = bpy.data.lights.new(nombre, tipo); l.energy = energia; l.color = color
    for a, b in k.items(): setattr(l, a, b)
    o = bpy.data.objects.new(nombre, l); o.location = B(p); escena.collection.objects.link(o)
    if hacia is not None: o.rotation_euler = (Vector(B(hacia))-Vector(B(p))).to_track_quat('-Z', 'Y').to_euler()
    return o
def desplegar(o, lados, nitidos=(), chico=lambda p, o: False):
    LADO = lados[o.name]
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    uv = o.data.uv_layers.new(name='horno'); o.data.uv_layers.active = uv
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(60), island_margin=0., area_weight=0., correct_aspect=True, scale_to_bounds=False)
    bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    # lo que casi no se ve (techo, ventilador, lo pegado al piso) ocupa menos
    me = o.data; U = np.zeros(len(me.loops)*2, 'f4'); me.uv_layers['horno'].data.foreach_get('uv', U); U = U.reshape(-1, 2)
    for p in me.polygons:
        if set(nitidos) & {me.materials[p.material_index].name.partition('*')[0]}: U[list(p.loop_indices)] *= 1.9; continue     # lo dibujado, mas nitido
        if chico(p, o): U[list(p.loop_indices)] *= .45
    me.uv_layers['horno'].data.foreach_set('uv', U.ravel())
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=3/LADO, shape_method='AABB'); bpy.ops.object.mode_set(mode='OBJECT')
    U = np.zeros(len(me.loops)*2, 'f4'); me.uv_layers['horno'].data.foreach_get('uv', U); U = U.reshape(-1, 2)
    area = sum(p.area for p in me.polygons); usado = 0
    for p in me.polygons: q = U[list(p.loop_indices)]; usado += abs(np.dot(q[:, 0], np.roll(q[:, 1], 1))-np.dot(q[:, 1], np.roll(q[:, 0], 1)))/2
    print(o.name, 'ocupa', round(usado, 2), 'pixeles por unidad', round((usado/area)**.5*LADO, 1))


def hornear(o, tipo, lado, muestras, **k):
    im = bpy.data.images.new(o.name+tipo, lado, lado, float_buffer=True, alpha=True); im.colorspace_settings.name = 'Non-Color'
    for m in o.data.materials:
        t = m.node_tree; n = t.nodes.get('horno') or t.nodes.new('ShaderNodeTexImage'); n.name = 'horno'; n.image = im; t.nodes.active = n
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    escena.cycles.samples = muestras; bpy.ops.object.bake(type=tipo, uv_layer='horno', **k)
    a = np.zeros(lado*lado*4, 'f4'); im.pixels.foreach_get(a); bpy.data.images.remove(im); return a.reshape(lado, lado, 4)[..., :3]


def guardar_crudo(o, lados):
    d = os.environ.get('CRUDO', '/tmp/crudo'); os.makedirs(d, exist_ok=True); LADO = lados[o.name]
    np.save(f'{d}/{o.name}_color.npy', hornear(o, 'DIFFUSE', LADO, 4, pass_filter={'COLOR'}).astype('f2'))
    np.save(f'{d}/{o.name}_brillo.npy', np.minimum(hornear(o, 'EMIT', LADO, 4), 50).astype('f2'))
    np.save(f'{d}/{o.name}_luz.npy', hornear(o, 'DIFFUSE', LADO//2, 32 if RAPIDO else 80, pass_filter={'DIRECT', 'INDIRECT'}).astype('f2')); print('horneado', o.name, flush=True)


def marcar_reves():
    """pinta de fucsia lo que muestra el reves"""
    for a in bpy.data.materials:
        t = a.node_tree; s_ = t.nodes['Principled BSDF']; g = t.nodes.new('ShaderNodeNewGeometry'); x = t.nodes.new('ShaderNodeMixShader'); e = t.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value = (1, 0, .6, 1)
        t.links.new(g.outputs['Backfacing'], x.inputs[0]); t.links.new(s_.outputs[0], x.inputs[1]); t.links.new(e.outputs[0], x.inputs[2]); t.links.new(x.outputs[0], t.nodes['Material Output'].inputs[0])


def configurar_horno():
    escena.render.engine = 'CYCLES'; escena.cycles.device = 'CPU'; escena.cycles.max_bounces = 4; escena.cycles.diffuse_bounces = 3; escena.cycles.sample_clamp_indirect = 4
    escena.render.bake.margin = 6; escena.render.bake.use_clear = True


def fotos(carpeta, vistas, tapa, muestras=40):
    """para mirar el modelo rapido, sin hornear. vistas: (nombre, desde, hacia); tapa se esconde salvo en las 'alto'"""
    c = bpy.data.cameras.new('c'); c.clip_end = 900; c.angle = radians(75); co = bpy.data.objects.new('c', c); escena.collection.objects.link(co); escena.camera = co
    escena.render.resolution_x, escena.render.resolution_y = 960, 540; escena.cycles.samples = muestras; escena.cycles.use_denoising = True; escena.view_settings.view_transform = 'Standard'; escena.view_settings.exposure = 1.
    for n, p, h in vistas:
        co.location = B(p); co.rotation_euler = (Vector(B(h))-Vector(B(p))).to_track_quat('-Z', 'Y').to_euler(); tapa.hide_render = 'alto' not in n; escena.render.filepath = f'{carpeta}/{n}.png'; bpy.ops.render.render(write_still=True)


def exportar(objetos, nombre, ruta):
    """deja solo la UV del horno, con un material por malla, y saca el .glb (el paisaje va al final, ya armado)"""
    for o in objetos:
        me = o.data
        if 'pintura' in me.uv_layers and 'horno' in me.uv_layers: me.uv_layers.remove(me.uv_layers['pintura'])
        me.materials.clear(); me.materials.append(bpy.data.materials.new(f'{nombre}_{o.name.lower()}')); me.polygons.foreach_set('material_index', [0]*len(me.polygons)); me.polygons.foreach_set('use_smooth', [True]*len(me.polygons)); me.update()
    bpy.ops.object.select_all(action='DESELECT')
    for o in objetos: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=ruta, export_format='GLB', use_selection=True, export_materials='EXPORT', export_image_format='NONE')
