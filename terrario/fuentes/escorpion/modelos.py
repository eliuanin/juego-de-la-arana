"""Modelos del terrario del escorpion y su sombrero. Uso: python modelos.py CARPETA_TERRARIO CARPETA_ESCORPION
Necesita bpy y scikit-image. Todo en ejes de Godot (Y arriba); se pasa a ejes de Blender al armar cada malla.
Las piezas son solo lo que se ve: los choques son las cajas de arena_desierto.tscn, y cada pieza copia su medida.
El nombre del material es el del .tres que le pone vestuario.gd."""
import bpy, bmesh, sys, numpy as np
from math import pi, sin, cos
from mathutils import noise, Vector
from skimage.measure import marching_cubes
terr, esco = sys.argv[1:3]
rng = np.random.default_rng(7)
X, Z, ALTO = 26., 21., 18.      # medio ancho, medio fondo y alto de la arena
TOTAL = 0


class Malla:
    def __init__(s): s.V, s.F, s.UV, s.M, s.mats, s.n = [], [], [], [], [], 0
    def sumar(s, V, F, mat, UV=None):
        V = np.asarray(V, float)
        if mat not in s.mats: s.mats.append(mat)
        s.V.append(V); s.F += [tuple(int(i)+s.n for i in f) for f in F]; s.n += len(V)
        s.UV += UV if UV is not None else [(0, 0)]*sum(len(f) for f in F); s.M += [s.mats.index(mat)]*len(F)
    def tubo(s, C, R, mat, lados=12, tapas=None, uv=(1, 1), giro=0., cerrar=(False, False)):
        """tubo por los centros C; R(i, a) da el radio (ancho, alto) o un numero"""
        C = np.asarray(C, float); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
        arr = np.array([0, 1, 0]) if abs(T[0][1]) < .9 else np.array([0, 0, 1.]); V = []; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
        for i, (c, t) in enumerate(zip(C, T)):
            b = np.cross(t, arr); b /= np.linalg.norm(b); n = np.cross(b, t); arr = n
            for j in range(lados):
                a = 2*pi*j/lados+giro; r = R(i, a); r = (r, r) if np.isscalar(r) else r
                V.append(c+b*cos(a)*r[0]+n*sin(a)*r[1])
        F, UV = [], []
        for i in range(len(C)-1):
            for j in range(lados):
                k = (j+1) % lados; F.append((i*lados+j, i*lados+k, (i+1)*lados+k, (i+1)*lados+j)[::-1])
                UV += [(L[i]*uv[0], j/lados*uv[1]), (L[i]*uv[0], (j+1)/lados*uv[1]), (L[i+1]*uv[0], (j+1)/lados*uv[1]), (L[i+1]*uv[0], j/lados*uv[1])][::-1]
        s.sumar(V, F, mat, UV)
        for e, m in enumerate(tapas or cerrar):
            if not m: continue
            m = m if isinstance(m, str) else mat; i0 = 0 if e == 0 else (len(C)-1)*lados; A = np.array(V[i0:i0+lados])
            f = tuple(range(lados)); u = [(.5+.46*cos(2*pi*j/lados), .5+.46*sin(2*pi*j/lados)) for j in range(lados)]
            s.sumar(A, [f if e == 0 else f[::-1]], m, u if e == 0 else u[::-1])
    def caja(s, a, b, mat, esc=5., bis=.06):
        a, b = np.minimum(a, b).astype(float), np.maximum(a, b).astype(float); L = int(np.argmax(b-a)); off = rng.random(2)
        me = bpy.data.meshes.new('t'); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts: v.co = Vector((a+b)/2+np.array(v.co)*(b-a))
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bis, (b-a).min()*.4), segments=1, affect='EDGES')
        V = [tuple(v.co) for v in bm.verts]; F = [[v.index for v in f.verts] for f in bm.faces]; UV = []
        for f in bm.faces:
            e = int(np.argmax(np.abs(f.normal))); lg = L if e != L else (L+1) % 3; tr = 3-e-lg
            UV += [(v.co[lg]/esc+off[0], v.co[tr]/(esc*.5)+off[1]) for v in f.verts]
        bm.free(); s.sumar(V, F, mat, UV)
    def campo(s, f, a, b, paso, mat, caras=None):
        """superficie donde f(x, y, z) cruza 0 (negativo adentro)"""
        ejes = [np.arange(a[i]-2*paso, b[i]+3*paso, paso) for i in range(3)]; G = np.meshgrid(*ejes, indexing='ij')
        V, F, _, _ = marching_cubes(f(*G), 0., spacing=(paso,)*3); V += [e[0] for e in ejes]
        me = bpy.data.meshes.new('t'); me.from_pydata(V.tolist(), [], F.tolist()); o = bpy.data.objects.new('t', me); bpy.context.scene.collection.objects.link(o)
        if caras and len(F) > caras:
            m = o.modifiers.new('d', 'DECIMATE'); m.ratio = caras/len(F)
        me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); V = np.array([v.co for v in me.vertices]); F = [tuple(p.vertices) for p in me.polygons]
        # que miren para afuera
        p = V[list(F[len(F)//2])]; n = np.cross(p[1]-p[0], p[2]-p[0]); c = p.mean(0); h = n/np.linalg.norm(n)*paso*.6
        q = lambda v: float(f(*[np.array([[[k]]]) for k in v])[0, 0, 0])
        if q(c+h) < q(c-h): F = [t[::-1] for t in F]
        s.sumar(V, F, mat); bpy.data.objects.remove(o)
    def guardar(s, ruta, choques=(), choque_malla=None):
        """choques: listas de puntos (de bulto()); cada una sale como un choque macizo. choque_malla: (V, F) para el
        que no es macizo, como un medano. Godot arma los cuerpos solo, por el final del nombre."""
        global TOTAL
        bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
        n = ruta.split('/')[-1]; me = bpy.data.meshes.new(n); V = np.concatenate(s.V)
        me.from_pydata(np.c_[V[:, 0], -V[:, 2], V[:, 1]].tolist(), [], s.F)
        for m in s.mats: me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        uv = me.uv_layers.new(); uv.data.foreach_set('uv', np.array([(u, 1-v) for u, v in s.UV]).ravel())
        me.polygons.foreach_set('material_index', s.M); me.polygons.foreach_set('use_smooth', [True]*len(s.F)); me.update()
        o = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(o); me.calc_loop_triangles(); t = len(me.loop_triangles); TOTAL += t
        for i, P in enumerate(choques):
            bm = bmesh.new(); vs = [bm.verts.new((p[0], -p[2], p[1])) for p in P]; r = bmesh.ops.convex_hull(bm, input=vs)
            bmesh.ops.delete(bm, geom=list({v for v in r['geom_interior']+r['geom_unused'] if isinstance(v, bmesh.types.BMVert)}), context='VERTS')
            c = bpy.data.meshes.new(f'c{i}'); bm.to_mesh(c); bm.free(); bpy.context.scene.collection.objects.link(bpy.data.objects.new(f'choque{i}-convcolonly', c))
        if choque_malla:
            c = bpy.data.meshes.new('c'); W = np.asarray(choque_malla[0], float); c.from_pydata(np.c_[W[:, 0], -W[:, 2], W[:, 1]].tolist(), [], choque_malla[1])
            bpy.context.scene.collection.objects.link(bpy.data.objects.new('choque-colonly', c))
        bpy.ops.export_scene.gltf(filepath=ruta+'.glb', export_format='GLB', export_materials='EXPORT'); print(f'{n:16}{t:7}')


def bulto(P, giro=0., aprieta=97., lados=8, chanfle=False, piso=None):
    """el choque de una parte: el prisma de "lados" costados parejos, chato arriba y abajo, que mejor la envuelve.
    Con pocos planos y rectos la arana trepa y se para sin temblar. aprieta: que porcentaje de los puntos deja adentro"""
    from scipy.spatial import HalfspaceIntersection
    P = np.asarray(P, float); D = [np.array([cos(a), 0, sin(a)]) for a in giro+np.arange(lados)*2*pi/lados]+[np.array([0, 1., 0]), np.array([0, -1., 0])]
    if chanfle: D += [np.array([cos(a), 1, sin(a)])/2**.5 for a in giro+np.arange(4)*pi/2]
    d = np.array([np.percentile(P@n, aprieta) for n in D])
    if piso is not None: d[lados+1] = -piso
    # el punto mas adentro, para que la cuenta no falle
    from scipy.optimize import linprog
    A = np.array(D); r = linprog([0, 0, 0, -1], A_ub=np.c_[A, np.ones(len(A))], b_ub=d, bounds=[(None, None)]*3+[(0, None)])
    return HalfspaceIntersection(np.c_[A, -d], r.x[:3]).intersections


def ruidos(esc, sem=0.):
    """ruido 3D barato: suma de senos cruzados"""
    k = np.random.default_rng(int(sem*10)+1); W = k.normal(0, 1, (7, 3))/esc; P = k.uniform(0, 6.28, 7)
    return lambda x, y, z: sum(np.sin(w[0]*x+w[1]*y+w[2]*z+p) for w, p in zip(W, P))/7
def caja_r(x, y, z, c, h, r):
    q = [np.abs(v-c[i])-h[i]+r for i, v in enumerate((x, y, z))]
    return np.sqrt(sum(np.maximum(k, 0)**2 for k in q))+np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0)-r
def capas(y, sem, paso=.62):
    """escalones de roca sedimentaria: cada capa sale distinto"""
    k = np.random.default_rng(int(sem)+40); t = y/paso+.15*np.sin(y*3+sem); i = np.floor(t).astype(int); f = t-i
    a = k.uniform(-.5, .5, 40); return a[(i+15) % 40]+(a[(i+16) % 40]-a[(i+15) % 40])*np.clip((f-.8)/.2, 0, 1)
suave = lambda a, b, k: np.minimum(a, b)-np.maximum(k-np.abs(a-b), 0)**2/(4*k)


# ---- la rama: un tronco seco que cruza de pared a pared (caja de 52.28 x .9 x 3)
def tronco():
    m = Malla(); L = 52.28/2; g = ruidos(3.2, 1); g2 = ruidos(.8, 2)
    xs = np.linspace(-L, L, 120); C = np.c_[xs, np.full(120, -.12), np.zeros(120)]
    def R(i, a):
        x = xs[i]; b = 1+.10*g(np.array(x), cos(a)*2, sin(a)*2)*1.6+.05*sin(a*7+x*.5)+.05*g2(np.array(x), cos(a), sin(a))
        arriba = max(0, sin(a))
        an = abs(cos(a))**.8*np.sign(cos(a))/(cos(a) or 1)       # mas cuadrado: se camina por arriba
        return (1.5*b*an, (.62*(1-arriba)+.57*arriba)*(1+(b-1)*(1-arriba)))
    m.tubo(C, R, 'corteza', 22, ('corte', 'corte'), (1/11, 1))
    for x, lado, al, largo, r in ((-17, 1, -.5, 1.5, .34), (-8.5, -1, -.3, 1.2, .28), (2.5, 1, -.7, 1.7, .36), (11, -1, -.6, 1.4, .3), (19.5, 1, -.35, 1.2, .3)):   # ramas quebradas
        t = np.linspace(0, 1, 6)[:, None]; P = np.array([x, -.2, lado*1.0])+t*np.array([.5*largo, al*largo, lado*largo])+t**2*np.array([.25, .1, 0])
        m.tubo(P, lambda i, a: r*(1.35-.6*i/5)*(1+.1*sin(a*3)), 'corteza', 9, (None, 'corte'), (.12, .35))
    m.guardar(terr+'/tronco')


def medio_tronco():
    """saliente de medio tronco: la cara de arriba aserrada (caja de 5 x .4 x 2.8, pared en -Z)"""
    m = Malla(); n = 16; xs = np.linspace(-2.5, 2.5, 14); g = ruidos(1.3, 5); V = []; N = 12
    for x in xs:
        for j in range(N):
            a = -pi*j/(N-1); b = 1+.10*g(np.array(x), cos(a)*1.5, sin(a)*1.5)
            V.append((x, .2+sin(a)*.62*b, 1.4*cos(a)*(b if 0 < j < N-1 else 1+.03*sin(x*2.3))))
    F, UV = [], []
    for i in range(13):
        for j in range(N-1):
            F.append((i*N+j, i*N+j+1, (i+1)*N+j+1, (i+1)*N+j)); UV += [(i/13*.5, j/(N-1)*.5), (i/13*.5, (j+1)/(N-1)*.5), ((i+1)/13*.5, (j+1)/(N-1)*.5), ((i+1)/13*.5, j/(N-1)*.5)]
    m.sumar(V, F, 'corteza', UV)
    V = np.array(V); A = V[::N]; B = V[N-1::N]; F, UV = [], []
    for i in range(13): F.append((i, i+1, 14+i+1, 14+i)); UV += [(i/13, 0), ((i+1)/13, 0), ((i+1)/13, 1), (i/13, 1)]
    m.sumar(np.r_[A, B], F, 'tabla', UV)
    for i0, dado in ((0, 1), (13*N, 0)):
        P = V[i0:i0+N]; f = tuple(range(N)); u = [(.5+p[2]/1.4*.46, .5-(p[1]-.2)/.62*.46) for p in P]
        m.sumar(P, [f[::-1] if dado else f], 'corte', u[::-1] if dado else u)
    m.guardar(terr+'/medio_tronco')


def laja(n, sem):
    """repisa de piedra (caja de 5 x .4 x 2.8, pared en -Z)"""
    m = Malla(); g = ruidos(1.1, sem); g2 = ruidos(.45, sem+3)
    def f(x, y, z):
        borde = .16*g(x, 0*y, z)*1.6+.07*g2(x, y, z)+.10*np.where(y < -.02, 1, 0)
        d = caja_r(x, y*1., z, (0, -.12, -.5), (2.5, .32, 1.9), .07)+np.maximum(borde, -.05)
        d = np.maximum(d, y-.2)
        return np.maximum(np.maximum(d, -.2-.35*np.clip((.6-z)/2, 0, 1)-.08*g(x, 0*y, z)-y), -1.42-z)
    m.campo(f, (-2.6, -.8, -1.6), (2.6, .3, 1.6), .075, 'roca', 700); m.guardar(terr+'/'+n)


def roca(n, tam, sem):
    """roca de esquina: caja girada 45 grados, solo la parte de adentro del vidrio. El rincon va en 0,0 hacia +X +Z"""
    m = Malla(); g = ruidos(1.6, sem); g2 = ruidos(.6, sem+2); an, al = tam; c = sin(pi/4)
    def f(x, y, z):
        u, v = (x-z)*c, (x+z)*c
        d = caja_r(u, y, v, (0, al/2-1, 0), (an/2-.05, al/2+1, an/2-.05), .3)+.14*capas(y, sem)+.16*g(x, y, z)+.06*g2(x, y, z)-.03
        d = np.maximum(d, y-al)
        return np.maximum(np.maximum(d, -.3-y), np.maximum(.02-x, .02-z))
    k = an/2/c+.4; m.campo(f, (-.2, -.5, -.2), (k, al+.2, k), .14, 'roca', 1500)
    m.guardar(terr+'/'+n)


def cueva():
    """la cuevita: arco de rocas de 9 x 4.4 x 2.8 con la boca de 5.8 x 3.6. Centro del techo en 0, pared en z=-1.4"""
    m = Malla(); g = ruidos(1.5, 3); g2 = ruidos(.55, 9)
    def f(x, y, z):
        y = y+4                                  # piso en 0
        d = caja_r(x, y, z, (0, 2.0, -.8), (4.3+.14*np.clip(4-y, 0, 4), 2.0, 1.7), .4)
        k = np.random.default_rng(12)
        for i, (bx, by, bz, r) in enumerate(((-4.5, .8, .7, 1.45), (4.6, .7, .8, 1.4), (-4.2, 2.6, .55, 1.15), (4.15, 2.45, .6, 1.2), (-2.75, 3.7, .75, 1.05), (2.6, 3.75, .7, .95),
                (-.75, 4.0, .95, .95), (1.0, 4.05, .9, .8), (-5.5, .35, .1, .85), (5.6, .3, .2, .8), (-3.5, .35, 1.6, .55), (3.7, .3, 1.55, .5))):
            q = k.uniform(-.35, .35, 2); u, w = x-bx+q[0]*(y-by), y-by+q[1]*(x-bx)      # cada piedra, un bloque chanfleado y torcido
            e = np.maximum(np.maximum(np.abs(u)*.92, np.abs(w)*1.12), np.maximum(np.abs(z-bz)*1.1, (np.abs(u)+np.abs(w)+np.abs(z-bz))*.62))-r*.86
            d = np.minimum(d, e)
        d = d+.07*g(x, y, z)+.05*g2(x, y, z)
        boca = np.sqrt((x/(2.85+.12*np.sin(y*2.3)))**2+(np.maximum(y, 0)/(3.35+.18*np.sin(x*1.7)))**2.6)-1
        hueco = np.maximum(boca*1.9+.16*np.clip(.9-z, 0, 3), -1.15-z)     # se angosta hacia el fondo
        d = np.maximum(d, -hueco)
        return np.maximum(np.maximum(np.maximum(d, y-4.4), -.25-y), -1.42-z)
    m.campo(f, (-6.6, -4.4, -1.6), (6.6, .6, 2.4), .12, 'roca', 5200)
    # adentro: negro del todo, con la garganta que se pierde
    m.caja((-3.1, -4, -1.41), (3.1, -.3, -1.05), 'negro', bis=.01)
    m.guardar(terr+'/cueva')


# ---- cactus: costillas de verdad
def costillas(m, C, r, n, punta=True, vuelta=4., por=6):
    C = np.asarray(C, float); k = len(C); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    if punta:
        t = np.linspace(0, 1, 7)[1:]*pi/2; dr = C[-1]-C[-2]; dr /= np.linalg.norm(dr)
        P = [C[-1]+dr*r*sin(a)*.95 for a in t]; rad = [1.]*k+[max(cos(a), .03) for a in t]; C = np.r_[C, P]
    else: rad = [1.]*k
    lad = n*por; i0 = m.n; ini = len(m.UV)
    m.tubo(C, lambda i, a: r*rad[i]*(1-.17*(.5+.5*cos(a*n))**2), 'cactus', lad, None, (1, 1))
    # u: una costilla por cuarto de textura (valle en 0), v: altura
    Lt = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; UV = []
    for i in range(len(C)-1):
        for j in range(lad): UV += [((j+a)/por/4, Lt[i+b]/2.4) for a, b in ((0, 1), (1, 1), (1, 0), (0, 0))]
    m.UV[ini:] = UV
def flor(m, p, r=.2):
    for c in range(2):
        for i in range(6):
            a = 2*pi*(i+c*.5)/6; d = np.array([cos(a), 0, sin(a)]); s = np.array([-sin(a), 0, cos(a)])*.35*r; k = r*(1.25-.35*c)
            m.sumar([p, p+d*k*.6+s+[0, k*(.4+.4*c), 0], p+d*k*1.1+[0, k*(.55+.5*c), 0], p+d*k*.6-s+[0, k*(.4+.4*c), 0]], [(0, 1, 2, 3)], 'petalo')
def cactus():
    m = Malla(); costillas(m, [(0, y, 0) for y in np.linspace(-.1, 2.5, 6)], .42, 9)
    for s, y, al in ((1, 1.0, 1.0), (-1, 1.45, .75)):
        a = np.linspace(-pi/2, 0, 6); costillas(m, [(.3*s, y, 0)]+[(s*(.5+.38*cos(q)), y+.4+.4*sin(q), 0) for q in a]+[(s*.88, y+.4+al, 0)], .24, 7)
    flor(m, np.array([.05, 2.87, 0]), .26); flor(m, np.array([.88, 2.6, .05]), .17); m.guardar(terr+'/cactus_alto')
    m = Malla(); a = np.linspace(-.9, 1.2, 10); r = .68
    C = np.array([(0, .5+.62*sin(q), 0) for q in a]); costi = [cos(q) for q in a]
    m.tubo(C, lambda i, w: r*costi[i]*(1-.14*(.5+.5*cos(w*13))**2), 'cactus', 78, None, (1, 1)); ini = 0
    m.UV = [((j+u)/6/4, C[i+v][1]/2.4) for i in range(9) for j in range(78) for u, v in ((0, 1), (1, 1), (1, 0), (0, 0))]
    m.sumar([(r*costi[-1]*cos(w), C[-1][1], r*costi[-1]*sin(w)) for w in np.linspace(0, 2*pi, 13)[:-1]], [tuple(range(12))[::-1]], 'petalo_oscuro')
    for w in (0.3, 1.6, 2.6, 4.1, 5.2): flor(m, np.array([.2*cos(w), 1.06, .2*sin(w)]), .15)
    m.guardar(terr+'/cactus_bola')
    m = Malla()                                   # nopal: paletas
    def paleta(p, giro, inc, r):
        G = []; F = []; nu, nv = 14, 8
        for i in range(nv+1):
            t = pi*i/nv
            for j in range(nu):
                a = 2*pi*j/nu; G.append((r*.78*sin(t)*cos(a)*(1-.18*cos(t)*-1), r-r*cos(t)*1., r*.17*sin(t)*sin(a)))
        G = np.array(G); F = [(i*nu+j, i*nu+(j+1) % nu, (i+1)*nu+(j+1) % nu, (i+1)*nu+j)[::-1] for i in range(nv) for j in range(nu)]
        c, s = cos(inc), sin(inc); G = G@np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]]).T; c, s = cos(giro), sin(giro); G = G@np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]).T+p
        m.sumar(G, F, 'nopal', [(.5+(G[v]-p)[0]/r*.5, (G[v]-p)[1]/r*.5) for f in F for v in f]); return lambda q: G[(nv-1)*nu+int(q*nu)]
    a = paleta((0, -.1, 0), .2, 0, .62); b = paleta(a(.05)-[0, .12, 0], .5, -.55, .48); c = paleta(a(.45)-[0, .1, 0], -.2, .5, .52); d = paleta(c(.3)-[0, .08, 0], .3, .1, .36); e = paleta((.5, -.1, .35), 1.1, -.35, .42)
    for q in (b(.1), b(.35), d(.2), d(.45)): flor(m, q, .13)
    m.guardar(terr+'/nopal')


