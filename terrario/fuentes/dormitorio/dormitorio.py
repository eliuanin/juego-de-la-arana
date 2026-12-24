"""El dormitorio donde esta la pecera del escorpion: modela, hornea la luz de noche y exporta.
Uso: python dormitorio.py CARPETA_SALIDA [--rapido] [--foto CARPETA]
Necesita bpy, numpy y pillow. Ejes de Godot (Y arriba, el fondo de la pecera es -Z); 1 unidad = 2 cm.
La pecera ocupa x +-27.8, z +-22.8 y apoya en y = -2.2. Salen dormitorio.glb (dos mallas: "Caja" = piso, paredes y
techo; "Cosas" = lo demas, que lleva borde de tinta; y "Paisaje", lo de la ventana), caja.png y cosas.png.
La luz va pintada en la textura: en el juego no hay luces ni sombras de esto."""
import bpy, bmesh, sys, os, numpy as np
from math import pi, sin, cos, radians
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pinturas
SAL = sys.argv[1]; RAPIDO = '--rapido' in sys.argv; FOTO = sys.argv[sys.argv.index('--foto')+1] if '--foto' in sys.argv else None
rng = np.random.default_rng(5)
PISO, TECHO, MX, ZF, ZD = -34., 92., 115., -62., 135.      # alturas, medio ancho, pared de la ventana y pared de la puerta
MESA = -2.2
VENT = (-60., 62., 6., 74.)                                # hueco de la ventana: x, x, y, y
bpy.ops.wm.read_factory_settings(use_empty=True)
escena = bpy.context.scene; B = lambda p: (p[0], -p[2], p[1])
IMGS = {}
for n, im in pinturas.todas().items():
    i = bpy.data.images.new(n, *im.size); a = np.asarray(im.convert('RGBA'), 'f4')[::-1]/255; i.pixels.foreach_set(a.ravel()); i.pack(); IMGS[n] = i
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


# ------------------------------------------------------------------ la caja: piso, paredes y techo
def caja():
    m = Malla('Caja'); q = lambda P, mat, uv: m.sumar(P, [(0, 1, 2, 3)], mat, uv)
    k = 190.
    q([(-MX, PISO, ZD), (MX, PISO, ZD), (MX, PISO, ZF), (-MX, PISO, ZF)], 'piso', [(0, 0), (2*MX/k, 0), (2*MX/k, (ZD-ZF)/k), (0, (ZD-ZF)/k)])
    q([(-MX, TECHO, ZF), (MX, TECHO, ZF), (MX, TECHO, ZD), (-MX, TECHO, ZD)], '#4a4a55', None)
    par = '#4c5753'; W = lambda x0, x1, y0, y1: q([(x0, y0, ZF), (x1, y0, ZF), (x1, y1, ZF), (x0, y1, ZF)], par, None)
    a, b, c, d = VENT; W(-MX, a, PISO, TECHO); W(b, MX, PISO, TECHO); W(a, b, PISO, c); W(a, b, d, TECHO)
    q([(MX, PISO, ZD), (-MX, PISO, ZD), (-MX, TECHO, ZD), (MX, TECHO, ZD)], par, None)
    q([(-MX, PISO, ZD), (-MX, PISO, ZF), (-MX, TECHO, ZF), (-MX, TECHO, ZD)], '#5b4552', None)      # la de la cama, borravino
    q([(MX, PISO, ZF), (MX, PISO, ZD), (MX, TECHO, ZD), (MX, TECHO, ZF)], par, None)
    return m


# ------------------------------------------------------------------ las cosas
def zocalos(m):
    c = '#2b2630'
    for y0, y1, g in ((PISO, PISO+5, 1.), (TECHO-4, TECHO, 1.6)):
        m.caja((-MX, y0, ZF), (MX, y1, ZF+g), c, 'zyxX'); m.caja((-MX, y0, ZD-g), (MX, y1, ZD), c, 'ZyxX'); m.caja((-MX, y0, ZF), (-MX+g, y1, ZD), c, 'xyzZ'); m.caja((MX-g, y0, ZF), (MX, y1, ZD), c, 'XyzZ')


