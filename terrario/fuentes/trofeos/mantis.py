"""Lo que deja la mantis, hecho en Blender: el tatami con un brasero de laca donde quedan sus garras fantasma, la percha de
bambu y los dos brazos que pierde en la pelea, colgados. Las garras son las mismas de la pelea (juego/jefes/mantis/hoces.glb).
Uso: python mantis.py   (necesita bpy; escribe los .glb en juego/trofeos y mantis.blend aca al lado)
Ejes de Blender: Z arriba, el frente mira a -Y. El nombre de cada material es el que viste EstiloMundo."""
import bpy, os
import numpy as np
from math import pi, sin, cos, radians
from mathutils import Matrix, Vector
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(AQUI+'/../../..'); SALIDA = RAIZ+'/juego/trofeos/'
bpy.ops.wm.read_factory_settings(use_empty=True)


# ---- ayudas

def material(n): return bpy.data.materials.get(n) or bpy.data.materials.new(n)

def objeto(V, F, mat, UV=None, liso=True):
    me = bpy.data.meshes.new(mat); me.from_pydata([tuple(map(float, v)) for v in V], [], F); me.materials.append(material(mat))
    me.uv_layers.new().data.foreach_set('uv', np.array(UV if UV is not None else [(0, 0)]*sum(map(len, F)), float).ravel())
    me.polygons.foreach_set('use_smooth', [liso]*len(F)); me.update()
    o = bpy.data.objects.new(mat, me); bpy.context.scene.collection.objects.link(o); return o

def tubo(C, R, mat, lados=10, uv=(.25, .35), aplasta=1.):
    """palo por los centros C, tapado en las puntas"""
    C = np.asarray(C, float); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; R = np.broadcast_to(R, len(C))
    n = np.cross(T[0], (0, 0, 1.) if abs(T[0][2]) < .9 else (1., 0, 0)); V, F, UV = [], [], []; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    for c, t, r in zip(C, T, R):
        n = n-t*n.dot(t); n /= np.linalg.norm(n); b = np.cross(t, n); V += [c+r*(n*cos(2*pi*j/lados)*aplasta+b*sin(2*pi*j/lados)) for j in range(lados)]
    for i in range(len(C)-1):
        for j in range(lados):
            q = (j+1) % lados; F.append((i*lados+j, i*lados+q, (i+1)*lados+q, (i+1)*lados+j))
            UV += [(L[i]*uv[0], j/lados*uv[1]), (L[i]*uv[0], (j+1)/lados*uv[1]), (L[i+1]*uv[0], (j+1)/lados*uv[1]), (L[i+1]*uv[0], j/lados*uv[1])]
    m = len(C)-1; F += [tuple(range(lados))[::-1], tuple(m*lados+j for j in range(lados))]; UV += [(.5, .5)]*(2*lados)
    return objeto(V, F, mat, UV)

def modificar(o, tipo, **k):
    m = o.modifiers.new(tipo, tipo)
    for a, v in k.items(): setattr(m, a, v)
    bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier=m.name); o.select_set(False); return o

def caja(c, h, mat, bisel=.04):
    V = [Vector(c)+Vector((x*h[0], y*h[1], z*h[2])) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]; F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return modificar(objeto(V, F, mat, [(V[i].x*.3+V[i].z*.3, V[i].y*.3) for f in F for i in f], False), 'BEVEL', width=bisel, segments=2)

def juntar(nombre, os_, afuera=True):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_: o.select_set(True)
    bpy.context.view_layer.objects.active = os_[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = o.data.name = nombre
    if afuera: bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    o.select_set(False); return o

def exportar(archivo, os_):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=SALIDA+archivo, export_format='GLB', use_selection=True, export_materials='EXPORT', export_image_format='NONE', export_animations=False)
    print('LISTO', archivo, {o.name: sum(len(p.vertices)-2 for p in o.data.polygons) for o in os_})


# ---- el mueble: un tatami chico con una cabeza de laca sobre cuatro canas de bambu