def piedra_piso(n, sem, lados):
    """laja chata del piso, de radio 1"""
    m = Malla(); k = np.random.default_rng(sem); a = np.sort(np.linspace(0, 2*pi, lados, endpoint=False)+k.uniform(-.25, .25, lados)); r = k.uniform(.82, 1.04, lados); V = []
    for e, y in ((1.02, -.1), (1., .07), (.90, .12)): V += [(e*q*cos(w), y, e*q*sin(w)) for w, q in zip(a, r)]
    L = lados; m.sumar(V, [(i*L+j, (i+1)*L+j, (i+1)*L+(j+1) % L, i*L+(j+1) % L) for i in range(2) for j in range(L)]+[tuple(range(2*L, 3*L))[::-1]], 'laja'); m.guardar(terr+'/'+n)


def detalles():
    """canto rodado, pastos secos y huesitos contra los vidrios: el centro queda libre para pelear"""
    m = Malla(); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1); B = np.array([v.co for v in bm.verts]); T = [tuple(v.index for v in f.verts) for f in bm.faces]; bm.free()
    def libre(x, z): return not (abs(x) < 5 and z < -Z+4)
    def borde():
        t = rng.random()**1.8*2.6+.25
        return (rng.uniform(-X, X)*.97, rng.choice([-1, 1])*(Z-t)) if rng.random() < .56 else (rng.choice([-1, 1])*(X-t), rng.uniform(-Z, Z)*.97)
    grupos = [borde() for _ in range(34)]
    for gx, gz in grupos:
        for _ in range(int(rng.integers(3, 11))):
            x, z = gx+rng.normal(0, .75), gz+rng.normal(0, .5)
            if not libre(x, z) or abs(x) > X-.15 or abs(z) > Z-.15: continue
            r = min(rng.gamma(2.2, .075)+.06, .5); V = B*(1+rng.uniform(-.17, .17, (12, 1)))*[r*rng.uniform(.9, 1.4), r*.7, r]; g = rng.uniform(0, 6.28); c, s = cos(g), sin(g)
            m.sumar(V@np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])+[x, r*.28, z], T, rng.choice(['canto', 'canto_claro', 'canto_oscuro'], p=[.5, .2, .3]))
    for _ in range(26):                                                    # matas de pasto seco
        x, z = borde()
        if not libre(x, z): continue
        for k in range(int(rng.integers(7, 13))):
            a = rng.uniform(0, 6.28); al = rng.uniform(.5, 1.25); d = np.array([cos(a), 0, sin(a)]); s = np.array([-sin(a), 0, cos(a)])*.05; p = np.array([x, -.05, z])+d*rng.uniform(0, .14); ab = rng.uniform(.25, .7)
            q = p+d*ab*.35*al+[0, al*.62, 0]; u = p+d*ab*al+[0, al*.92, 0]
            m.sumar([p-s, p+s, q+s*.8, q-s*.8, u], [(0, 1, 2, 3), (3, 2, 4)], 'pasto')
    m.guardar(terr+'/detalles')


