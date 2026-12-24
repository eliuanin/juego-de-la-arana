"""Terrario base, vacio y por piezas. Uso: python terrario.py CARPETA_CON_TEXTURAS
Medidas: 1 unidad = la misma escala que arana.glb. El piso esta en z=0 y el frente mira a -Y (en glTF/Godot, a +Z)."""
import bpy, sys, numpy as np
from math import pi, sin, cos
out = sys.argv[1]
X, Y, H, B = 26., 17., 11., -1.3       # medio ancho, medio fondo, alto, base del suelo
P = .38                                # grosor de los postes
rng = np.random.default_rng(5)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene

def material(n, rug, metal=0., alfa=False):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']
    i = t.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(f'{out}/{n}.png'); i.image.pack()
    t.links.new(i.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = rug; b.inputs['Metallic'].default_value = metal
    if alfa: t.links.new(i.outputs[1], b.inputs['Alpha']); m.surface_render_method = 'BLENDED'
    return m
M = dict(madera=material('madera', .8), laton=material('laton', .4), tierra=material('tierra', .95),
         capas=material('capas', .95), vidrio=material('vidrio', .05, alfa=True))
m = bpy.data.materials.new('malla'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
b.inputs['Base Color'].default_value = (.035, .024, .030, 1); b.inputs['Roughness'].default_value = .6; M['malla'] = m

class Pieza:
    """junta cajas y cilindros en un solo objeto, con su origen propio"""
    def __init__(s, nombre, origen=(0, 0, 0)):
        s.n, s.o = nombre, np.array(origen, float); s.V, s.F, s.UV, s.mt, s.mats = [], [], [], [], []
    def _mat(s, k):
        if k not in s.mats: s.mats.append(k)
        return s.mats.index(k)
    def caras(s, V, F, UV, k):
        n = len(s.V); s.V += [tuple(np.array(v, float)-s.o) for v in V]; s.F += [tuple(n+i for i in f) for f in F]
        s.UV += [tuple(u) for f in UV for u in f]; s.mt += [s._mat(k)]*len(F)
    def caja(s, a, b, k='madera', bis=.05, esc=(4., 1.)):
        """caja de esquina a hasta b con aristas biseladas; la veta sigue el lado largo"""
        a, b = np.minimum(a, b).astype(float), np.maximum(a, b).astype(float); c, h = (a+b)/2, (b-a)/2
        g = min(bis, h.min()*.45); L = int(np.argmax(h)); off = rng.random(2)
        V = []; ix = {}
        for q in [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]:
            for e in range(3): ix[q, e] = len(V); V.append(c + np.array(q)*(h - g*(np.arange(3) != e)))
        F = []
        for e in range(3):
            i, j = [k_ for k_ in range(3) if k_ != e]
            for sg in (-1, 1):
                f = []
                for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    q = [0]*3; q[e], q[i], q[j] = sg, u, w; f.append(ix[tuple(q), e])
                F.append(f)
            for u in (-1, 1):
                for w in (-1, 1):
                    q0 = [0]*3; q0[i], q0[j] = u, w; q1 = list(q0); q0[e], q1[e] = -1, 1
                    F.append([ix[tuple(q0), i], ix[tuple(q1), i], ix[tuple(q1), j], ix[tuple(q0), j]])
        F += [[ix[q, 0], ix[q, 1], ix[q, 2]] for q in [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]]
        G = []
        for f in F:
            p = np.array([V[i] for i in f]); n = np.cross(p[1]-p[0], p[2]-p[0])
            if n @ (p.mean(0)-c) < 0: f = f[::-1]
            G.append(f)
        o1, o2 = [i for i in range(3) if i != L]
        UV = []
        for f in G:
            p = np.array([V[i] for i in f]); n = np.abs(np.cross(p[1]-p[0], p[2]-p[0])); e = int(np.argmax(n))
            tr = o2 if e == o1 else o1; lg = L if e != L else o2
            UV.append([(v[lg]/esc[0]+off[0], v[tr]/esc[1]+off[1]) for v in p])
        s.caras(V, G, UV, k)
    def cil(s, p, eje, r, l, k='laton', n=16):
        """boton redondo: centro de la base p, direccion eje"""
        d = np.array(eje, float); d /= np.linalg.norm(d); u = np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(d, u)
        V = []
        for t, rr in ((0, r), (l*.6, r), (l, r*.7)): V += [np.array(p)+d*t+rr*(u*cos(a)+w*sin(a)) for a in np.linspace(0, 2*pi, n, endpoint=False)]
        F = [[i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j] for i in range(2) for j in range(n)]+[[2*n+j for j in range(n)]]
        s.caras(V, F, [[(V[i] @ u, V[i] @ w) for i in f] for f in F], k)
    def panel(s, a, b, c, d, k='vidrio'):
        """plano de un solo vidrio, a-b-c-d desde abajo a la izquierda"""
        s.caras([a, b, c, d], [[0, 1, 2, 3]], [[(0, 0), (1, 0), (1, 1), (0, 1)]], k)
    def hacer(s, liso=False):
        me = bpy.data.meshes.new(s.n); me.from_pydata(s.V, [], s.F); me.uv_layers.new(name='UV').data.foreach_set('uv', np.array(s.UV, 'f').ravel())
        for k in s.mats: me.materials.append(M[k])
        me.polygons.foreach_set('material_index', s.mt); me.polygons.foreach_set('use_smooth', [liso]*len(s.F)); me.update(); me.validate()
        o = bpy.data.objects.new(s.n, me); o.location = s.o; sc.collection.objects.link(o); return o

# ---- marco fijo
XO, YO, ZB, ZT = X+P, Y+P, B-.42, H+P          # por fuera
RZ = .22                                       # travesano bajo las puertas
p = Pieza('marco', (0, 0, ZB))
p.caja((-XO-.12, -YO-.12, ZB), (XO+.12, YO+.12, B-.02), bis=.08)
for sx in (-1, 1):
    for sy in (-1, 1): p.caja((sx*X, sy*Y, B-.02), (sx*XO, sy*YO, H))
for sy in (-1, 1): p.caja((-XO, sy*Y, H), (XO, sy*YO, ZT))
for sx in (-1, 1): p.caja((sx*X, -Y, H), (sx*XO, Y, ZT))
p.caja((-X, -Y-.06, RZ), (X, -YO+.06, RZ+.26))
for sx in (-1, 1):                             # patitas y esquineros de laton
    for sy in (-1, 1):
        p.caja((sx*(XO-1.0), sy*(YO-1.0), ZB-.28), (sx*(XO-.05), sy*(YO-.05), ZB+.02), bis=.08)
        for z0, z1, zr in ((ZB-.03, ZB+.75, ZB+.58), (ZT-.75, ZT+.03, ZT-.58)):
            g = .16 if z0 < 0 else .04
            p.caja((sx*(XO-.50), sy*(YO-.50), z0), (sx*(XO+g), sy*(YO+g), z1), 'laton', .06, (1., 1.))
            p.cil((sx*(XO-.17), sy*(YO+g-.01), zr), (0, sy, 0), .075, .05); p.cil((sx*(XO+g-.01), sy*(YO-.17), zr), (sx, 0, 0), .075, .05)
p.hacer()

# ---- vidrios, cada uno suelto para poder ocultarlo segun la camara
y, x = Y+P*.5, X+P*.5
q = Pieza('vidrio_fondo', (0, y, B)); q.panel((X, y, B), (-X, y, B), (-X, y, H), (X, y, H)); q.hacer()
q = Pieza('vidrio_izquierda', (-x, 0, B)); q.panel((-x, Y, B), (-x, -Y, B), (-x, -Y, H), (-x, Y, H)); q.hacer()
q = Pieza('vidrio_derecha', (x, 0, B)); q.panel((x, -Y, B), (x, Y, B), (x, Y, H), (x, -Y, H)); q.hacer()
q = Pieza('vidrio_frente_bajo', (0, -y, B)); q.panel((-X, -y, B), (X, -y, B), (X, -y, RZ), (-X, -y, RZ)); q.hacer()

# ---- puertas del frente: el origen esta en la bisagra, se abren girando sobre Z
z0, z1, w, f = RZ+.29, H-.03, X-.03, .17
for sx, n in ((-1, 'puerta_izquierda'), (1, 'puerta_derecha')):
    q = Pieza(n, (sx*w, -y, z0)); a, b_ = -y-.08, -y+.08
    q.caja((sx*w, a, z0), (sx*(w-f), b_, z1), bis=.035); q.caja((sx*.02, a, z0), (sx*(.02+f), b_, z1), bis=.035)
    for u, v in ((z0, z0+f), (z1-f, z1)): q.caja((sx*(w-f), a, u), (sx*(.02+f), b_, v), bis=.035)
    e, d = sorted((sx*(w-f), sx*(.02+f))); q.panel((e, -y, z0+f), (d, -y, z0+f), (d, -y, z1-f), (e, -y, z1-f))
    q.caja((sx*.05, a-.05, 3.1), (sx*.16, a+.01, 4.1), 'laton', .02, (1, 1)); q.cil((sx*.105, a-.05, 3.6), (0, -1, 0), .11, .22)
    for z in (z0+.9, z1-.9): q.caja((sx*(w-.30), a-.045, z-.28), (sx*(w+.02), a+.01, z+.28), 'laton', .02, (1, 1))
    q.hacer()

# ---- tapa de malla, se saca entera
q = Pieza('tapa', (0, 0, ZT)); t0, t1, tx, ty = ZT+.04, ZT+.24, XO-.12, YO-.12
for s_ in (-1, 1):
    q.caja((-tx, s_*ty, t0), (tx, s_*(ty-.42), t1)); q.caja((s_*tx, -ty+.42, t0), (s_*(tx-.42), ty-.42, t1))
q.caja((-.2, -ty+.42, t0), (.2, ty-.42, t1))
mx, my = int((X-.6)/.5)*.5, int((Y-.5)/.5)*.5   # la malla, repartida desde el centro
for u in np.arange(-mx, mx+.01, .5):
    if abs(u) > .25: q.caja((u-.016, -ty+.4, t0+.08), (u+.016, ty-.4, t0+.11), 'malla', .005)
for u in np.arange(-my, my+.01, .5): q.caja((-tx+.4, u-.016, t0+.05), (tx-.4, u+.016, t0+.08), 'malla', .005)
q.caja((-.9, -.09, t1+.22), (.9, .09, t1+.36), 'laton', .04, (1, 1))
for s_ in (-1, 1): q.caja((s_*.9, -.09, t1-.02), (s_*.74, .09, t1+.30), 'laton', .04, (1, 1))
q.hacer()

# ---- suelo: plano en el centro (z=0) y con lomitas contra los vidrios
nx, ny = int(X*7), int(Y*7); gx, gy = np.linspace(-X, X, nx+1), np.linspace(-Y, Y, ny+1); GX, GY = np.meshgrid(gx, gy)
f = lambda s1, s2: np.sin(GX*s1+GY*.6+s2)*np.cos(GY*s1*1.2-GX*.35+s2*2)
d = np.maximum((np.abs(GX)-X+2.6)/2.6, (np.abs(GY)-Y+2.2)/2.2).clip(0, 1); k = d*d*(3-2*d)
Z = k*(.20+.16*f(.8, .4)+.10*f(1.9, 2.)+.03*f(5., 1.)) + (1-k)*.012*(f(2.3, .7)-1)
Z += k*.12*(GY > 0)
q = Pieza('suelo', (0, 0, 0)); I = lambda i, j: j*(nx+1)+i
V = np.stack([GX, GY, Z], -1).reshape(-1, 3); F = [[I(i, j), I(i+1, j), I(i+1, j+1), I(i, j+1)] for j in range(ny) for i in range(nx)]   # la pintura cubre 26 x 17 y se repite
q.caras(V, F, [[((V[a][0]+X)/26, (V[a][1]+Y)/17) for a in c] for c in F], 'tierra')
lados = [([I(i, 0) for i in range(nx+1)], 0), ([I(nx, j) for j in range(ny+1)], 1), ([I(i, ny) for i in range(nx, -1, -1)], 0), ([I(0, j) for j in range(ny, -1, -1)], 1)]
for n, (L, e) in enumerate(lados):
    T = V[L]; W = np.r_[T, np.c_[T[:, :2], np.full(len(T), B)]]; m_ = len(T); r = np.abs(T[:, e]-T[0, e])/16+n*.37
    F = [[m_+i, m_+i+1, i+1, i] for i in range(m_-1)]
    q.caras(W, F, [[(r[a % m_], (W[a][2]-B)/2) for a in c] for c in F], 'capas')
su = q.hacer(True)
alto = lambda x, y: float(Z[int(np.abs(gy-y).argmin()), int(np.abs(gx-x).argmin())])

# ---- choques para Godot: el sufijo -colonly los convierte en paredes invisibles al importar
cols = []
def choque(n, a, b):
    a, b = np.array(a, float), np.array(b, float); V = [(x, y, z) for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])]
    me = bpy.data.meshes.new(n); me.from_pydata(V, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]); me.update()
    o = bpy.data.objects.new(n, me); sc.collection.objects.link(o); cols.append(o)
