"""Las perchas donde cuelga lo que deja cada jefe, atras del mueble con su prenda: la del escorpion, de madera y laton;
la del sapo, un torii rojo chico. Y la lengua del sapo, doblada sobre el torii. Uso: python percha.py   (necesita bpy; escribe los .glb en juego/trofeos y percha.blend aca al lado)
Ejes de Blender: Z arriba, el frente mira a -Y. El nombre de cada material es el que viste EstiloMundo."""
import bpy, os
import numpy as np
from math import pi, sin, cos
AQUI = os.path.dirname(os.path.abspath(__file__)); SALIDA = os.path.abspath(AQUI+'/../../../juego/trofeos')+'/'
bpy.ops.wm.read_factory_settings(use_empty=True)
# las mismas medidas estan en juego/trofeos/percha.gd: medio ancho entre postes y alto de la viga de donde cuelga todo
MEDIO, ALTO = 4.9, 7.6


def material(n): return bpy.data.materials.get(n) or bpy.data.materials.new(n)

def objeto(V, F, mat, UV, liso=True, bisel=0.):
    me = bpy.data.meshes.new(mat); me.from_pydata([tuple(map(float, v)) for v in V], [], F); me.materials.append(material(mat))
    me.uv_layers.new().data.foreach_set('uv', np.array(UV, float).ravel()); me.polygons.foreach_set('use_smooth', [liso]*len(F)); me.update()
    o = bpy.data.objects.new(mat, me); bpy.context.scene.collection.objects.link(o)
    if bisel:
        m = o.modifiers.new('b', 'BEVEL'); m.width = bisel; m.segments = 2
        bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='b')
    return o

def tubo(C, R, mat, lados=14, uv=(.25, .35)):
    """palo redondo por los centros C, tapado en las puntas"""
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

def viga(P, medio_y, medio_z, mat, bisel=.05):
    """tabla de seccion cuadrada que sigue los puntos (x, z)"""
    V, F, UV = [], [], []; n = len(P)
    for x, z in P: V += [(x, y, z+h) for y, h in ((-medio_y, -medio_z), (medio_y, -medio_z), (medio_y, medio_z), (-medio_y, medio_z))]
    for i in range(n-1):
        for j in range(4):
            q = (j+1) % 4; F.append((4*i+j, 4*(i+1)+j, 4*(i+1)+q, 4*i+q)); a, b = P[i][0]*.25, P[i+1][0]*.25; UV += [(a, j*.12), (b, j*.12), (b, j*.12+.12), (a, j*.12+.12)]
    F += [(0, 1, 2, 3), (4*n-1, 4*n-2, 4*n-3, 4*n-4)]; UV += [(0, 0), (.1, 0), (.1, .1), (0, .1)]*2
    return objeto(V, F, mat, UV, False, bisel)

def ataduras(x, z, r):
    """vueltas de soga donde la viga cruza el poste"""
    t = np.linspace(0, 8*pi, 97); return tubo(np.c_[x+r*np.cos(t), r*np.sin(t), z+.10*(t/(2*pi)-2)], .055, 'soga', 6, (.8, .2))