def craneo():
    """craneo de lagartija, mira a +Z, de 1.7 de largo; al lado, un par de costillas"""
    m = Malla(); g = ruidos(.35, 4)
    def f(x, y, z):
        an = .50-.30*np.clip((z+.2)/1.1, 0, 1); al = .34-.16*np.clip((z+.1)/1.0, 0, 1)
        d = (np.sqrt((x/an)**2+((y-.30)/al)**2+(np.maximum(np.abs(z-.05)-.45, 0)/.42)**2)-1)*.3
        for s in (-1, 1):
            d = np.maximum(d, -(np.sqrt(((x-s*.32)/.9)**2+(y-.44)**2+(z+.02)**2)-.21))        # ojos
            d = np.maximum(d, -(np.sqrt(((x-s*.36)/.8)**2+(y-.36)**2+((z+.52)/1.2)**2)-.13))
            d = np.maximum(d, -(np.sqrt((x-s*.10)**2+(y-.36)**2+(z-.80)**2)-.055))
        d = np.maximum(d, -np.maximum(np.abs(y-.17+.02*np.sin(z*30))-.022, .1-z))               # la boca
        return np.maximum(d+.012*g(x, y, z), .02-y)
    m.campo(f, (-.7, -.1, -.95), (.7, .75, 1.15), .042, 'hueso', 1700)
    for s in (-1, 1):                              # el negro de las cuencas y la nariz
        for c, r in (((s*.27, .42, -.02), (.17, .19, .19)), ((s*.30, .34, -.50), (.13, .12, .14)), ((s*.095, .33, .78), (.05, .05, .06))):
            b = np.linspace(-1, 1, 7); m.tubo([(c[0], c[1], c[2]+r[2]*q) for q in b], lambda i, w: (r[0]*max(.05, 1-b[i]**2)**.5, r[1]*max(.05, 1-b[i]**2)**.5), 'negro', 10)
    m.caja((-.13, .155, .14), (.13, .185, .74), 'negro', bis=.01)
    for k in range(4):
        a = np.linspace(0, 2.5, 9); r = .42-.05*k; m.tubo([(1.15+r*cos(q)*.9, r*sin(q)-.03, -.5+k*.34+.08*sin(q)) for q in a], lambda i, w: .05*(1-.75*i/8), 'hueso', 6)
    m.tubo([(.72, .05, -.75), (.70, .07, 0), (.74, .05, .85)], lambda i, w: .07*(1+.2*sin(i*3)), 'hueso', 6, cerrar=(True, True)); m.guardar(terr+'/craneo')


