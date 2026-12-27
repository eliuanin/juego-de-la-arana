"""Lo que deja el gekko, hecho en Blender: su farol (el mismo de la pelea) para la arana, el arnes con el que lleva la cola de el
atada al lomo (la cola es la de gekko.glb: la pone cola_farol.gd), la argolla de la punta, el poste de guardia donde queda, y su armadura con el casco, que se le caen a media pelea, colgados de un porton de guardia.
Uso: python gekko.py   (necesita bpy; escribe los .glb en juego/trofeos y gekko.blend aca al lado)
Ejes de Blender: Z arriba, el frente mira a -Y. El nombre de cada material es el que viste EstiloMundo; "puesto" es la
pintura del gekko y la pone el juego."""
import bpy, os
import numpy as np
from math import pi, sin, cos, radians
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(AQUI+'/../../..'); SALIDA = RAIZ+'/juego/trofeos/'
bpy.ops.wm.read_factory_settings(use_empty=True)


# ---- ayudas

def material(n): return bpy.data.materials.get(n) or bpy.data.materials.new(n)

def objeto(V, F, mat, UV=None, liso=True, bisel=0.):
    me = bpy.data.meshes.new(mat); me.from_pydata([tuple(map(float, v)) for v in V], [], F); me.materials.append(material(mat))
    me.uv_layers.new().data.foreach_set('uv', np.array(UV if UV is not None else [(0, 0)]*sum(map(len, F)), float).ravel())
    me.polygons.foreach_set('use_smooth', [liso]*len(F)); me.update()
    o = bpy.data.objects.new(mat, me); bpy.context.scene.collection.objects.link(o)
    if bisel:
        m = o.modifiers.new('b', 'BEVEL'); m.width = bisel; m.segments = 2
        bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='b'); o.select_set(False)
    return o

def tubo(C, R, mat, lados=12, uv=(.25, .35)):
    """palo por los centros C, tapado en las puntas"""
    C = np.asarray(C, float); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; R = np.broadcast_to(R, len(C))
    n = np.cross(T[0], (0, 0, 1.) if abs(T[0][2]) < .9 else (1., 0, 0)); V, F, UV = [], [], []; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    for c, t, r in zip(C, T, R):
        n = n-t*n.dot(t); n /= np.linalg.norm(n); b = np.cross(t, n); V += [c+r*(n*cos(2*pi*j/lados)+b*sin(2*pi*j/lados)) for j in range(lados)]
    for i in range(len(C)-1):
        for j in range(lados):
            q = (j+1) % lados; F.append((i*lados+j, i*lados+q, (i+1)*lados+q, (i+1)*lados+j))
            UV += [(L[i]*uv[0], j/lados*uv[1]), (L[i]*uv[0], (j+1)/lados*uv[1]), (L[i+1]*uv[0], (j+1)/lados*uv[1]), (L[i+1]*uv[0], j/lados*uv[1])]
    m = len(C)-1; F += [tuple(range(lados))[::-1], tuple(m*lados+j for j in range(lados))]; UV += [(.5, .5)]*(2*lados)
    return objeto(V, F, mat, UV)

def caja(c, h, mat, bisel=.04):
    c = np.array(c, float); V = [c+np.array((x*h[0], y*h[1], z*h[2])) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]; F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    # la veta va a lo largo del lado mas largo
    k = int(np.argmax(h)); o = [i for i in range(3) if i != k]
    return objeto(V, F, mat, [(V[i][k]*.25, (V[i][o[0]]+V[i][o[1]])*.3) for f in F for i in f], False, bisel)