ALTO = 1.0
def mueble():
    P = [caja((0, 0, ALTO-.10), (1.22, .92, .10), 'negro_laca', .05), caja((0, 0, ALTO+.02), (1.06, .76, .05), 'tatami', .02)]
    for s in (-1, 1): P.append(caja((s*.98, 0, ALTO+.025), (.10, .765, .055), 'trapo', .02))                    # el ribete del tatami
    for x in (-1, 1):
        for y in (-1, 1):
            P += cana((x*1.0, y*.70, -.06), (x*1.0, y*.70, ALTO-.18), .115, 2); P.append(soga((x*1.0, y*.70, ALTO-.27), .13))
    for y in (-1, 1): P += cana((-1.15, y*.70, .34), (1.15, y*.70, .34), .065, 4)
    # el brasero de laca de donde salen las garras fantasma, que flotan arriba (las pone tatami.gd)
    P.append(torno([(.30, ALTO+.06), (.34, ALTO+.10), (.20, ALTO+.16), (.17, ALTO+.24), (.36, ALTO+.34), (.46, ALTO+.46), (.47, ALTO+.52), (.41, ALTO+.52), (.36, ALTO+.44)], 'negro_laca'))
    P.append(torno([(.475, ALTO+.47), (.495, ALTO+.50), (.475, ALTO+.53), (.40, ALTO+.53)], 'laton')); P.append(torno([(.37, ALTO+.45), (.20, ALTO+.485), (.01, ALTO+.50)], 'negro'))
    return juntar('mueble_mantis', P)

def torno(perfil, mat, n=24):
    V = [(r*cos(2*pi*j/n), r*sin(2*pi*j/n), z) for r, z in perfil for j in range(n)]; k = len(perfil)
    return objeto(V, [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for i in range(k-1) for j in range(n)], mat)

def cana(a, b, r, tramos):
    """una cana de bambu con sus nudos"""
    a, b = np.array(a, float), np.array(b, float); d = (b-a)/np.linalg.norm(b-a); L = np.linalg.norm(b-a); S, R = [0], [r]
    for k in range(1, tramos): s = L*k/tramos; S += [s-r*.45, s-r*.12, s+r*.12, s+r*.45]; R += [r*.96, r*1.16, r*1.16, r*.96]
    return [tubo([a+d*s for s in S+[L]], R+[r], 'bambu', 12, (.5, 1))]

