"""El tambor que deja el sapo, hecho en Blender: un taiko chico para atar a la cola de la arana, y el pedestal donde queda.
Uso: python tambor.py   (necesita bpy; escribe los .glb en juego/trofeos y tambor.blend aca al lado)
Ejes de Blender: Z arriba, el frente mira a -Y. El nombre de cada material es el que viste EstiloMundo."""
import bpy, os
import numpy as np
from math import pi, sin, cos, radians
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(AQUI+'/../../..')
SALIDA = RAIZ+'/juego/trofeos/'
bpy.ops.wm.read_factory_settings(use_empty=True)
azar = np.random.default_rng(7)


# ---- ayudas (las mismas de trofeos.py)

def material(n):
    return bpy.data.materials.get(n) or bpy.data.materials.new(n)

def objeto(nombre, V, F, mat, UV=None, liso=True):
    me = bpy.data.meshes.new(nombre); me.from_pydata([tuple(v) for v in V], [], F); me.materials.append(material(mat))
    if UV is not None: me.uv_layers.new().data.foreach_set('uv', np.array(UV, float).ravel())
    me.polygons.foreach_set('use_smooth', [liso]*len(F)); me.update()
    o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o); return o

def torno(nombre, perfil, mat, n=48, vueltas=1., deforma=None):
    """gira un perfil [(radio, alto)] alrededor de Z, de abajo para arriba por afuera"""
    V, F, UV = [], [], []; k = len(perfil)
    for r, z in perfil:
        for j in range(n):
            a = 2*pi*j/n; p = Vector((r*cos(a), r*sin(a), z)); V.append(deforma(p, a) if deforma else p)
    for i in range(k-1):
        v0, v1 = i/(k-1), (i+1)/(k-1)
        for j in range(n):
            q = (j+1) % n; F.append((i*n+j, i*n+q, (i+1)*n+q, (i+1)*n+j))
            UV += [(j/n*vueltas, v0), ((j+1)/n*vueltas, v0), ((j+1)/n*vueltas, v1), (j/n*vueltas, v1)]
    return objeto(nombre, V, F, mat, UV)

def tubo(nombre, C, R, mat, lados=8, uv=(1, 1), cerrado=False):
    C = np.asarray([tuple(c) for c in C], float); T = np.gradient(C, axis=0)
    if cerrado: T[0] = T[-1] = C[1]-C[-2]
    T /= np.linalg.norm(T, axis=1)[:, None]; R = np.broadcast_to(R, len(C))
    n = np.cross(T[0], (0, 0, 1.) if abs(T[0][2]) < .9 else (1., 0, 0)); V, F, UV = [], [], []; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    for c, t, r in zip(C, T, R):
        n = n-t*n.dot(t); n /= np.linalg.norm(n); b = np.cross(t, n)
        V += [c+r*(n*cos(2*pi*j/lados)+b*sin(2*pi*j/lados)) for j in range(lados)]
    for i in range(len(C)-1):
        for j in range(lados):
            q = (j+1) % lados; F.append((i*lados+j, i*lados+q, (i+1)*lados+q, (i+1)*lados+j))
            UV += [(L[i]*uv[0], j/lados*uv[1]), (L[i]*uv[0], (j+1)/lados*uv[1]), (L[i+1]*uv[0], (j+1)/lados*uv[1]), (L[i+1]*uv[0], j/lados*uv[1])]
    if not cerrado:
        m = len(C)-1; F += [tuple(range(lados))[::-1], tuple(m*lados+j for j in range(lados))]; UV += [(.5, .5)]*(2*lados)
    return objeto(nombre, V, F, mat, UV)

def soga(C, r, vueltas):
    """dos cabos trenzados alrededor de la linea C"""
    C = np.asarray([tuple(c) for c in C], float); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
    n = np.cross(T[0], (0, 0, 1.) if abs(T[0][2]) < .9 else (1., 0, 0)); N = []
    for t in T: n = n-t*n.dot(t); n /= np.linalg.norm(n); N.append(n)
    A = np.linspace(0, 2*pi*vueltas, len(C)); P = []
    for f in (0, pi):
        P.append(tubo('cabo', [c+r*.55*(n*cos(a+f)+np.cross(t, n)*sin(a+f)) for c, t, n, a in zip(C, T, N, A)], r*.62, 'soga', 6))
    return P