def soga(c, r, vueltas=3, eje=(0, 0, 1), grueso=.035):
    e = np.array(eje, float); e /= np.linalg.norm(e); u = np.cross(e, (0, 1, 0) if abs(e[1]) < .9 else (1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(e, u); t = np.linspace(0, 2*pi*vueltas, 20*vueltas)
    return tubo([np.array(c)+r*(u*cos(x)+v*sin(x))+e*grueso*1.9*(x/(2*pi)-vueltas/2) for x in t], grueso, 'soga', 6, (.8, .2))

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


# ---- lo que sale del gekko de la pelea

bpy.ops.import_scene.gltf(filepath=RAIZ+'/juego/jefes/gekko/gekko.glb')
H = {b.name: np.array(b.head_local) for o in bpy.data.objects if o.type == 'ARMATURE' for b in o.data.bones}
def malla(n):
    """vertices, caras y dibujo de una malla del gekko"""
    me = next(o for o in bpy.data.objects if o.type == 'MESH' and o.name.split('.')[0] == n and len(o.data.materials)).data
    return np.array([v.co[:] for v in me.vertices]), [tuple(p.vertices) for p in me.polygons], [me.uv_layers[0].data[l].uv[:] for p in me.polygons for l in p.loop_indices]
SACADO = {n: malla(n) for n in ('farol', 'papel', 'armadura', 'casco')}
for o in list(bpy.data.objects): bpy.data.objects.remove(o)

def farol():
    """el origen es el nudo de arriba; sin la argolla, que es de la cola"""
    P = []
    for n, m in (('farol', 'puesto'), ('papel', 'puesto')):
        V, F, UV = SACADO[n]; V = V-H['cuelga']; f2, uv2, k = [], [], 0
        for f in F:
            if max(V[i][2] for i in f) < .06: f2.append(f); uv2 += UV[k:k+len(f)]
            k += len(f)
        usa = sorted({i for f in f2 for i in f}); va = {i: j for j, i in enumerate(usa)}
        o = objeto(V[usa], [tuple(va[i] for i in f) for f in f2], m, uv2); o.name = o.data.name = n; P.append(o)
        print(n, V[usa].min(0).round(2), V[usa].max(0).round(2))
    return P


# ---- el arnes: ata la cola del gekko al lomo de la arana, con los ejes de ella. Y la argolla de hierro de la punta de la cola,
# de donde sale la cadena: viene pegada al farol del gekko, y queda en el lugar que tiene en el

ATADA = (0, 1.20, 1.02)                                                        # donde nace la cola: esta tambien en cola_farol.gd
def arnes():
    P = []; x, y, z = ATADA
    for y, rx, rz in ((1.00, .50, .455), (1.38, .50, .455)):                   # dos sogas que dan la vuelta al abdomen
        g = np.linspace(0, 2*pi, 49); P.append(tubo([(rx*sin(x), y+.03*cos(x), .80+rz*cos(x)) for x in g], .042, 'soga', 6, (.8, .2)))
    for s in (-1, 1): P.append(tubo([(s*.24, .98, 1.20), (s*.29, 1.19, 1.27), (s*.24, 1.40, 1.20)], .042, 'soga', 6, (.8, .2)))
    P.append(soga((0, 1.20, 1.27), .285, 3, (0, .12, 1), .042))                # y la que ajusta la cola
    return juntar('arnes', P)

def argolla():
    V, F, UV = SACADO['farol']; f2, uv2, k = [], [], 0
    for f in F:
        if max(V[i][2]-H['cuelga'][2] for i in f) >= .06: f2.append(f); uv2 += UV[k:k+len(f)]
        k += len(f)
    usa = sorted({i for f in f2 for i in f}); va = {i: j for j, i in enumerate(usa)}; o = objeto(V[usa], [tuple(va[i] for i in f) for f in f2], 'puesto', uv2)
    o.name = o.data.name = 'argolla'; print('argolla', V[usa].min(0).round(2), V[usa].max(0).round(2)); return o


# ---- el poste de guardia: GANCHO esta tambien en poste_farol.gd

GANCHO = (0, -.55, 2.30)
def poste():
    P = [caja((0, .25, .09), (.62, .62, .13), 'negro_laca', .05), caja((0, .25, .27), (.40, .40, .10), 'viga_guardia', .04)]
    P.append(caja((0, .25, 1.45), (.12, .12, 1.25), 'viga_guardia', .03))
    P.append(caja((0, -.12, 2.52), (.085, .66, .085), 'viga_guardia', .025)); P.append(tubo([(0, .22, 1.80), (0, -.32, 2.46)], .055, 'viga_guardia', 8))
    for z in (.62, 2.28): P.append(caja((0, .25, z), (.145, .145, .05), 'hierro_guardia', .015))
    # un tejadito para que no se moje
    for s in (-1, 1):
        V = [(0, y, 2.98) for y in (-.95, .62)]+[(s*.50, y, 2.72) for y in (-1.0, .67)]; V += [(x, y, z-.06) for x, y, z in V]
        P.append(objeto(V, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 2, 6, 4), (1, 5, 7, 3), (2, 3, 7, 6), (0, 4, 5, 1)], 'tabla_guardia', None, False, .015))
    P.append(tubo([(0, -1.02, 2.99), (0, .70, 2.99)], .055, 'negro_laca', 8)); P.append(caja((0, .25, 2.72), (.10, .10, .22), 'viga_guardia', .02))
    a = np.linspace(-.3, pi*1.15, 14); x, y, z = GANCHO                       # el gancho: el nudo apoya en el fondo del aro
    P.append(tubo([(0, y, 2.45), (0, y, z+.13)]+[(0, y+.075*sin(k), z+.055+.075*cos(k)) for k in np.linspace(0, pi*1.5, 12)], .022, 'hierro_guardia', 6))
    return juntar('poste', P)