def soga(c, r, vueltas=3, eje=(0, 0, 1), grueso=.035):
    e = np.array(eje, float); u = np.cross(e, (0, 1, 0) if abs(e[1]) < .9 else (1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(e, u); t = np.linspace(0, 2*pi*vueltas, 20*vueltas)
    return tubo([np.array(c)+r*(u*cos(x)+v*sin(x))+e*grueso*1.9*(x/(2*pi)-vueltas/2) for x in t], grueso, 'soga', 6, (.8, .2))


# ---- la percha: dos canas gruesas y un travesano, atados con soga. MEDIO es el de percha.py; ALTURA esta tambien en casa.tscn

MEDIO, ALTURA = 4.9, 6.6
def percha():
    P = []
    for s in (-1, 1):
        P += cana((s*MEDIO, 0, -.1), (s*MEDIO, 0, ALTURA+.75), .24, 5)
        P += cana((s*(MEDIO+.05), -1.0, .02), (s*MEDIO, -.12, 1.9), .11, 2); P += cana((s*(MEDIO+.05), 1.0, .02), (s*MEDIO, .12, 1.9), .11, 2)
        P += [soga((s*MEDIO, 0, 1.72), .28, 4, grueso=.05), soga((s*MEDIO, 0, ALTURA), .30, 5, grueso=.055), soga((s*(MEDIO-.42), 0, ALTURA), .25, 3, (1, 0, 0), .05)]
    P += cana((-MEDIO-.85, 0, ALTURA), (MEDIO+.85, 0, ALTURA), .20, 7)
    # un cartelito de madera con las dos hoces del escudo
    P.append(caja((0, -.24, ALTURA-.02), (.52, .06, .36), 'negro_laca', .03))
    for s in (-1, 1):
        g = np.linspace(-.35, 2.4, 14); P.append(tubo([(s*(.04+.20*cos(x)), -.315, ALTURA-.05+.20*sin(x)) for x in g], .034*np.sin(np.linspace(.15, 1, 14)*pi)**.6+.004, 'trapo_crema', 6))
        P.append(tubo([(s*.23, -.315, ALTURA-.10), (-s*.13, -.315, ALTURA-.30)], .018, 'trapo_crema', 6))
    return juntar('percha_mantis', P)


# ---- los brazos: los de verdad, sacados de mantis.glb, abiertos como dos hoces enfrentadas y colgados de sogas

TAMANO_BRAZOS = 2.5                            # sobre el tamano de la pelea
def brazos():
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=RAIZ+'/juego/jefes/mantis/mantis.glb'); nuevos = [o for o in bpy.data.objects if o not in antes]
    arm = next(o for o in nuevos if o.type == 'ARMATURE'); o = next(o for o in nuevos if o.type == 'MESH' and o.name.split('.')[0] == 'patas'); H = {b.name: (np.array(b.head_local), np.array(b.tail_local)) for b in arm.data.bones}
    g = {k.index: k.name for k in o.vertex_groups}; me = o.data; k = .38*TAMANO_BRAZOS; M = {}; atado = {}
    # cada tramo gira en el plano del brazo y despues todo se pone de frente (plano X-Z). Angulos desde abajo, hacia afuera
    for s, l in ((1, 'L'), (-1, 'R')):
        ang = {'coxa': 72, 'femur': 112, 'hoja': 10}; p = np.array([s*.45, 0, 0]); normal = np.cross(H['femur_'+l][1]-H['femur_'+l][0], H['hoja_'+l][1]-H['hoja_'+l][0]); normal /= np.linalg.norm(normal)
        for n in ('coxa', 'femur', 'hoja'):
            a, b = H[n+'_'+l]; L = np.linalg.norm(b-a); y = (b-a)/L; z = normal-y*normal.dot(y); z /= np.linalg.norm(z); x = np.cross(y, z)
            t = radians(ang[n]); y2 = np.array([s*sin(t), 0, -cos(t)]); z2 = np.array([0, -1., 0])*SENTIDO*s; x2 = np.cross(y2, z2); G = np.stack([x2, y2, z2], 1)@np.stack([x, y, z], 1).T
            M[n+'_'+l] = (G, a, p.copy()); q = p+y2*L; atado[n+'_'+l] = (p.copy(), q.copy()); p = q
    suyo = np.array([max(((e.weight, g[e.group]) for e in v.groups if g[e.group] in M))[1] for v in me.vertices])
    for v in me.vertices:
        w = [(g[e.group], e.weight) for e in v.groups if g[e.group] in M]; t = sum(x for _, x in w); c = np.array(v.co)
        v.co = Vector(sum((M[n][0]@(c-M[n][1])+M[n][2])*(x/t) for n, x in w))
    o.vertex_groups.clear(); o.modifiers.clear(); o.parent = None; o.matrix_world = Matrix()
    for x in nuevos:
        if x is not o: bpy.data.objects.remove(x)
    V = np.array([v.co[:] for v in me.vertices]); print('brazos', V.min(0).round(2), V.max(0).round(2), {n: (a.round(2).tolist(), b.round(2).tolist()) for n, (a, b) in atado.items()})
    # las sogas: una donde el corte y otra en el medio del brazo grueso, hasta el travesano (z = 0)
    S = []; sube = V[:, 2].max()+.75
    for l, s in (('L', 1), ('R', -1)):
        for n, f in (('coxa', .35), ('femur', .62)):
            a, b = atado[n+'_'+l]; c = a+(b-a)*f; e = (b-a)/np.linalg.norm(b-a); cerca = V[(np.abs((V-c)@e) < .12) & (suyo == n+'_'+l)]; d = cerca-c-np.outer((cerca-c)@e, e); r = np.percentile(np.linalg.norm(d, axis=1), 70)
            S.append(soga(c, r+.03, 4, e, .05)); arriba = np.array([c[0], -.02, max(c[2]+.1, cerca[:, 2].max())]); S.append(tubo([arriba, (arriba[0], 0, (arriba[2]+sube)/2), (arriba[0], 0, sube)], .045, 'soga', 6, (.8, .2)))
            S.append(soga((arriba[0], 0, sube-.02), .27, 3, (1, 0, 0), .05))
        a, b = atado['coxa_'+l]; e = (b-a)/np.linalg.norm(b-a); S.append(tubo([a-e*.13, a-e*.02, a+e*.06], [.02, .15, .13], 'carne', 10))   # donde se corto
    for x in [o]+S: x.data.transform(Matrix.Scale(k, 4)@Matrix.Translation((0, 0, -sube)))
    o.name = o.data.name = 'brazos'; o.data.materials.clear(); o.data.materials.append(material('brazos')); print('cuelgan hasta', round((V[:, 2].min()-sube)*k, 2), 'ancho', round(V[:, 0].max()*k, 2))
    return [o, juntar('sogas', S)]
SENTIDO = 1


m = mueble(); exportar('tatami.glb', [m]); h = percha(); exportar('percha_mantis.glb', [h]); b = brazos(); exportar('brazos_mantis.glb', b)
# el .blend para abrir y mirar: los colores aproximan los del juego, y cada cosa en su lugar
for n, x in {'trapo': '2b2724', 'trapo_crema': 'efe3c8', 'negro_laca': '2b2632', 'tatami': 'a9a45c', 'bambu': '9aa04c', 'soga': 'c9ab62', 'laca_oscura': '5a1f20', 'carne': '9fbf4a', 'brazos': '6e9f3a'}.items():
    material(n).diffuse_color = (*[(int(x[i:i+2], 16)/255)**2.2 for i in (0, 2, 4)], 1)
h.location = (0, 3.1, 0)
for o in b: o.location = (0, 3.1, ALTURA)
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=AQUI+'/mantis.blend', compress=True)