def marco():
    """la madera del terrario y la mesa donde apoya"""
    m = Malla(); g = .55; x, z = X+1.1, Z+1.1
    for sx in (-1, 1):
        for sz in (-1, 1): m.caja((sx*(X+.45), -2.2, sz*(Z+.45)), (sx*(X+1.75), ALTO+1.0, sz*(Z+1.75)), 'marco')
    for sz in (-1, 1):
        m.caja((-X-.45, -2.2, sz*(Z+.62)), (X+.45, -.02, sz*(Z+1.6)), 'marco'); m.caja((-X-.45, ALTO+.05, sz*(Z+.62)), (X+.45, ALTO+.95, sz*(Z+1.6)), 'marco')
    for sx in (-1, 1):
        m.caja((sx*(X+.62), -2.2, -Z-.45), (sx*(X+1.6), -.02, Z+.45), 'marco'); m.caja((sx*(X+.62), ALTO+.05, -Z-.45), (sx*(X+1.6), ALTO+.95, Z+.45), 'marco')
    m.guardar(terr+'/marco'); m = Malla()
    for i in range(9): m.caja((-64, -4.0, -49.5+i*11+.06), (64, -2.2, -38.5+i*11-.06), 'marco', 26., .12)
    m.guardar(terr+'/mesa')