# ---- la percha: el porton de un puesto de guardia. MEDIO es el de percha.py; ALTURA esta tambien en casa.tscn

MEDIO, ALTURA = 4.9, 6.7
def percha():
    P = []
    for s in (-1, 1):
        P.append(caja((s*MEDIO, 0, (ALTURA+.95)/2-.05), (.25, .25, (ALTURA+.95)/2+.05), 'viga_guardia', .04)); P.append(caja((s*MEDIO, 0, .16), (.42, .42, .20), 'negro_laca', .05))
        for z in (1.1, 3.6, ALTURA-.62): P.append(caja((s*MEDIO, 0, z), (.285, .285, .085), 'hierro_guardia', .02))
        P.append(tubo([(s*(MEDIO-.12), 0, ALTURA-1.45), (s*(MEDIO-1.25), 0, ALTURA-.15)], .11, 'viga_guardia', 8))
        P.append(soga((s*(MEDIO-.55), 0, ALTURA), .30, 4, (1, 0, 0), .05))
    P.append(caja((0, 0, ALTURA), (MEDIO+.85, .19, .21), 'viga_guardia', .04)); P.append(caja((0, 0, ALTURA+.86), (MEDIO+.60, .15, .14), 'viga_guardia', .03))
    for s in (-1, 1): P.append(caja((s*(MEDIO+.80), 0, ALTURA), (.09, .23, .25), 'hierro_guardia', .02))
    # el techito a dos aguas, de tablas
    n = 9; w = (MEDIO+1.15)*2/n
    for s in (-1, 1):
        for k in range(n):
            x0 = -MEDIO-1.15+w*k; x1 = x0+w-.05; j = .03*((k*7) % 3-1); V = [(x, 0, ALTURA+1.42) for x in (x0, x1)]+[(x, s*(.88+j), ALTURA+.92+j*.4) for x in (x0, x1)]; V += [(x, y, z-.08) for x, y, z in V]
            P.append(objeto(V, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 2, 6, 4), (1, 5, 7, 3), (2, 3, 7, 6), (0, 4, 5, 1)], 'tabla_guardia', [(V[i][1]*.3, V[i][0]*.3) for f in [(0, 1, 3, 2), (4, 6, 7, 5), (0, 2, 6, 4), (1, 5, 7, 3), (2, 3, 7, 6), (0, 4, 5, 1)] for i in f], False, .015))
    P.append(tubo([(-MEDIO-1.25, 0, ALTURA+1.45), (MEDIO+1.25, 0, ALTURA+1.45)], .10, 'negro_laca', 10))
    for s in (-1, 1): P.append(tubo([(s*(MEDIO+w_), 0, ALTURA+1.45) for w_ in (1.18, 1.22, 1.36, 1.40)], [.10, .16, .16, .10], 'laton', 12))
    # el escudo del casco: la media luna con la punta quebrada
    P.append(caja((0, -.24, ALTURA+.43), (.55, .07, .50), 'negro_laca', .03)); g = np.linspace(-2.25, .95, 24); an = .085*np.sin(np.pi*np.clip((g+2.25)/4.5, 0, 1))**.7+.004
    P.append(tubo([(.33*sin(x), -.325, ALTURA+.46-.33*cos(x)) for x in g], an, 'laton', 8))
    return juntar('percha_gekko', P)