choque('choque_fondo-convcolonly', (-X-.5, Y, B), (X+.5, Y+.5, ZT)); choque('choque_frente-convcolonly', (-X-.5, -Y-.5, B), (X+.5, -Y, ZT))
choque('choque_izquierda-convcolonly', (-X-.5, -Y, B), (-X, Y, ZT)); choque('choque_derecha-convcolonly', (X, -Y, B), (X+.5, Y, ZT))
choque('choque_techo-convcolonly', (-X-.5, -Y-.5, H+.2), (X+.5, Y+.5, ZT+.3))
s2 = 1; gi, gj = range(0, nx+1, s2), range(0, ny+1, s2); a_, b2 = len(gi), len(gj)
me = bpy.data.meshes.new('choque_suelo-colonly'); me.from_pydata([V_ for j in gj for V_ in [(gx[i], gy[j], Z[j, i]) for i in gi]], [], [(j*a_+i, j*a_+i+1, (j+1)*a_+i+1, (j+1)*a_+i) for j in range(b2-1) for i in range(a_-1)]); me.update()
o = bpy.data.objects.new('choque_suelo-colonly', me); sc.collection.objects.link(o); cols.append(o)

tot = 0
for o in sc.objects:
    o.data.calc_loop_triangles(); t = len(o.data.loop_triangles); print(f'{o.name:32}{t:7}'); tot += t if o not in cols else 0
print('TRIANGULOS VISIBLES', tot)
bpy.ops.export_scene.gltf(filepath=out+'/terrario.glb', export_format='GLB')
c = bpy.data.collections.new('choques (Godot)'); sc.collection.children.link(c)
for o in cols: sc.collection.objects.unlink(o); c.objects.link(o)
bpy.context.view_layer.layer_collection.children[c.name].hide_viewport = True; c.hide_render = True
bpy.ops.wm.save_as_mainfile(filepath=out+'/terrario.blend', compress=True)