def ventana(m):
    a, b, c, d = VENT; w = '#3a2a28'; z = ZF
    for x0, x1, y0, y1 in ((a-5, a, c-1, d+5), (b, b+5, c-1, d+5), (a, b, d, d+5)): m.caja((x0, y0, z-3), (x1, y1, z+1.6), w, 'z')
    m.caja((a-8, c-3, z-3), (b+8, c, z+7), w, 'z')                                  # alfeizar
    for x in ((a+b)/2,): m.caja((x-1.8, c, z-2.5), (x+1.8, d, z+.4), w, 'yYz')
    for x in (a+1, b-1, (a+b)/2-31, (a+b)/2+31): m.caja((x-.8, c, z-2.2), (x+.8, d, z-.4), w, 'yYz')
    for y in (c+1, d-1, c+44): m.caja((a, y-.9, z-2.4), (b, y+.9, z-.2), w, 'xXz')
    m.tubo([(a-20, d+10, z+6), (b+20, d+10, z+6)], 1., '#8c6a3a', 8)                 # barral
    for x in (a-20, b+20): m.torno((x, d+8, z+6), [(.3, 0), (2., 1), (2.2, 2), (2., 3), (.3, 4)], '#8c6a3a', 8)
    for lado, x0, x1 in ((-1, a-19, a+9), (1, b-9, b+19)):                          # cortinas pesadas, recogidas a los costados
        P = []; n = 30
        for i in range(n+1):
            t = i/n; fila = []
            for y in np.linspace(d+9.5, PISO+3, 9):
                f = (d-y)/(d-PISO); ap = 1-.35*np.exp(-((f-.62)/.2)**2); X = x0+(x1-x0)*t; borde = x0 if lado < 0 else x1
                fila.append((borde+(X-borde)*ap, y, z+5.5+(1.9+.6*sin(f*4))*sin(t*pi*9)+.5*sin(t*23+y*.05)))
            P.append(fila)
        m.tela(np.array(P), '#6b2430', grueso=0)
        P = np.array(P); m.tela(P[::-1]+(0, 0, -.5), '#3c1620')
        yb = d-.62*(d-PISO); bx = x0 if lado < 0 else x1; m.caja((bx-1*lado*-1-1, yb-1.5, z+2.2), (bx-lado*19, yb+1.5, z+9.2), '#a8803e', bis=.5)
    def maceta(x, r, al, cual):
        y = c; m.torno((x, y, z+3), [(r*.72, 0), (r, al*.75), (r*1.15, al*.76), (r*1.15, al), (r*.9, al), (r*.9, al*.9)], '#a3593a', 12)
        if cual == 0:
            m.torno((x, y+al*.9, z+3), [(r*.5, 0), (r*.6, 3), (r*.6, 11), (r*.45, 13.5), (.3, 14.6)], '#3f7a4d', 9)
            for l, h in ((1, 4), (-1, 6)): m.tubo([(x+l*r*.4, y+al+h, z+3), (x+l*(r*.4+2.4), y+al+h, z+3), (x+l*(r*.4+3), y+al+h+1, z+3), (x+l*(r*.4+3), y+al+h+5, z+3)], (1, 1, 1, .7), '#3f7a4d', 7)
        elif cual == 1: m.torno((x, y+al*.9, z+3), [(r*.4, 0), (r*.85, 2), (r*.9, 3.6), (r*.6, 5.6), (.3, 6.3)], '#568a4e', 10)
        else:
            for q in range(9): g = q*.7; m.tubo([(x, y+al*.9, z+3), (x+cos(g)*2.2, y+al+4, z+3+sin(g)*1.4), (x+cos(g)*4.6, y+al+8+q % 3, z+3+sin(g)*2)], (.9, .8, .1), '#4d8a72', 5)
    maceta(-14, 3.2, 5, 0); maceta(22, 2.6, 4, 1); maceta(31, 3.2, 5, 2); maceta(47, 2.6, 4, 0)


def comoda(m):
    """mueble bajo donde apoya la pecera"""
    x0, x1, z0, z1 = -36., 98., -46., 27.
    n = 6
    for i in range(n): a = z0-1+(z1-z0+3)*i/n; m.caja((x0-1.5, MESA-2.6, a+.05), (x1+1.5, MESA, a+(z1-z0+3)/n-.05), 'madera', 'y', .3, 70.)
    m.caja((x0, PISO+4, z0), (x1, MESA-2.6, z1), 'madera', 'yYz', .3, 60.)
    for x in (x0+3, x1-3):
        for z in (z0+3, z1-3): m.caja((x-2, PISO, z-2), (x+2, PISO+4, z+2), 'madera', 'yY')
    for i in range(3):
        for j in range(2):
            a = x0+2+i*43.6; b = a+42; y = PISO+6+j*11.6; m.caja((a, y, z1-.2), (b, y+10.6, z1+1), 'clara', 'z', .4, 50.)
            for t in (.28, .72): X = a+42*t; m.torno((X, y+4.2, z1+2), [(.4, 0), (1.1, .5), (1.1, 1.5), (.4, 2)], '#b98b45', 8)
    # encima, a la derecha y lejos del vidrio: lo de cuidar al bicho
    X = 80
    m.torno((X, MESA, -32), [(7, 0), (7, 1), (6, 1.8), (1.2, 2.2)], '#2f3742', 16)                 # velador articulado, apagado
    m.tubo([(X, MESA+2, -32), (X+7, MESA+20, -34)], .7, '#2f3742', 7); m.tubo([(X+7, MESA+20, -34), (X-9, MESA+34, -28)], .7, '#2f3742', 7)
    m.torno((X+7, MESA+19, -34), [(1.4, 0), (1.4, 2)], '#8c6a3a', 8)
    d = np.array([-.55, -.8, .25]); d /= np.linalg.norm(d); p = np.array([X-8., MESA+36, -28.5]); m.tubo([p+d*t for t in (0, 1.5, 3, 9, 10)], (1.6, 2.2, 2.4, 6, 6.2), '#a3262c', 14)
    y = MESA
    for w, h, l, c, g in ((17, 3.2, 23, '#2f5d63', 6), (15, 2.6, 21, '#7c2028', -8), (14, 3.6, 20, '#c8b48c', 14), (12, 2.2, 17, '#3a3550', 2)):    # libros acostados
        m.caja((62-w/2, y, 6-l/2), (62+w/2, y+h, 6+l/2), c, 'y', .2, giro=((62, 0, 6), g)); m.caja((62-w/2+.6, y+.5, 6-l/2-.12), (62+w/2+.1, y+h-.5, 6+l/2+.12), '#d8cba6', '', .05, giro=((62, 0, 6), g)); y += h
    m.torno((62, y, 6), [(2.4, 0), (2.9, .4), (2.9, 6), (2.5, 6), (2.5, 1)], '#c8b48c', 12); m.tubo([(64.7, y+5, 6), (66.8, y+4.6, 6), (66.8, y+2, 6), (64.6, y+1.4, 6)], .5, '#c8b48c', 6)
    m.torno((86, MESA, 6), [(5, 0), (5.2, .6), (5.2, 11), (4.3, 12.4)], '#5f8a86', 14); m.torno((86, MESA+12.4, 6), [(4.8, 0), (4.8, 2.4)], '#a8803e', 14)       # frasco
    m.torno((82, MESA, 20), [(2.6, 0), (2.8, .6), (2.8, 8), (1.1, 10.4), (1.1, 12)], '#3f7a5a', 12); m.caja((78.2, MESA+12, 18.9), (84.4, MESA+14.4, 21.1), '#d8cba6')   # rociador
    m.tubo([(79.2, MESA+12, 20), (80.2, MESA+9.4, 20)], .5, '#d8cba6', 5)
    m.caja((54, MESA, -40), (70, MESA+10, -24), '#9a7348', 'y', .2, giro=((62, 0, -32), 12)); m.caja((60.4, MESA+.2, -40.15), (63.6, MESA+10.15, -23.85), '#c8ab74', 'y', .02, giro=((62, 0, -32), 12))   # caja de grillos
    m.tubo([(33, MESA+.5, -30), (40, MESA+.5, -36), (47, MESA+.5, -34), (52, MESA+.5, -43), (54, MESA+.4, -47), (54, MESA-8, -48.5)], .5, '#17141c', 5)   # cable