# ---- la armadura: la de verdad, parada como en un exhibidor: el lomo mira adelante, los hombros arriba y el casco encima. Todo
# colgado de una cana que cruza los hombros, con dos sogas hasta la viga. El origen es la viga

TAMANO, CASCO_Z, HOMBROS = .72, -1.62, -2.20
def armadura():
    P = []
    V, F, UV = SACADO['armadura']; V = (V-[0, -1.2, 1.1])*TAMANO                # -Y es la cabeza, Z el lomo: girada, la cabeza queda arriba y el lomo adelante
    W = np.stack([-V[:, 0], -V[:, 2], -V[:, 1]+HOMBROS], 1); P.append(objeto(W, F, 'puesto', UV)); print('armadura', W.min(0).round(2), W.max(0).round(2))
    V, F, UV = SACADO['casco']; c = (V.min(0)+V.max(0))/2; C = (V-[0, c[1], V[:, 2].min()])*TAMANO*.95+[0, -.35, CASCO_Z]; P.append(objeto(C, F, 'puesto', UV)); print('casco', C.min(0).round(2), C.max(0).round(2))
    o = juntar('armadura_gekko', P, False)
    S = []; x0 = 1.95; z0 = HOMBROS-.25
    S.append(tubo([(x, .12, z0) for x in np.linspace(-x0-.35, x0+.35, 9)], [.09, .09, .105, .09, .09, .09, .105, .09, .09], 'bambu', 10, (.5, 1)))
    S.append(tubo([(0, .12, z0-2.6), (0, .12, CASCO_Z+.55)], .10, 'viga_guardia', 8))   # el palo que sostiene el casco
    S.append(soga((0, .12, z0), .14, 3, (1, 0, 0), .04))
    for s in (-1, 1): S += [soga((s*x0, .12, z0), .12, 3, (1, 0, 0), .045), tubo([(s*x0, .12, z0), (s*x0, .06, z0*.5), (s*x0, 0, 0)], .05, 'soga', 6, (.8, .2)), soga((s*x0, 0, 0), .30, 3, (1, 0, 0), .05)]
    return [o, juntar('sogas', S)]


a = farol(); exportar('farol.glb', a); b = [arnes(), argolla()]; exportar('arnes_cola.glb', b); c = poste(); exportar('poste_farol.glb', [c]); d = percha(); exportar('percha_gekko.glb', [d]); e = armadura(); exportar('armadura_gekko.glb', e)
# el .blend para abrir y mirar: los colores aproximan los del juego, y cada cosa en su lugar
for n, x in {'puesto': 'e8b25a', 'negro_laca': '2b2632', 'viga_guardia': '6b4a40', 'tabla_guardia': '8a6252', 'hierro_guardia': '39394a', 'laton': 'd9a83a', 'bambu': '9aa04c', 'soga': 'c9ab62'}.items():
    material(n).diffuse_color = (*[(int(x[i:i+2], 16)/255)**2.2 for i in (0, 2, 4)], 1)
for o in a: o.location = GANCHO; o.scale = (.6,)*3
for o in b: o.location = (3, 0, 0)
d.location = (0, 3.1, 0)
for o in e: o.location = (0, 3.1, ALTURA)
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=AQUI+'/gekko.blend', compress=True)