def lampara():
    """lampara de calor: campana de chapa con el foco adentro (cilindro de radio 1.6 y alto 1.6)"""
    m = Malla(); n = 20; perf = [(.30, 1.0), (.34, .62), (.62, .55), (1.0, .30), (1.36, -.12), (1.60, -.62), (1.72, -.66), (1.72, -.76), (1.54, -.74), (1.28, -.16), (.9, .22), (.3, .42)]
    V = [(r*cos(a), y, r*sin(a)) for r, y in perf for a in np.linspace(0, 2*pi, n, endpoint=False)]
    q = lambda i, j: (i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j)
    m.sumar(V, [q(i, j) for i in range(8) for j in range(n)], 'chapa'); m.sumar(V, [q(i, j) for i in range(8, 11) for j in range(n)], 'brasa')
    P = [(.02, -.80), (.42, -.68), (.62, -.36), (.52, 0), (.3, .3)]; V = [(r*cos(a), y, r*sin(a)) for r, y in P for a in np.linspace(0, 2*pi, 14, endpoint=False)]
    m.sumar(V, [(i*14+j, (i+1)*14+j, (i+1)*14+(j+1) % 14, i*14+(j+1) % 14)[::-1] for i in range(4) for j in range(14)], 'foco')
    for a in range(3): w = 2*pi*a/3; m.tubo([(1.66*cos(w), -.7, 1.66*sin(w)), (.9*cos(w), .75, .9*sin(w)), (.1*cos(w), 1.15, .1*sin(w))], lambda i, b: .045, 'chapa', 5)
    m.guardar(terr+'/lampara')