def libros(m, x0, x1, y, z0, z1, alto, eje='z'):
    """una fila de lomos a lo largo de z, con huecos y alguno inclinado"""
    z = z0; col = ['#7c2028', '#2f5d63', '#3a3550', '#a8803e', '#4b5a3a', '#c8b48c', '#5a3a48', '#26384a']
    while z < z1-1.5:
        g = rng.uniform(1.6, 4.2); h = alto*rng.uniform(.62, .95); p = rng.uniform(9, 13)
        if z+g > z1: break
        m.caja((x0+1, y, z), (x0+1+p, y+h, z+g-.12), col[rng.integers(8)], 'xy', .12)
        if rng.random() < .4: m.caja((x0+1.1, y+h*.68, z-.01), (x0+1.08+p, y+h*.78, z+g-.11), '#d0a052', 'xyY', 0)
        z += g


def estante(m):
    x0, x1, z0, z1 = -MX, -MX+18, -50., 22.; ys = [PISO+2, -13, 7, 27, 47, 66]; f = 'madera'
    for z in (z0, z1): m.caja((x0, PISO, z-1), (x1, 70, z+1), f, 'xy', .3)
    for y in ys+[69]: m.caja((x0, y-1.4, z0+1), (x1, y, z1-1), f, 'xzZ', .25)
    m.plano((x0+.4, 18, (z0+z1)/2), (0, 0, -(z1-z0)/2), (0, 52, 0), '#2a1f24')
    def pecera(z, y, an, al, cual, fuerza):                             # otra pecera, prendida
        m.caja((x0+2, y, z), (x1-2, y+al, z+an), '#15131a', 'xy', .3); m.plano((x1-1.85, y+al*.5, z+an/2), (0, 0, -(an/2-1)), (0, al/2-1.2, 0), f'{cual}*{fuerza}')
        m.caja((x0+4, y+al, z+an*.3), (x1-6, y+al+1.4, z+an*.7), '#2f3742', 'y')
    pecera(-46, 7, 30, 16, 'desierto', 2.2); libros(m, x0, x1, 7, -14, 6, 17); pecera(-20, 27, 27, 15.5, 'violeta', 2.6); libros(m, x0, x1, 27, -48, -23, 16)
    libros(m, x0, x1, -13, -48, -26, 16); pecera(-6, -13, 25, 15, 'selva', 2.); libros(m, x0, x1, -13, -22, -8, 16)
    libros(m, x0, x1, 47, -30, 8, 15); libros(m, x0, x1, PISO+2, -47, -4, 15)
    for z, y, c in ((12, 7, '#5f8a86'), (18, 7, '#8a7a4a'), (12, 27, '#5f8a86'), (17.6, 27, '#7a5a62')):       # frascos con bichos
        m.torno((x1-8, y, z), [(2.3, 0), (2.5, .5), (2.5, 7), (1.9, 8)], c, 10); m.torno((x1-8, y+8, z), [(2.2, 0), (2.2, 1.4)], '#2f2a30', 10)
    craneo(m, (x1-8, 47, 15), .55, 90); craneo(m, (x1-9, 47, -40), .55, 90)
    m.caja((x0+3, PISO+2, 2), (x1-2, PISO+14, 18), '#9a7348', 'xy')
    m.caja((x0+2, 70.2, -40), (x1-1, 82, -16), '#6b5a48', 'xy'); m.caja((x0+2, 70.2, -10), (x1-3, 79, 12), '#3a3550', 'xy')


def craneo(m, p, e, giro):
    """calavera de vaca, mirando a +Z"""
    p = np.array(p, float); g = (p, giro)
    m.tubo([p+np.array(k)*e for k in ((0, 15, 0), (0, 13.5, 1.5), (0, 10, 3), (0, 5, 3), (0, 1.4, 2.4), (0, 0, 2.2))], np.array((3.4, 5., 4.6, 2.9, 2.7, 1.9))*e, '#d8cba6', 10, giro=g)
    for l in (-1, 1):
        m.tubo([p+np.array(k)*e for k in ((l*3.4, 13.4, 1), (l*8, 14, 1.4), (l*12.5, 16.5, 2), (l*14.5, 21, 2.4), (l*14, 25, 2.6))], np.array((1.9, 1.7, 1.3, .8, .15))*e, '#8a7458', 7, giro=g)
        m.tubo([p+np.array(k)*e for k in ((l*3.5, 10.4, 4.7), (l*2.9, 10.2, 6.9))], np.array((1.7, 1.4))*e, '#1d1520', 8, giro=g); m.tubo([p+np.array(k)*e for k in ((l*.9, 2.6, 3.6), (l*.8, 2.5, 5.2))], np.array((.7, .5))*e, '#1d1520', 6, giro=g)