def caja(c, h, giro=0.):
    m = Matrix.Rotation(giro, 3, 'Z'); V = [Vector(c)+m@Vector((x*h[0], y*h[1], z*h[2])) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    return V, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]

def modificar(o, tipo, **k):
    m = o.modifiers.new(tipo, tipo)
    for a, v in k.items(): setattr(m, a, v)
    bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier=m.name); o.select_set(False); return o

def juntar(nombre, os_):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_: o.select_set(True)
    bpy.context.view_layer.objects.active = os_[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = o.data.name = nombre; o.select_set(False); return o

def exportar(archivo, os_):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=SALIDA+archivo, export_format='GLB', use_selection=True, export_materials='EXPORT', export_image_format='NONE', export_animations=False)
    print('LISTO', archivo, {o.name: sum(len(p.vertices)-2 for p in o.data.polygons) for o in os_})


# ---- el tambor. El origen, en el medio de la base; el parche mira a +Z

R, H = .40, .50                                  # radio del parche y alto
def panza(z):
    return R+.075*sin(pi*min(max(z/H, 0), 1))

def papel(a, alto, largo, r):
    """un shide: el papel plegado en zigzag de las sogas sagradas, como los que lleva el sapo"""
    d = Vector((cos(a), sin(a), 0)); s = Vector((-sin(a), cos(a), 0)); P = []; w = .062
    for i in range(3):
        c = d*(r+.012*i)+s*(.045*(1 if i % 2 else -1))+Vector((0, 0, alto-i*largo/3)); b = Vector((0, 0, -largo/3-.02))
        V = [c-s*w, c+s*w, c+s*(w-.02)+b, c-s*(w+.02)+b]; P.append(objeto('papel', V, [(0, 1, 2, 3)], 'papel', liso=False))
    return P

def tambor():
    P = [torno('caja', [(.30, 0), (R, 0)]+[(panza(z), z) for z in np.linspace(.03, H-.03, 9)]+[(R, H)], 'laca', 40, 2.)]
    for z0, s in ((0, -1), (H, 1)):               # los dos parches: el cuero dobla sobre la caja y lleva una hilera de clavos
        perfil = [(panza(.10)+.014, z0-s*.10), (R+.030, z0-s*.03), (R+.012, z0+s*.012), (R-.04, z0+s*.022), (.2, z0+s*.022), (.001, z0+s*.022)]
        P.append(torno('cuero', perfil if s > 0 else perfil[::-1], 'cuero', 40))
        for a in np.linspace(0, 2*pi, 20, endpoint=False):
            r = panza(.065)+.026; P.append(modificar(objeto('clavo', *caja((r*cos(a), r*sin(a), z0-s*.062), (.020, .024, .024), a), 'laton'), 'SUBSURF', levels=1))
    # mitsudomoe en el parche de arriba: las tres comas del dios del trueno, el dueno de los tambores
    z = H+.030; n = 26
    for k in range(3):
        g = 2*pi*k/3; V = [Vector((.145*cos(g), .145*sin(g), z))]; F = []
        cabeza = [Vector((.145*cos(g)+.082*cos(t), .145*sin(g)+.082*sin(t), z)) for t in np.linspace(0, 2*pi, 20, endpoint=False)]
        V += cabeza; F += [(0, 1+i, 1+(i+1) % 20) for i in range(20)]; m = len(V)
        for i in range(n):                        # la cola de la coma, que se afina pegada al borde
            u = i/(n-1); t = g+u*2.0; r = .227-.0*u; w = .115*(1-u)**.8+.002; V += [Vector(((r)*cos(t), (r)*sin(t), z)), Vector(((r-w)*cos(t), (r-w)*sin(t), z))]
        F += [(m+2*i, m+2*i+2, m+2*i+3, m+2*i+1) for i in range(n-1)]; P.append(objeto('tomoe', V, F, 'negro', liso=False))
    P.append(tubo('aro', [(.285*cos(a), .285*sin(a), z-.004) for a in np.linspace(0, 2*pi, 49)], .009, 'negro', 5, cerrado=True))
    # soga sagrada alrededor de la panza, con sus papeles
    P += soga([((panza(H/2)+.03)*cos(a), (panza(H/2)+.03)*sin(a), H/2) for a in np.linspace(0, 2*pi, 121)], .042, 16)
    for a in np.linspace(0, 2*pi, 6, endpoint=False)+.35: P += papel(a, H/2-.03, .30, panza(H/2)+.075)
    # dos argollas a los costados, de donde se ata
    for w in (-1, 1): P.append(tubo('argolla', [(w*(panza(H/2)+.09+.05*cos(a)), .05*sin(a), H/2) for a in np.linspace(0, 2*pi, 17)], .016, 'laton', 6, cerrado=True))
    return formas(juntar('tambor', P))