# Dónde va puesto, en ejes del hueso "cuerpo" (x costado, y adelante, z arriba). Es el mismo SOMBRERO de modelo_escorpion.gd.
SOMBRERO_LUGAR, SOMBRERO_ESCALA, SOMBRERO_ATRAS, SOMBRERO_LADO = (.04, .82, .50), .74, .27, .17
def al_sombrero(p):
    """un punto en ejes del hueso, llevado a los del sombrero"""
    rx = lambda t: np.array([[1, 0, 0], [0, cos(t), -sin(t)], [0, sin(t), cos(t)]])
    c, s = cos(SOMBRERO_LADO), sin(SOMBRERO_LADO); g = rx(pi/2+SOMBRERO_ATRAS)@np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    return g.T@(np.asarray(p, float)-SOMBRERO_LUGAR)/SOMBRERO_ESCALA
def sombrero():
    """kasa de paja de ronin, puesto: copa honda, ala pareja apenas gastada, vincha que apoya en la cabeza y barbijo. Eje en Y, radio 1"""
    m = Malla(); n = 64; perf = [(0, .66), (.06, .645), (.16, .565), (.30, .435), (.46, .30), (.64, .175), (.82, .07), (.94, .012), (1.0, -.03)]
    def p(r, y, a, e=0.):
        mord = .10*np.exp(-((a-5.6)/.10)**2)+.06*np.exp(-((a-3.6)/.08)**2)
        rr = r*(1-mord*max(0, (r-.7)/.3)); rr += .012*sin(a*32)*(r > .93)
        return (rr*cos(a), y+e+r**2*(.018*sin(2*a+.6)+.014*sin(3*a+2)), rr*sin(a))
    A = np.linspace(0, 2*pi, n, endpoint=False); k = len(perf)
    for e, inv in ((0., False), (-.035, True)):
        V = [p(r, y, a, e) for r, y in perf for a in A]; F, UV = [], []
        for i in range(k-1):
            for j in range(n):
                f = (i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j); u = [(j/n, perf[i][0]), ((j+1)/n, perf[i][0]), ((j+1)/n, perf[i+1][0]), (j/n, perf[i+1][0])]
                F.append(f if not inv else f[::-1]); UV += u if not inv else u[::-1]
        m.sumar(V, F, 'paja' if not inv else 'paja_abajo', UV)
    V1, V2 = [p(1, -.03, a) for a in A], [p(1, -.03, a, -.035) for a in A]; m.sumar(V1+V2, [(j, (j+1) % n, n+(j+1) % n, n+j) for j in range(n)], 'paja_abajo')
    k2 = np.random.default_rng(3)
    for a in np.r_[k2.uniform(0, 6.28, 9), k2.normal(5.6, .12, 4)]:       # hebras sueltas
        b = np.array(p(.97, -.02, a, -.01)); d = np.array([cos(a+k2.normal(0, .35)), k2.uniform(-.5, .1), sin(a+k2.normal(0, .35))])*k2.uniform(.05, .11); s = np.array([-sin(a), 0, cos(a)])*.012
        m.sumar([b-s, b+s, b+d], [(0, 1, 2)], 'paja_abajo')
    V = [p(r, y, a, .024) for r, y in ((.30, .425), (.31, .445), (.45, .33), (.46, .29)) for a in A[::2]]; q = n//2                   # la faja
    m.sumar(V, [(i*q+j, i*q+(j+1) % q, (i+1)*q+(j+1) % q, (i+1)*q+j) for i in range(3) for j in range(q)], 'faja')
    ang = 2.3                                                               # atado atrás, a un costado
    nudo = np.array(p(.42, .38, ang))
    m.tubo([nudo+[0, -.03, 0], nudo+[0, .03, 0], nudo+[0, .09, 0]], lambda i, a: (.05, .075, .035)[i], 'faja', 7, cerrar=(True, True))
    for g, L in ((ang-.22, .66), (ang+.28, .52)):                           # las puntas del lazo, sobre el ala
        t = np.linspace(0, 1, 8); d = np.array([cos(g), 0, sin(g)]); s = np.array([-sin(g), 0, cos(g)]); C = [nudo+d*L*q+[0, .03-.40*q-.10*q*q+.03*sin(q*9), 0]+s*.05*sin(q*6) for q in t]
        V = [c+s*w*(.045+.04*q) for c, q in zip(C, t) for w in (-1, 1)]; V += [C[-1]-d*.07]
        F = [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(6)]+[(12, 13, 15, 16, 14)]; m.sumar(V, F, 'faja')
    # la vincha: llena el lugar entre la copa y la cabeza, así apoya en vez de flotar
    arr = [np.array([.46*cos(a), .30, .46*sin(a)]) for a in A[::2]]
    aba = [al_sombrero((.04+.40*cos(a), .78-.33*sin(a), .27)) for a in A[::2]]
    m.sumar(arr+aba, [(j, (j+1) % q, q+(j+1) % q, q+j) for j in range(q)], 'paja_abajo')
    m.guardar(esco+'/sombrero')
    # el barbijo: dos cordones por los cachetes, atados abajo. Aparte, porque se corta cuando se le vuela el sombrero
    m = Malla()
    for w in (-1, 1):
        C = [al_sombrero(c) for c in ((w*.50, .80, .42), (w*.60, .86, .24), (w*.66, .92, .02), (w*.52, 1.0, -.24), (w*.24, 1.06, -.41), (0, 1.08, -.45))]
        m.tubo(C, lambda i, a: .035, 'faja', 6, cerrar=(True, True))
    m.guardar(esco+'/barbijo')


bpy.ops.wm.read_factory_settings(use_empty=True)
if __name__ == '__main__':
    if sys.argv[-1] == 'sombrero':          # solo el sombrero
        sombrero(); sys.exit()
    if sys.argv[-1] == 'marco':             # solo la madera de afuera y la mesa
        marco(); sys.exit()
    tronco(); medio_tronco()
    for i, n in enumerate('abc'): laja('repisa_'+n, 11+i)
    for i, t in enumerate([(5, 3), (6, 4.5), (5.5, 2), (4.5, 2.5)]): roca(f'roca_{i+1}', t, 20+i)
    cueva(); cactus(); marco(); lampara(); detalles(); craneo(); sombrero()
    for i, l in enumerate((8, 7, 9)): piedra_piso('laja_'+'abc'[i], 60+i, l)
    print('TRIANGULOS', TOTAL)