def cama(m):
    x0, x1, z0, z1 = -MX+3, -12., 46., 116.; t = -10.
    m.caja((x0, PISO+6, z0), (x1, PISO+13, z1), 'madera', 'xy', .4, 60.)
    for x in (x0+4, x1-3):
        for z in (z0+3, z1-3): m.caja((x-2, PISO, z-2), (x+2, PISO+6, z+2), 'madera', 'yY')
    for i in range(8): a = z0-2+(z1-z0+4)*i/8; m.caja((-MX+.6, PISO+4, a+.2), (-MX+4.5, 17+2.5*sin((i+.5)/8*pi), a+(z1-z0+4)/8-.2), 'madera', 'xy', .4, 60.)
    m.caja((x0+1.5, PISO+13, z0+1), (-72, t, z1-1), '#8f8a92', 'xy', 1.6); m.caja((-72, PISO+13, z0+1), (x1-1, t-2.5, z1-1), '#8f8a92', 'xXy', 1.6)
    n1, n2 = 34, 30; P = np.zeros((n1, n2, 3)); k = np.random.default_rng(9); W = k.normal(0, 1, (6, 2))*.11; F = k.uniform(0, 6.3, 6)  # el sarape, revuelto
    for i in range(n1):
        for j in range(n2):
            u, v = i/(n1-1), j/(n2-1); x = -78+(x1+4.5+78)*u+3.5*sin(v*5)*(1-u); w = -1.24+2.48*v; cz = (z0+z1)/2; h = 36.2
            z = cz+np.clip(w, -1, 1)*h; y = t+1.4; q = sum(np.sin(a*x+b*z+f) for (a, b), f in zip(W, F))/6; y += 1.5*q+.6*sin(x*.35+z*.2)+3.2*np.exp(-(u/.10)**2)
            cae = max(0, abs(w)-1)*h*1.9
            if cae: y -= cae; z += np.sign(w)*(1.2+.9*sin(x*.28)*min(1, cae/6))
            if x > x1+.5: y -= (x-x1-.5)*3.; x = x1+1.4+.6*sin(z*.3)
            P[i, j] = x, max(y, PISO+1), z
    m.tela(P, 'manta', (1, 1.35))
    for z, g, c in ((65, 6, '#b8aca0'), (97, -9, '#5a2430')):                          # almohadas
        n = 11; A = []
        for l in (1, -1):
            Q = np.zeros((n, n, 3))
            for i in range(n):
                for j in range(n):
                    a, b = -1+2*i/(n-1), -1+2*j/(n-1); al = (1-a**4)**.5*(1-b**4)**.5; e = 1-.10*(1-abs(a))*(abs(b) == 1)-.0
                    Q[i, j] = -97+a*11*(1-.08*(1-b*b)*0)*e, t+5+l*4.6*al+(-a)*2.4, z+b*15*(1-.06*(1-a*a)*(abs(b) > .99))
            A.append(Q)
        for l, Q in zip((1, -1), A):
            q = Q if l > 0 else Q[:, ::-1]; f = q.reshape(-1, 3); r = Malla('x'); r.tela(q, c)
            m.sumar(f, r.F, c, None, ((-97, 0, z), g))
    # mesita, reloj, vaso
    m.caja((-MX+1, PISO+3, 27), (-MX+22, -11, 43), 'clara', 'xy', .4, 50.); m.caja((-MX+21.8, -20, 28.5), (-MX+23, -13, 41.5), 'madera', 'x', .3); m.torno((-MX+24, -17.4, 35), [(.4, 0), (1, .5), (1, 1.5), (.4, 2)], '#b98b45', 8)
    m.caja((-MX+7, -11, 29), (-MX+14, -5, 40), '#1d1a22', 'y', .6)
    dig = {'0': 'abcdef', '3': 'abcdg', '1': 'bc', '7': 'abc'}; seg = dict(a=(0, 1, 1, 0), g=(0, 0, 1, 0), d=(0, -1, 1, 0), f=(-1, .5, 0, 1), b=(1, .5, 0, 1), e=(-1, -.5, 0, 1), c=(1, -.5, 0, 1))
    for i, n in enumerate('0317'):                                                       # 03:17
        cz = 38.3-i*2.35-(i > 1)*.7
        for s in dig[n]: a, b, h, v = seg[s]; m.plano((-MX+14.1, -8+b*1.5, cz-a*.65), (0, 0, -(.6 if h else .2)), (0, .2 if h else .62, 0), '#ff3b2a*4')
    m.torno((-MX+5, -11, 41.4), [(1.5, 0), (1.9, 5), (1.7, 5), (1.4, 1)], '#7a9a98', 10)


