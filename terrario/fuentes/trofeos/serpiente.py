"""Lo que deja Kiyohime, hecho en Blender: el mono de su obi para la arana, el resto del obi doblado sobre la vara, la percha de
kimonos donde queda, y el campanario chico donde cuelga su campana (que es la de la pelea, juego/jefes/serpiente/campana.glb).
Tambien pinta la tela. Uso: python serpiente.py   (necesita bpy, scipy y pillow; escribe en juego/trofeos y serpiente.blend aca al lado)
Ejes de Blender: Z arriba, el frente mira a -Y. El nombre de cada material es el que viste EstiloMundo; "tela" es la del obi y
la pone el juego. Lo que viene de piezas_kiyohime.py esta en los ejes de Godot."""
import bpy, os, sys
import numpy as np
from math import pi, sin, cos
from PIL import Image, ImageDraw
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(AQUI+'/../../..'); SALIDA = RAIZ+'/juego/trofeos/'
sys.path.insert(0, RAIZ+'/jefes/serpiente/fuentes')
import piezas_kiyohime as K
bpy.ops.wm.read_factory_settings(use_empty=True)


# ---- la tela: el mismo dibujo de escamas del obi de ella, con dos hileras para que se lea de chico

def pintar():
    G = 4; w, h = 512*G, 256*G; im = Image.new('RGB', (w, h), '#1a9e8c'); d = ImageDraw.Draw(im); b = h*.13
    for y0, s in ((0, 1), (h, -1)):
        d.rectangle(sorted_caja(0, y0, w, y0+s*b), fill='#0f5b56'); d.rectangle(sorted_caja(0, y0+s*b*.42, w, y0+s*b*.72), fill='#f4a765')
    alto = (h-2*b)/2; lado = w/4
    for fila in range(2):
        y = b+alto*fila
        for i in range(-1, 5):
            x = lado*(i+.5*fila); d.polygon([(x+lado*.05, y+alto*.97), (x+lado*.95, y+alto*.97), (x+lado*.5, y+alto*.07)], fill='#d97c41')
    im.resize((512, 256), Image.LANCZOS).save(SALIDA+'obi_tela.png')
def sorted_caja(x0, y0, x1, y1): return [x0, min(y0, y1), x1, max(y0, y1)]


# ---- ayudas

def material(n): return bpy.data.materials.get(n) or bpy.data.materials.new(n)

def objeto(V, F, mat, UV=None, liso=True, bisel=0.):
    me = bpy.data.meshes.new(mat); me.from_pydata([tuple(map(float, v)) for v in V], [], [tuple(map(int, f)) for f in F]); me.materials.append(material(mat))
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

