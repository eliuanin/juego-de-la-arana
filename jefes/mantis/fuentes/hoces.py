"""Las dos hoces fantasma de la fase 2: salen de la espalda, suben, doblan y caen hacia adelante (dibujo de DrSaper).
Uso: python3 hoces.py CARPETA. Deja hoces.glb. El color y el fuego los pone hoz_fantasma.gdshader.
En el color de cada vértice van: rojo = largo (0 en la espalda, 1 en la punta), verde = 1 en las llamas sueltas, azul = filo."""
import bpy, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from formas import curva, suave
SAL = sys.argv[1]; os.makedirs(SAL, exist_ok=True)
# puntos en la pose agachada; abajo se pasan a la pose quieta del esqueleto, para poder colgarlas del hueso `pecho`
BRAZO = [(.22, .35, 4.45), (.95, 1.75, 5.9), (1.95, 2.95, 8.1), (2.35, 3.05, 10.3)]
HOJA = [(2.35, 3.05, 10.3), (2.60, 1.0, 11.15), (2.55, -1.6, 11.0), (2.25, -3.9, 9.6), (1.75, -5.3, 7.1)]
PIVOTE, INCLINA, BAJA = np.array([0, .4, 3.7]), .20, np.array([0, -.12, -.70])
def quieta(P):
    q = P - BAJA - PIVOTE; c, s = np.cos(-INCLINA), np.sin(-INCLINA); return np.stack([q[:, 0], q[:, 1] * c - q[:, 2] * s, q[:, 1] * s + q[:, 2] * c], 1) + PIVOTE

V, F, C = [], [], []
def lente(c, ancho, afuera, adentro, grosor, lomo, largo, llama):
    """barrido chato: `lomo` es el lado de afuera de la curva; afuera y adentro, cuánto sale a cada lado"""
    k = len(c); m = 12; b = sum(len(x) for x in V); T = np.gradient(c, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
    L = lomo - (lomo * T).sum(1)[:, None] * T; L /= np.linalg.norm(L, axis=1)[:, None]; N = np.cross(T, L); a = np.arange(m) * 2 * np.pi / m
    x = np.cos(a); x = np.sign(x) * np.abs(x) ** 1.0; g = np.sin(a) * (1 - .35 * np.abs(x))
    e = np.where(x > 0, afuera[:, None] * x, adentro[:, None] * x); V.append((c[:, None] + L[:, None] * e[..., None] + N[:, None] * (grosor[:, None] * g)[..., None]).reshape(-1, 3))
    C.append(np.stack([np.repeat(largo, m), np.full(k * m, llama), np.tile(np.clip(-x, 0, 1), k)], 1))
    F.extend((b + i * m + j, b + i * m + (j + 1) % m, b + (i + 1) * m + (j + 1) % m, b + (i + 1) * m + j) for i in range(k - 1) for j in range(m))
    F.append(tuple(b + j for j in range(m))[::-1]); F.append(tuple(b + (k - 1) * m + j for j in range(m)))

def lomo_de(c, centro): return c - centro
r = np.random.default_rng(6); centro = np.array([1.6, -.6, 7.6])
for s in (1, -1):
    E = np.array([s, 1, 1]); esc = 1. if s > 0 else .93            # apenas distintas, como en el dibujo
    def pon(P, n): return (curva(P, n) - [0, .35, 4.45]) * esc * E + [0, .35, 4.45]
    n = 34; t = np.linspace(0, 1, n); c = pon(BRAZO, n); w = np.interp(t, [0, .12, .5, .85, 1], [.16, .34, .74, .80, .22])
    lente(quieta(c), w, w, w * .75, .10 + .20 * w, lomo_de(c, centro * E), t * .45, 0)
    n = 64; t = np.linspace(0, 1, n); c = pon(HOJA, n); w = np.interp(t, [0, .06, .30, .60, .85, 1], [.30, .62, .86, .70, .36, .008])
    lente(quieta(c), w, w * .62, w * .95, .04 + .20 * w, lomo_de(c, centro * E), .45 + t * .55, 0)
    # espolón del codo: la esquina en punta del dibujo
    codo = np.array(HOJA[0]); q = pon([codo + [0, -.55, .15], codo + [.05, .25, .55], codo + [.12, 1.05, 1.55]], 14); u = np.linspace(0, 1, 14); lente(quieta(q), u, .50 * (1 - u) + .006, .50 * (1 - u) + .006, .16 * (1 - u) + .006, np.tile(np.array([0., 1, .2]), (14, 1)), .45 + 0 * u, 0)
    # llamas que se desprenden del lomo, hacia atrás y arriba
    for tabla, cuantas, desde, k0, k1 in ((BRAZO, 5, .16, 0, .45), (HOJA, 7, .10, .45, 1.)):
        base = pon(tabla, 100)
        for i in range(cuantas):
            f = desde + (.90 - desde) * (i + r.uniform(.1, .9)) / cuantas; j = int(f * 99); p = base[j]; ta = base[min(j + 1, 99)] - base[max(j - 1, 0)]; ta /= np.linalg.norm(ta)
            o = p - centro * E; o = o - (o @ ta) * ta; o /= np.linalg.norm(o); g = r.uniform(.9, 1.7) * (1 - .45 * f if tabla is HOJA else 1); d = o * .55 - ta * .75 + np.array([0, .25, .35]); d /= np.linalg.norm(d)
            q = curva([p + o * .15, p + o * .55 * min(g, 1.2) - ta * .25, p + o * .55 + d * g * .8, p + o * .50 + d * g * 1.5 + np.array([r.uniform(-.2, .2), .1, .35])], 24); u = np.linspace(0, 1, 24); q = q + np.outer(np.sin(u * 7.5 + r.uniform(0, 6)) * .20 * u ** .8, o); a = r.uniform(.26, .40) * (1 - u) ** .8 * (.75 + .25 * np.cos(u * 9)) + .004
            lente(quieta(q), u, a, a, a * .30, np.tile(o * .6 + ta, (24, 1)), k0 + (k1 - k0) * f + 0 * u, 1)
v = np.concatenate(V); col = np.concatenate(C)
bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new('hoces'); me.from_pydata(v.tolist(), [], F); o = bpy.data.objects.new('hoces', me); bpy.context.scene.collection.objects.link(o)
import bmesh
b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
me.color_attributes.new('Color', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', np.c_[col, np.ones(len(col))].astype(np.float32).ravel()); me.color_attributes.render_color_index = 0
print('hoces', sum(len(p.vertices) - 2 for p in me.polygons), 'triángulos')
bpy.ops.export_scene.gltf(filepath=SAL + '/hoces.glb', export_format='GLB', export_vertex_color='ACTIVE', export_yup=True)