def terminar(nombre, P):
    bpy.ops.object.select_all(action='DESELECT')
    for o in P: o.select_set(True)
    bpy.context.view_layer.objects.active = P[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = o.data.name = nombre
    # las caras, todas para afuera
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.export_scene.gltf(filepath=SALIDA+nombre+'.glb', export_format='GLB', use_selection=True, export_materials='EXPORT', export_image_format='NONE', export_animations=False)
    print('LISTO', nombre, sum(len(p.vertices)-2 for p in o.data.polygons)); return o


def percha_escorpion():
    P = []
    for s in (-1, 1):
        x = s*MEDIO
        P.append(tubo([(x, 0, z) for z in (-.1, .3, 2.5, 5., ALTO+.35)], [.30, .27, .23, .23, .22], 'marco'))
        P.append(tubo([(x, 0, z) for z in (ALTO+.33, ALTO+.42, ALTO+.60, ALTO+.72)], [.27, .30, .20, .03], 'laton'))      # el remate
        P.append(tubo([(x, 0, z) for z in (.30, .34, .50, .54)], [.29, .33, .33, .28], 'laton'))
        P.append(viga([(x-.28, .11), (x+.28, .11)], 1.05, .17, 'marco'))                                                  # el pie
        for w in (-1, 1): P.append(tubo([(x, w*.88, .24), (x, w*.12, 1.25)], .10, 'marco', 8))                             # riostras
        P.append(ataduras(x, ALTO, .30))
    P.append(tubo([(x, 0, ALTO+.10*sin((x/6.+1)*pi/2)-.10) for x in np.linspace(-MEDIO-.75, MEDIO+.75, 13)], .20, 'marco'))
    for s in (-1, 1): P.append(tubo([(s*(MEDIO+w), 0, ALTO-.09) for w in (.62, .66, .84, .88)], [.20, .25, .25, .20], 'laton'))
    return terminar('percha_escorpion', P)

def percha_sapo():
    P = []; curva = lambda x, sube: sube*(abs(x)/(MEDIO+1.3))**3
    for s in (-1, 1):
        x = s*MEDIO
        P.append(tubo([(x+s*.10, 0, -.1), (x+s*.09, 0, .5), (x+s*.05, 0, 3.5), (x, 0, ALTO+.35)], [.36, .33, .30, .27], 'laca_torii', 16))
        P.append(tubo([(x+s*.10, 0, z) for z in (-.08, .42, .52)], [.46, .44, .37], 'laca_oscura', 16))
        P.append(viga([(x-.12, ALTO-.95), (x-.12+.24, ALTO-.95)], .16, .26, 'laca_oscura', .03))                           # las cunas
    X = np.linspace(-MEDIO-1.3, MEDIO+1.3, 15)
    P.append(viga([(x, ALTO-.95) for x in (-MEDIO-.75, 0, MEDIO+.75)], .12, .19, 'laca_torii'))                             # el travesano
    P.append(viga([(x*.95, ALTO+.42+curva(x, .32)) for x in X], .26, .16, 'laca_torii'))
    P.append(viga([(x, ALTO+.68+curva(x, .40)) for x in X], .36, .11, 'laca_oscura'))
    P.append(viga([(-.30, ALTO-.27), (.30, ALTO-.27)], .10, .56, 'laca_oscura', .04)); P.append(viga([(-.20, ALTO-.27), (.20, ALTO-.27)], .13, .44, 'laton', .03))
    return terminar('percha_sapo', P)


# ---- la lengua: la misma que lanza el sapo (juego/jefes/sapo/lengua.glb), estirada y doblada sobre el travesano del torii.
# El origen es el centro del travesano. La raiz cae por atras y la punta, por adelante, enroscada para arriba.
ATRAS, RADIO, ADELANTE, ROSCA, VUELTA = .7, .50, 1.9, 3.7, .80*pi

def camino(s):
    """a lo largo s: punto (y, z) del medio de la cinta y su direccion"""
    s = np.asarray(s, float); t = np.linspace(-.5, 14, 6000); arco = pi*RADIO; baja = ATRAS+arco+ADELANTE
    k = np.where((t > ATRAS) & (t < ATRAS+arco), 1/RADIO, 0.)                                    # la vuelta sobre el travesano
    q = np.clip((t-baja)/ROSCA, 0, None); k = k-np.where((q > 0) & (q < 1), 2*VUELTA/ROSCA*q, 0.)   # la rosca de la punta, cada vez mas cerrada
    a = pi/2+np.r_[0, np.cumsum(k[1:]*np.diff(t))]                                               # arranca subiendo
    y, z = [np.r_[0, np.cumsum(f(a[1:])*np.diff(t))] for f in (np.cos, np.sin)]
    i = np.searchsorted(t, 0); j = np.searchsorted(t, ATRAS); y += RADIO-y[j]; z -= z[j]
    return [np.interp(s, t, f) for f in (y, z, a)]

def lengua():
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=SALIDA+'../jefes/sapo/lengua.glb'); nuevos = [o for o in bpy.data.objects if o not in antes]
    largo = ATRAS+pi*RADIO+ADELANTE-.6; P = []                                                    # lo que mide el tallo; despues va la punta
    for n in ('tallo', 'punta'):
        me = next(o for o in nuevos if o.type == 'MESH' and o.name.startswith(n)).data; V = np.array([v.co[:] for v in me.vertices]); arriba = np.array([v.normal.z for v in me.vertices])
        s = -V[:, 1]*(largo if n == 'tallo' else 1)+(0 if n == 'tallo' else largo); y, z, a = camino(s); alto = V[:, 2]
        W = np.stack([V[:, 0], y+alto*np.sin(a), z-alto*np.cos(a)], 1); F = [tuple(p.vertices) for p in me.polygons]; ix = [i for f in F for i in f]
        o = objeto(W, F, 'lengua', np.c_[np.array([me.uv_layers[0].data[l].uv[0] for p in me.polygons for l in p.loop_indices]), 1-s[ix]/3.3])   # el dibujo sigue de corrido: 3,3 por vuelta
        o.data.uv_layers.new(name='lado').data.foreach_set('uv', np.c_[arriba[ix], np.zeros(len(ix))].ravel()); P.append(o)      # que cara mira afuera, para lengua_colgada.gd
    for o in nuevos: bpy.data.objects.remove(o)
    print('lengua: baja hasta', round(min(v.co.z for o in P for v in o.data.vertices), 2))
    return terminar('lengua_colgada', P)


a = percha_escorpion(); b = percha_sapo(); b.location = (0, 6, 0); c = lengua(); c.location = (0, 6, ALTO-.95)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=AQUI+'/percha.blend', compress=True)