def formas(o):
    """dos formas para animarlo en el juego: "vuelan", los papeles flotan para arriba; "late", el parche se hincha"""
    me = o.data; de = {}
    for q in me.polygons:
        for i in q.vertices: de[i] = me.materials[q.material_index].name
    o.shape_key_add(name='Basis'); vuelan, late = o.shape_key_add(name='vuelan').data, o.shape_key_add(name='late').data; arriba = H/2-.03
    for i, v in enumerate(me.vertices):
        x, y, z = v.co; r = (x*x+y*y)**.5; m = de[i]
        if m == 'papel':                          # gira desde donde cuelga, cada vez mas para arriba
            b = arriba-z; a = 2.1*min(1, .55+b); d = Vector((x/r, y/r, 0)); vuelan[i].co = Vector((x, y, arriba))+d*b*sin(a)*1.15+Vector((0, 0, -b*cos(a)*1.15))
        if z > H-.001 and r < R-.035: late[i].co.z = z+.10*(1-(r/(R-.035))**2)
    return o

# Donde va puesto, en ejes de la arana (los del .glb): la misma cuenta esta en tambor.gd
LUGAR, ESCALA, ATRAS = Vector((0, 1.30, 1.09)), .92, .80
def puesto():
    return Matrix.Translation(LUGAR)@Matrix.Rotation(-ATRAS, 4, 'X')@Matrix.Scale(ESCALA, 4)

def correas():
    """lo que solo se ve puesto: las sogas que rodean la cola y agarran al tambor de las argollas"""
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=RAIZ+'/juego/arana/modelos/arana.glb'); nuevos = [o for o in bpy.data.objects if o not in antes]
    V, F = [], []
    for o in nuevos:
        if o.type != 'MESH': continue
        g = {k.index: k.name for k in o.vertex_groups}; me = o.data; mio = [bool(v.groups) and g[max(v.groups, key=lambda e: e.weight).group] == 'abdomen' for v in me.vertices]; b = len(V)
        V += [o.matrix_world@v.co for v in me.vertices]; F += [tuple(b+i for i in p.vertices) for p in me.polygons if all(mio[i] for i in p.vertices)]
    arbol = BVHTree.FromPolygons(V, F); centro = Vector((0, 1.02, .76)); M = puesto(); Mi = M.inverted(); P = []
    ejes = [i for f in F for i in f]; print('cola: ', [(round(min(V[i][k] for i in ejes), 2), round(max(V[i][k] for i in ejes), 2)) for k in range(3)])
    for corre in (-.16, .20):                     # una mas adelante y otra mas atras
        A = M@Vector((-(panza(H/2)+.13), 0, H/2)); B = M@Vector(((panza(H/2)+.13), 0, H/2)); C = [A]
        for a in np.linspace(-1.30, 1.30, 27):    # por debajo de la panza, de un costado al otro
            abajo = Vector((0, corre*cos(a), 0)); eje = (M.to_3x3()@Vector((0, 0, -1))).normalized()
            d = (eje*cos(a)+Vector((1, 0, 0))*sin(a)).normalized(); c = centro+abajo; pega = arbol.ray_cast(c+d*2, -d)
            C.append(c+d*((2-pega[3])+.05 if pega[0] else .5))      # apenas afuera del pelo
        C.append(B); C = np.array([tuple(c) for c in C])
        for _ in range(3): C[1:-1] = (C[:-2]+2*C[1:-1]+C[2:])/4
        fino = np.array([[np.interp(t, np.arange(len(C)), C[:, k]) for k in range(3)] for t in np.linspace(0, len(C)-1, 110)])
        P += soga([Mi@Vector(c) for c in fino], .062, 16)
    for w in (-1, 1): P.append(modificar(objeto('nudo', *caja((w*(panza(H/2)+.14), 0, H/2), (.07, .08, .08), .3), 'soga'), 'SUBSURF', levels=2))
    for o in nuevos: bpy.data.objects.remove(o)
    return juntar('correas', P)