def neon(m):
    """escorpion de tubo violeta arriba de la cama (la luz con la que los escorpiones de verdad brillan)"""
    x = -MX+2.2; e = 17.5; cy, cz = 38.5, 80.; col = '#a45cff*7'
    P = lambda a, b: (x, cy-b*e*1.0, cz-a*e*1.25)
    def tira(p, r=.75):
        p = np.array(p, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; n = max(4, int(t[-1]*16)); s = np.linspace(0, t[-1], n)
        # suaviza las esquinas
        q = np.c_[np.interp(s, t, p[:, 0]), np.interp(s, t, p[:, 1])]
        for _ in range(3): q[1:-1] = (q[:-2]+2*q[1:-1]+q[2:])/4
        m.tubo([P(a, b) for a, b in np.r_[q[:-1:2], q[-1:]]], r, col, 6)
    a = np.linspace(.3, 2*pi-.3, 26); tira([(.24*sin(t)*(1.1 if cos(t) > 0 else .9), -.1-.34*cos(t)*1) for t in a])
    for l in (-1, 1):
        for i in range(4): tira([(l*.25, -.24+i*.12), (l*.52, -.36+i*.15), (l*.68, -.10+i*.17)], .5)
        tira([(l*.16, -.38), (l*.46, -.50), (l*.44, -.72)]); tira([(l*.44, -.72), (l*.28, -.84), (l*.26, -1.08), (l*.38, -.90)]); tira([(l*.44, -.72), (l*.62, -.86), (l*.56, -1.12), (l*.44, -.94)])
    tira([(0, .26), (.02, .50), (.12, .74), (.36, .90), (.64, .86), (.80, .64), (.74, .40), (.56, .34), (.46, .46)])
    for a, b in ((-.5, -.2), (.5, .1), (.3, .88)): m.caja((-MX, P(a, b)[1]-.8, P(a, b)[2]-.8), (x-.4, P(a, b)[1]+.8, P(a, b)[2]+.8), '#1d1a22', 'x')
    m.tubo([(-MX+.6, cy-15, cz), (-MX+.6, 18, cz+2)], .35, '#1d1a22', 5)


def marco(m, c, u, v, mat, borde='#17141c', g=1.2, ancho=1.6):
    """cuadro colgado: u y v son los medios lados; el fondo mira a u x v"""
    c, u, v = (np.array(k, float) for k in (c, u, v)); n = np.cross(u, v); n /= np.linalg.norm(n); U, W = u/np.linalg.norm(u), v/np.linalg.norm(v)
    if borde:
        for s in (-1, 1):
            m.caja(c+s*v-u-U*ancho, c+s*(v+W*ancho)+u+U*ancho+n*g, borde, '', .2); m.caja(c+s*u-v, c+s*(u+U*ancho)+v+n*g, borde, '', .2)
    m.plano(c+n*(.35 if borde else .15), u, v, mat)


def paredes(m):
    marco(m, (-92, 38, ZF+.2), (15, 0, 0), (0, 18.3, 0), 'cielo', '#8c6a3a')                                    # carta del cielo, junto a la ventana
    craneo(m, (92, 36, ZF+1), 1.15, 0)
    # katanas en su soporte
    X = MX
    for z in (-26, 14): m.caja((X-5, 16, z-1.6), (X, 44, z+1.6), 'madera', 'X', .4)
    for y, fu, l in ((36, '#17141c', 1), (24, '#7c2028', 1)):
        z = np.linspace(-46, 34, 15); c = lambda t: y+2.6*sin((t+46)/80*pi)-1
        for zz in (-26, 14): m.caja((X-8, c(zz)-2.6, zz-1.4), (X-4, c(zz)-1.2, zz+1.4), 'madera', 'X'); m.caja((X-8, c(zz)-2.6, zz-1.4), (X-7.2, c(zz)+1.2, zz+1.4), 'madera')
        q = z[z <= 14]; m.tubo([(X-5.6, c(t), t) for t in q], 1.25, fu, 8); m.tubo([(X-5.6, c(14.2), 14.2), (X-5.6, c(15), 15)], 2.7, '#b98b45', 12)
        m.tubo([(X-5.6, c(t), t) for t in (15, 22, 30, 35)], 1.2, '#2a2430', 8)
        for t in np.arange(17, 34, 2.4): m.caja((X-7, c(t)-.5, t-.5), (X-6.6, c(t)+.5, t+.5), '#c8b48c', '', .1)
        m.tubo([(X-5.6, c(4), 3), (X-5.6, c(6), 6)], 1.6, '#a3262c', 8); m.tubo([(X-6.8, c(4), 4), (X-7, c(4)-5, 5), (X-6.6, c(4)-9, 3.6)], .4, '#a3262c', 5)
    n = 26; c = np.array([X-1., 60., -6.]); pr = ((14.5, 0), (13, 1.4), (7, 4.6), (.4, 8))            # el sombrero de paja, colgado
    V = [c+(-h, r*sin(2*pi*k/n), r*cos(2*pi*k/n)) for r, h in pr for k in range(n)]
    F = [(i*n+k, i*n+(k+1) % n, (i+1)*n+(k+1) % n, (i+1)*n+k) for i in range(3) for k in range(n)]
    U = [(.5-.5*pr[a][0]/14.5*cos(2*pi*k/n), .5+.5*pr[a][0]/14.5*sin(2*pi*k/n)) for a in range(4) for k in range(n)]
    m.sumar(V, F, 'sombrero', [U[i] for f in F for i in f])
    marco(m, (X-.2, 34, 47), (0, 0, 9.5), (0, 9.5, 0), 'insectos', '#2a1f24', 2.)
    marco(m, (-34, 33, ZD-.2), (-23, 0, 0), (0, 15.9, 0), 'ronin', None); marco(m, (14, 32, ZD-.2), (-12, 0, 0), (0, 16.9, 0), 'banda', None)
    for x in (-54, -14): m.plano((x, 47.6, ZD-.4), (-3, 1, 0), (.4, 1.1, 0), '#c8b48c')
    # ropero
    x0, x1, z0, z1 = MX-28, MX, 66., 126.; m.caja((x0, PISO+2, z0), (x1, 58, z1), 'madera', 'Xy', .4, 70.); m.caja((x0-1.5, 58, z0-1.5), (x1, 61, z1+1.5), 'madera', 'X', .5)
    for a, b in ((z0+1.5, 95.7), (96.3, z1-1.5)):
        m.caja((x0-1, PISO+5, a), (x0, 56, b), 'clara', 'X', .3, 60.)
        for p0, p1 in ((PISO+9, 6), (10, 52)): m.caja((x0-1.5, p0, a+4), (x0-1, p1, b-4), 'madera', 'X', .4, 60.)
    for z in (93, 99): m.torno((x0-2.2, 7, z), [(.5, 0), (1, .6), (1, 3.4), (.5, 4)], '#b98b45', 8)
    m.caja((x0+4, 61, 74), (x1-3, 72, 100), '#6b5a48', 'Xy'); m.caja((x0+6, 61, 103), (x1-3, 69, 120), '#7c2028', 'Xy')


def puerta(m):
    a, b, y = 40., 82., 68.; w = '#3a2a28'; z = ZD
    for x0, x1, y0, y1 in ((a-5, a, PISO, y+5), (b, b+5, PISO, y+5), (a, b, y, y+5)): m.caja((x0, y0, z-1.8), (x1, y1, z), w, 'Zy')
    m.plano(((a+b)/2, (PISO+y)/2, z-.3), (-(b-a)/2, 0, 0), (0, (y-PISO)/2, 0), '#e8a04a*.5')          # el pasillo prendido
    g = ((b, 0, z-1.5), -8.)                                                                             # entornada
    m.caja((a+.5, PISO+.8, z-3.2), (b, y-.5, z-1.2), 'clara', '', .3, 60., g)
    for y0, y1 in ((PISO+6, 6), (12, 60)):
        for x0, x1 in ((a+5, a+19), (a+23, b-5)): m.caja((x0, y0, z-3.8), (x1, y1, z-3.1), 'madera', 'Z', .4, 60., g)
    m.torno((a+3.6, 8, z-5.4), [(.6, 0), (1.5, .8), (1.5, 2.4), (.6, 3.2)], '#b98b45', 10, g)


def campera(m):
    """campera de cuero colgada al lado de la puerta"""
    x, z = 98., ZD-1.; cu = '#2b2630'
    m.caja((x-14, 34, ZD-1.4), (x+14, 38, ZD), 'madera', 'Z', .4)
    for d in (-9, 0, 9): m.tubo([(x+d, 36, ZD-1), (x+d, 35.4, ZD-4), (x+d, 37, ZD-5)], .6, '#b98b45', 6)
    def saco(xc, prof, perfil, col, cierre=None):
        n = 18; P = []
        for y, r, pr in perfil: P.append([(xc+r*cos(pi*j/(n-1)), y, ZD-1.2-pr*sin(pi*j/(n-1))-.5*sin(j*2.1+y*.2)*(0 < j < n-1)) for j in range(n)])
        m.tela(np.array(P)[:, ::-1], col)
    saco(x, 4, [(35, 2.5, 3.6), (32, 8, 4.4), (28, 11, 4.8), (14, 10, 4.8), (2, 10.6, 5.2), (0, 10.2, 4.6)], cu)
    for l in (-1, 1): m.tubo([(x+l*9.4, 30, ZD-3.6), (x+l*12.6, 20, ZD-4), (x+l*13.4, 8, ZD-3.8), (x+l*13, -2, ZD-3.6)], (2.6, 2.8, 2.5, 2.1), '#241f28', 8)
    m.tubo([(x-4, 33, ZD-5.4), (x, 30, ZD-6.6), (x+4, 33, ZD-5.4)], 1.1, '#3a333c', 6)
    m.tubo([(x, 30, ZD-6.2), (x, 1, ZD-6.8)], .3, '#b8aca0', 5)


def piso_cosas(m):
    n = 40; c = (34, PISO+.35, 78); r = 34; V = [c]+[(c[0]+r*cos(2*pi*i/n), c[1], c[2]-r*sin(2*pi*i/n)) for i in range(n)]
    F = [(0, i+1, (i+1) % n+1) for i in range(n)]; U = [(.5, .5)]+[(.5+.5*cos(2*pi*i/n), .5+.5*sin(2*pi*i/n)) for i in range(n)]; m.sumar(V, F, 'alfombra', [U[i] for f in F for i in f])
    # guitarra parada y su equipo, entre la cama y la puerta
    x, z = 10., ZD-9
    m.caja((x-13, PISO+1, z-7), (x+13, PISO+25, z+7), '#241f28', 'y', .8); m.caja((x-11.4, PISO+2.6, z-7.6), (x+11.4, PISO+18, z-7), '#6b5a48', 'Z', .3); m.caja((x-11.4, PISO+19.4, z-7.6), (x+11.4, PISO+23.4, z-7), '#a8803e', 'Z', .2)
    for i in range(5): m.tubo([(x-8+i*4, PISO+21.4, z-7.4), (x-8+i*4, PISO+21.4, z-8.8)], .8, '#17141c', 7)
    m.plano((x+10, PISO+21.4, z-7.75), (-.5, 0, 0), (0, .5, 0), '#ff3b2a*6')
    gx, gz = 29., ZD-10; inc = lambda y, d=0: (gz-d+(y-PISO)*.10)
    out = [(0, 0), (6, .6), (9, 4), (9.2, 8), (7, 12), (6.6, 15), (8.4, 19), (9.2, 23.6), (7.4, 24.6), (4.4, 21.4), (2, 20.6), (-2, 20.6), (-4, 22), (-6.4, 23), (-7.8, 21), (-7, 17), (-6, 13.6), (-7.8, 10), (-9, 6), (-7, 1.4)]
    n = len(out); y0 = PISO+4; fr = [(gx-a, y0+b, inc(y0+b, 1.4)) for a, b in out]; at = [(gx-a, y0+b, inc(y0+b, -1.4)) for a, b in out]
    m.sumar(fr+at, [tuple(range(n)), tuple(range(n, 2*n))[::-1]]+[(i, n+i, n+(i+1) % n, (i+1) % n) for i in range(n)], '#a3262c')
    q = lambda a0, a1, b0, b1, d, c: m.sumar([(gx+a, y0+b, inc(y0+b, dd)) for dd in (d, 1.3) for a, b in ((a1, b0), (a0, b0), (a0, b1), (a1, b1))], [(0, 1, 2, 3), (0, 3, 7, 4), (1, 5, 6, 2), (3, 2, 6, 7), (0, 4, 5, 1)], c)
    q(-4.6, 4.6, 4, 17, 1.7, '#17141c'); q(-2.8, 2.8, 5, 7, 2.3, '#b8aca0'); q(-2.4, 2.4, 9, 10.6, 2.3, '#d8cba6'); q(-2.4, 2.4, 13, 14.6, 2.3, '#d8cba6'); q(-1.2, 1.2, 15.6, 50, 2.3, '#6b4a33'); q(-2., 2.4, 50, 58, 2., '#a3262c')
    m.tubo([(gx-3, PISO, gz-7), (gx-3, y0+1, gz-2)], .5, '#17141c', 5); m.tubo([(gx+3, PISO, gz-7), (gx+3, y0+1, gz-2)], .5, '#17141c', 5)
    for x, z, g in ((0, 40, 20), (8, 33, -25)):                                                            # botas
        G = ((x, 0, z), g); m.tubo([(x, PISO+1.6, z+4.6), (x, PISO+1.9, z+3.4), (x, PISO+2.2, z), (x, PISO+2.4, z-3.5)], (.8, 1.9, 2.3, 2.3), '#5a3526', 8, giro=G); m.tubo([(x, PISO+1, z-3), (x, PISO+6, z-3), (x, PISO+14, z-3.2)], (2.4, 2.2, 2.9), '#5a3526', 9, giro=G)
        m.caja((x-2.2, PISO, z-5.2), (x+2.2, PISO+1.4, z-2), '#1d1520', 'y', giro=G)
    m.torno((106, PISO, 44), [(6, 0), (7, 20), (7.6, 20.6), (6.6, 20.6), (5.6, 4)], '#2f3742', 14)            # tacho
    k = np.random.default_rng(3)                                                                              # ropa tirada
    P = np.array([[(58+a*13*(1+.2*sin(b*5)), PISO+.6+3.4*max(0, 1-a*a)*max(0, 1-b*b)*(1+.5*sin(a*6+b*4)), 100+b*11*(1+.2*sin(a*4))) for b in np.linspace(-1, 1, 11)] for a in np.linspace(-1, 1, 11)]); m.tela(P, '#2f5d63')
    # ventilador de techo
    c = (20., TECHO, 55.); m.tubo([(c[0], TECHO, c[2]), (c[0], TECHO-9, c[2])], 1., '#2b2630', 7); m.torno((c[0], TECHO-15, c[2]), [(2, 0), (5, 1.5), (5.4, 5), (2, 6.4)], '#2b2630', 14)
    for i in range(5): m.caja((c[0]+5, TECHO-12, c[2]-3), (c[0]+34, TECHO-11.3, c[2]+3), 'madera', '', .2, giro=((c[0], 0, c[2]), 20+72*i))


CAJA = caja(); COSAS = Malla('Cosas')
for f in (zocalos, ventana, comoda, estante, cama, neon, paredes, puerta, campera, piso_cosas): f(COSAS)
CAJA, COSAS = CAJA.objeto(), COSAS.objeto()
COSAS.data.calc_loop_triangles(); print('TRIANGULOS', len(COSAS.data.loop_triangles))

# ------------------------------------------------------------------ luces, solo para hornear
def luz(tipo, nombre, p, energia, color, hacia=None, **k):
    l = bpy.data.lights.new(nombre, tipo); l.energy = energia; l.color = color
    for a, b in k.items(): setattr(l, a, b)
    o = bpy.data.objects.new(nombre, l); o.location = B(p); escena.collection.objects.link(o)
    if hacia is not None: o.rotation_euler = (Vector(B(hacia))-Vector(B(p))).to_track_quat('-Z', 'Y').to_euler()
    return o
luna = (-9.6, 11., -15.)                                         # como "Sol" del juego, algo mas baja para que entre hasta la alfombra
luz('SUN', 'Luna', (0, 0, 0), 3.2, (.72, 1., .42), np.array(luna)*-1, angle=radians(.8))
luz('AREA', 'Cielo', (1, 40, ZF-6), 26000, (.45, .8, .75), (1, 20, 40), shape='RECTANGLE', size=120, size_y=66)
luz('POINT', 'Pecera', (0, 15, 8), 26000, (1, .60, .24), shadow_soft_size=8)
luz('POINT', 'Neon', (-MX+9, 40, 80), 20000, (.50, .20, 1), shadow_soft_size=16)
luz('POINT', 'Pasillo', (50, 20, ZD-7), 9000, (1, .55, .2), shadow_soft_size=5)
w = bpy.data.worlds.new('w'); escena.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.16, .24, .42, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .10
P = Malla('Pecera')                                              # estorba la luz como la de verdad, no se exporta
for a in (-1, 1):
    for b in (-1, 1): P.caja((a*26.4, MESA, b*21.4), (a*27.8, 19, b*22.8), '#40291f')
    P.caja((-27, MESA, a*21.6), (27, 0, a*22.6), '#40291f'); P.caja((a*26.6, MESA, -22), (a*27.6, 0, 22), '#40291f'); P.caja((-27, 18, a*21.6), (27, 19, a*22.6), '#40291f'); P.caja((a*26.6, 18, -22), (a*27.6, 19, 22), '#40291f')
P.caja((-26, MESA, -21), (26, 0, 21), '#cba66a'); PEC = P.objeto()

# ------------------------------------------------------------------ hornear
escena.render.engine = 'CYCLES'; escena.cycles.device = 'CPU'; escena.cycles.max_bounces = 4; escena.cycles.diffuse_bounces = 3; escena.cycles.sample_clamp_indirect = 4
escena.render.bake.margin = 6; escena.render.bake.use_clear = True
CARTELES = {'banda', 'cielo', 'ronin', 'insectos', 'desierto', 'selva', 'violeta', 'sombrero'}
LADOS = {'Caja': 512, 'Cosas': 1024} if RAPIDO else {'Caja': 2048, 'Cosas': 4096}


def desplegar(o):
    LADO = LADOS[o.name]
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    uv = o.data.uv_layers.new(name='horno'); o.data.uv_layers.active = uv
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(60), island_margin=0., area_weight=0., correct_aspect=True, scale_to_bounds=False)
    bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    # lo que casi no se ve (techo, ventilador, lo pegado al piso) ocupa menos
    me = o.data; U = np.zeros(len(me.loops)*2, 'f4'); me.uv_layers['horno'].data.foreach_get('uv', U); U = U.reshape(-1, 2)
    for p in me.polygons:
        if CARTELES & {me.materials[p.material_index].name.partition('*')[0]}: U[list(p.loop_indices)] *= 1.9; continue     # lo dibujado, mas nitido
        if p.center[2] > 80 and o.name == 'Cosas' or p.center[2] < PISO+1 and abs(p.normal[2]) < .5: U[list(p.loop_indices)] *= .45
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