CARAS = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
def caja(c, h, mat, bisel=.04):
    c = np.array(c, float); V = [c+np.array((x*h[0], y*h[1], z*h[2])) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    k = int(np.argmax(h)); o = [i for i in range(3) if i != k]
    return objeto(V, CARAS, mat, [(V[i][k]*.25, (V[i][o[0]]+V[i][o[1]])*.3) for f in CARAS for i in f], False, bisel)

def soga(c, r, vueltas=3, eje=(0, 0, 1), grueso=.035):
    e = np.array(eje, float); e /= np.linalg.norm(e); u = np.cross(e, (0, 1, 0) if abs(e[1]) < .9 else (1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(e, u); t = np.linspace(0, 2*pi*vueltas, 20*vueltas)
    return tubo([np.array(c)+r*(u*cos(x)+v*sin(x))+e*grueso*1.9*(x/(2*pi)-vueltas/2) for x in t], grueso, 'soga', 6, (.8, .2))

def juntar(nombre, os_):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_: o.select_set(True)
    bpy.context.view_layer.objects.active = os_[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = o.data.name = nombre
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0004); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    o.select_set(False); return o

def exportar(archivo, os_):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=SALIDA+archivo, export_format='GLB', use_selection=True, export_materials='EXPORT', export_image_format='NONE', export_animations=False)
    print('LISTO', archivo, {o.name: sum(len(p.vertices)-2 for p in o.data.polygons) for o in os_})

def pieza(p, escala):
    """una pieza de piezas_kiyohime.py, de los ejes de Godot a los de Blender"""
    V = p.v*escala; return objeto(np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1), p.f, 'tela', p.uv[p.f.ravel()])


# ---- el mono: los dos lazos y el nudo, como los de ella. El origen es el nudo; en la arana va parado sobre el abdomen

LAZO = .235
def mono():
    X, Y, Z = np.eye(3); P = []; f = K.campana
    for s in (1, -1):
        puntos = [(s*.15, .05, .10), (1.35*s, .95, .50), (2.60*s, 1.50, .40), (3.10*s, .95, .02), (2.60*s, .30, -.38), (1.35*s, .05, -.40), (s*.15, -.06, -.10)]
        ancho = [Z*.55, Z*.95+Y*.10, Z*1.10+Y*.18, Z*1.12+Y*.15, Z*1.05, Z*.85, Z*.52]
        P += K.cinta(puntos, ancho, 44, lambda t: .10*f(t, 0, .16)+.10*f(t, 1, .16)+.018, lambda t: {'x': np.ones(len(t))}, 1.1)
    n, k = 12, 20; t, a = np.meshgrid(np.linspace(0, pi, n), np.linspace(0, 2*pi, k), indexing='ij'); c = lambda x: np.sign(x)*np.abs(x)**.75
    v = np.stack([c(np.sin(t)*np.cos(a))*.50, c(np.cos(t))*.50+.05, c(np.sin(t)*np.sin(a))*.70], -1).reshape(-1, 3); P.append(K.Pieza(v, K.grilla(n, k), np.stack([a/pi, t/pi], -1), 'x'))
    return juntar('mono', [pieza(p, LAZO) for p in P])

# ---- el resto del obi, para la percha: en ella el mono va acostado, mirando al frente, asi que aca "abajo" es +Y de Blender...
# Se arma en los ejes de la percha y se pasa a los del nudo. VARA y TAMANO estan tambien en percha_obi.gd

VARA, TAMANO, ALTO_VARA = np.array((0, -.16, 2.05)), 1.35, 2.18
def pano():
    """dos caidas de tela dobladas sobre la vara, una mas larga que la otra"""
    P = []
    for x0, medio, largo, atras in ((-.42, .30, 1.45, 1.0), (.40, .30, 1.12, 1.3)):
        q = np.linspace(0, 1, 40); L = largo+atras+.25; s = q*L; r = .085
        def lugar(s):
            if s < largo: return (-r-.02*sin(s*3), ALTO_VARA-largo+s)
            if s < largo+.25: a = (s-largo)/.25*pi; return (-r*cos(a), ALTO_VARA+r*sin(a))
            return (r, ALTO_VARA-(s-largo-.25))
        C = np.array([lugar(v) for v in s]); b = np.linspace(-1, 1, 11); V, UV = [], []
        for cara in (0, 1):
            for (y, z), v in zip(C, s):
                fuera = np.array((y, z-ALTO_VARA if z > ALTO_VARA else 0.)); fuera = fuera/max(np.linalg.norm(fuera), 1e-6)*(.018*cara)
                for e in b: V.append((x0+e*medio, y+fuera[0]+.012*sin(e*7+v*2)*np.sign(y), z+fuera[1])); UV.append((v/1.2, e*.5+.5))
        n, k = len(s), len(b); g = K.grilla(n, k); F = [tuple(f) for f in g]+[tuple(f[::-1]+n*k) for f in g]
        for i in range(n-1):
            for j in (0, k-1): a = i*k+j; F.append((a, a+k, a+k+n*k, a+n*k))
        for i in (0, n-1):
            for j in range(k-1): a = i*k+j; F.append((a, a+1, a+1+n*k, a+n*k))
        P.append(objeto(V, F, 'tela', [UV[i % (n*k)] for f in F for i in f]))
    o = juntar('pano', P); V = (np.array([v.co[:] for v in o.data.vertices])-VARA)/TAMANO
    # en la percha el nudo gira un cuarto de vuelta sobre X (percha_obi.gd): se deshace aca
    o.data.vertices.foreach_set('co', np.stack([V[:, 0], V[:, 2], -V[:, 1]], 1).ravel().copy()); o.data.update(); return o


# ---- la percha de kimonos

def percha_obi():
    P = []
    for s in (-1, 1):
        P.append(caja((s*1.15, 0, .07), (.09, .46, .07), 'negro_laca', .03)); P.append(caja((s*1.15, 0, 1.14), (.065, .065, 1.08), 'negro_laca', .02))
        P.append(caja((s*1.15, 0, .20), (.10, .16, .07), 'negro_laca', .02))
        for z in (.36, 2.02): P.append(caja((s*1.15, 0, z), (.08, .08, .035), 'laton', .01))
        P.append(tubo([(s*x, 0, ALTO_VARA+.02) for x in (1.50, 1.53, 1.62, 1.65)], [.055, .085, .085, .055], 'laton', 10))
    P.append(tubo([(-1.52, 0, ALTO_VARA), (1.52, 0, ALTO_VARA)], .065, 'negro_laca', 10)); P.append(caja((0, 0, .55), (1.15, .035, .055), 'negro_laca', .015))
    return juntar('percha_obi', P)


# ---- el campanario. MEDIO y ALTURA estan tambien en casa.tscn; la campana cuelga CUELGA mas abajo (campana_colgada.gd)

MEDIO, ALTURA, CUELGA = 2.7, 6.6, .35
def campanario():
    P = []
    for s in (-1, 1):
        P.append(caja((s*MEDIO, 0, .16), (.46, .46, .18), 'canto_gris_oscuro', .06)); P.append(caja((s*MEDIO, 0, (ALTURA+.9)/2), (.24, .24, (ALTURA+.9)/2), 'viga_guardia', .04))
        for z in (.62, 3.1, ALTURA-.55): P.append(caja((s*MEDIO, 0, z), (.275, .275, .08), 'bronce_viejo', .02))
        P.append(tubo([(s*(MEDIO-.12), 0, ALTURA-1.25), (s*(MEDIO-.95), 0, ALTURA-.12)], .10, 'viga_guardia', 8)); P.append(caja((s*(MEDIO+.62), 0, ALTURA), (.08, .25, .27), 'bronce_viejo', .02))
    P.append(caja((0, 0, ALTURA), (MEDIO+.62, .20, .22), 'viga_guardia', .04))
    # el techo, curvo y de cobre verde, con las puntas para arriba
    n = 24; x = np.linspace(-1, 1, n+1)*(MEDIO+1.15); sube = .34*np.abs(np.linspace(-1, 1, n+1))**3
    for s in (-1, 1):
        q = np.linspace(0, 1, 7); V = [(a, s*1.15*b, ALTURA+1.62+u-.78*b**.75+g) for g in (0, -.09) for a, u in zip(x, sube) for b in q]; k = len(q); m = (n+1)*k
        F = [(i*k+j, i*k+j+1, (i+1)*k+j+1, (i+1)*k+j) for i in range(n) for j in range(k-1)]; F += [tuple(c+m for c in f[::-1]) for f in F]
        F += [(i*k+k-1, (i+1)*k+k-1, (i+1)*k+k-1+m, i*k+k-1+m) for i in range(n)]+[(i*k+j, i*k+j+1, i*k+j+1+m, i*k+j+m) for i in (0, n) for j in range(k-1)]; P.append(objeto(V, F, 'cobre_verde'))
        for i in range(1, n, 2): P.append(tubo([(x[i], s*1.15*b, ALTURA+1.66+sube[i]-.78*b**.75) for b in q], .045, 'cobre_borde', 6))
    P.append(tubo([(a, 0, ALTURA+1.68+u) for a, u in zip(x, sube)], .11, 'cobre_borde', 10))
    for s in (-1, 1): P.append(caja((s*MEDIO, 0, ALTURA+1.0), (.20, .20, .45), 'viga_guardia', .03))
    P.append(caja((0, 0, ALTURA+.80), (MEDIO+.4, .13, .13), 'viga_guardia', .03))
    # la soga de la viga al asa de la campana
    P.append(soga((0, 0, ALTURA), .34, 4, (1, 0, 0), .055)); P.append(tubo([(0, 0, ALTURA-.2), (0, 0, ALTURA-CUELGA-.12)], .075, 'soga', 8, (.8, .2)))
    return juntar('percha_serpiente', P)


pintar()
exportar('obi.glb', [mono(), pano()]); exportar('percha_obi.glb', [percha_obi()]); exportar('percha_serpiente.glb', [campanario()])
bpy.ops.wm.save_as_mainfile(filepath=AQUI+'/serpiente.blend', compress=True)