# ---- el pedestal: una piedra con musgo, como las del jardin del sapo, y un caballete de laca

ALTO = .80
def pedestal():
    P = []; n = 22; F0 = azar.uniform(.93, 1.07, n)
    def piedra(p, a): j = round(a/(2*pi)*n) % n; return Vector((p.x*F0[j], p.y*F0[j], p.z))
    P.append(torno('base', [(1.22, -.12), (1.25, .16), (1.12, .30), (.7, .33), (.001, .33)], 'laja_musgo', n, deforma=piedra))
    for a in azar.uniform(0, 2*pi, 7):            # cantos rodados alrededor
        r = azar.uniform(1.25, 1.45); t = azar.uniform(.09, .18); o = objeto('canto', *caja((r*cos(a), r*sin(a), t*.4), (t, t*.8, t*.6), a), 'canto_gris'); P.append(modificar(o, 'SUBSURF', levels=2))
    for w in (-1, 1):                             # dos caballetes curvos que abrazan la caja, y dos travesanos
        V = [Vector((x, w*.30, z)) for x, z in ((-.62, .30), (-.44, .30), (-.36, .52), (.36, .52), (.44, .30), (.62, .30), (.60, 1.00), (.70, 1.10), (.52, 1.12), (.40, .80), (-.40, .80), (-.52, 1.12), (-.70, 1.10), (-.60, 1.00))]
        cara = [(0, 1, 2, 13), (2, 10, 11, 12, 13), (2, 3, 9, 10), (3, 6, 7, 8, 9), (3, 4, 5, 6)]
        o = objeto('caballete', V, cara, 'laca', [(v.x+.5, v.z) for f in cara for v in (V[i] for i in f)], False); modificar(o, 'SOLIDIFY', thickness=.11, offset=0); modificar(o, 'BEVEL', width=.018); P.append(o)
    for x in (-.52, .52): P.append(tubo('travesano', [(x, y, .42) for y in (-.46, -.15, .15, .46)], .05, 'laca', 10))
    for x in (-.52, .52):
        for y in (-.46, .46): P.append(modificar(objeto('tapon', *caja((x, y, .42), (.07, .025, .07)), 'laton'), 'SUBSURF', levels=1))
    return juntar('pedestal', P)


for n in ('laca', 'cuero', 'laton', 'negro', 'soga', 'papel', 'laja_musgo', 'canto_gris'): material(n)
t, c = tambor(), correas(); exportar('tambor.glb', [t, c])
p = pedestal(); exportar('pedestal.glb', [p])
for n, h in {'laca': 'a3262a', 'cuero': 'ecdcb4', 'laton': 'd9a83a', 'negro': '06050a', 'soga': 'c9ab62', 'papel': 'd6d3bd', 'laja_musgo': '7c8a5c', 'canto_gris': '7c8584'}.items():
    material(n).diffuse_color = (*[(int(h[i:i+2], 16)/255)**2.2 for i in (0, 2, 4)], 1)
for o in (t, c): o.location = (0, 0, 2)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=AQUI+'/tambor.blend', compress=True)