def guardar_crudo(o):
    d = os.environ.get('CRUDO', '/tmp/crudo'); os.makedirs(d, exist_ok=True); LADO = LADOS[o.name]
    np.save(f'{d}/{o.name}_color.npy', hornear(o, 'DIFFUSE', LADO, 4, pass_filter={'COLOR'}).astype('f2'))
    np.save(f'{d}/{o.name}_brillo.npy', np.minimum(hornear(o, 'EMIT', LADO, 4), 50).astype('f2'))
    np.save(f'{d}/{o.name}_luz.npy', hornear(o, 'DIFFUSE', LADO//2, 32 if RAPIDO else 80, pass_filter={'DIRECT', 'INDIRECT'}).astype('f2')); print('horneado', o.name, flush=True)


if '--reves' in sys.argv:                                         # pinta de fucsia lo que muestra el reves
    for a in bpy.data.materials:
        t = a.node_tree; s_ = t.nodes['Principled BSDF']; g = t.nodes.new('ShaderNodeNewGeometry'); x = t.nodes.new('ShaderNodeMixShader'); e = t.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value = (1, 0, .6, 1)
        t.links.new(g.outputs['Backfacing'], x.inputs[0]); t.links.new(s_.outputs[0], x.inputs[1]); t.links.new(e.outputs[0], x.inputs[2]); t.links.new(x.outputs[0], t.nodes['Material Output'].inputs[0])
if FOTO:                                                         # para mirar el modelo rapido, sin hornear
    c = bpy.data.cameras.new('c'); c.clip_end = 900; c.angle = radians(75); co = bpy.data.objects.new('c', c); escena.collection.objects.link(co); escena.camera = co
    escena.render.resolution_x, escena.render.resolution_y = 960, 540; escena.cycles.samples = 40; escena.cycles.use_denoising = True; escena.view_settings.view_transform = 'Standard'; escena.view_settings.exposure = 1.
    for n, p, h in (('izq', (18, 9, 0), (-60, 9, 25)), ('der', (-18, 9, 0), (60, 14, 10)), ('frente', (0, 9, -15), (5, 4, 60)), ('ventana', (0, 9, 15), (0, 16, -60)), ('alto', (95, 85, -50), (-30, -20, 70)), ('alto2', (-100, 85, 120), (50, -10, -10))):
        co.location = B(p); co.rotation_euler = (Vector(B(h))-Vector(B(p))).to_track_quat('-Z', 'Y').to_euler(); PEC.hide_render = 'alto' not in n; escena.render.filepath = f'{FOTO}/{n}.png'; bpy.ops.render.render(write_still=True)
    sys.exit()

for o in (CAJA, COSAS):
    desplegar(o)
    if '--solo-uv' not in sys.argv: guardar_crudo(o)

# ------------------------------------------------------------------ exportar: solo la UV del horno, y el paisaje de la ventana
for o in (CAJA, COSAS):
    me = o.data; me.uv_layers.remove(me.uv_layers['pintura']); me.materials.clear(); me.materials.append(bpy.data.materials.new('dormitorio_'+o.name.lower())); me.polygons.foreach_set('material_index', [0]*len(me.polygons)); me.polygons.foreach_set('use_smooth', [True]*len(me.polygons)); me.update()
M = Malla('Paisaje'); M.plano((8, 62, -112), (170, 0, 0), (0, 58.4, 0), '#000001'); PAI = M.objeto(); PAI.data.materials[0].name = 'dormitorio_paisaje'
bpy.ops.object.select_all(action='DESELECT')
for o in (CAJA, COSAS, PAI): o.select_set(True)
bpy.ops.export_scene.gltf(filepath=SAL+'/dormitorio.glb', export_format='GLB', use_selection=True, export_materials='EXPORT', export_image_format='NONE')
