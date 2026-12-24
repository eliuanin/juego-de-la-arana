"""Los trofeos del escorpion, hechos en Blender: el sombrero que se pone la arana, la mesita donde queda y la cola colgada.
Uso: python trofeos.py   (necesita bpy; escribe los .glb en juego/trofeos y trofeos.blend aca al lado)
Ejes de Blender: Z arriba, el frente mira a -Y. El nombre de cada material es el que visten EstiloMundo y trofeos.gd."""
import bpy, bmesh, os, sys
import numpy as np
from math import pi, sin, cos, radians
from mathutils import Matrix, Vector
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(AQUI+'/../../..')
SALIDA = RAIZ+'/juego/trofeos/'
bpy.ops.wm.read_factory_settings(use_empty=True)
azar = np.random.default_rng(12)


# ---- ayudas

def material(n):
    return bpy.data.materials.get(n) or bpy.data.materials.new(n)

def objeto(nombre, V, F, mats, UV=None, M=None, liso=True):
    me = bpy.data.meshes.new(nombre); me.from_pydata([tuple(v) for v in V], [], F)
    for m in ([mats] if isinstance(mats, str) else mats): me.materials.append(material(m))
    if UV is not None: me.uv_layers.new().data.foreach_set('uv', np.array(UV, float).ravel())
    if M is not None: me.polygons.foreach_set('material_index', M)
    me.polygons.foreach_set('use_smooth', [liso]*len(F)); me.update()
    o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o); return o

def torno(nombre, perfil, mat, n=48, uv=lambda r, z, i, k: i/(k-1), deforma=None, tapa=False):
    """gira un perfil [(radio, alto)] alrededor de Z; u da la vuelta"""
    V, F, UV = [], [], []; k = len(perfil)
    for r, z in perfil:
        for j in range(n):
            a = 2*pi*j/n; p = Vector((r*cos(a), r*sin(a), z)); V.append(deforma(p, a) if deforma else p)
    for i in range(k-1):
        v0, v1 = uv(*perfil[i], i, k), uv(*perfil[i+1], i+1, k)
        for j in range(n):
            q = (j+1) % n; F.append((i*n+j, (i+1)*n+j, (i+1)*n+q, i*n+q)); UV += [(j/n, 1-v0), (j/n, 1-v1), ((j+1)/n, 1-v1), ((j+1)/n, 1-v0)]
    if tapa:
        F.append(tuple(range((k-1)*n, k*n))[::-1]); UV += [(.5+.46*cos(2*pi*j/n), .5+.46*sin(2*pi*j/n)) for j in range(n)][::-1]
    return objeto(nombre, V, F, mat, UV)

def tubo(nombre, C, R, mat, lados=8, uv=(1, 1), aplasta=1.):
    """tubo cerrado por los centros C. R: radio, o radio de cada punto"""
    C = np.asarray(C, float); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; R = np.broadcast_to(R, len(C))
    n = np.cross(T[0], (0, 0, 1.) if abs(T[0][2]) < .9 else (1., 0, 0)); V, F, UV = [], [], []; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    for c, t, r in zip(C, T, R):
        n = n-t*n.dot(t); n /= np.linalg.norm(n); b = np.cross(t, n)
        V += [c+r*(n*cos(2*pi*j/lados)*aplasta+b*sin(2*pi*j/lados)) for j in range(lados)]
    for i in range(len(C)-1):
        for j in range(lados):
            q = (j+1) % lados; F.append((i*lados+j, i*lados+q, (i+1)*lados+q, (i+1)*lados+j))
            UV += [(L[i]*uv[0], j/lados*uv[1]), (L[i]*uv[0], (j+1)/lados*uv[1]), (L[i+1]*uv[0], (j+1)/lados*uv[1]), (L[i+1]*uv[0], j/lados*uv[1])]
    m = len(C)-1; F += [tuple(range(lados))[::-1], tuple(m*lados+j for j in range(lados))]; UV += [(.5, .5)]*(2*lados)
    return objeto(nombre, V, F, mat, UV)

def curva(P, n=16):
    """pasa suave por los puntos P (Catmull-Rom)"""
    P = [np.array(p, float) for p in P]; P = [2*P[0]-P[1]]+P+[2*P[-1]-P[-2]]; S = []
    for a, b, c, d in zip(P, P[1:], P[2:], P[3:]):
        for t in np.linspace(0, 1, n, endpoint=False): S.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return S+[P[-2]]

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


# ---- el sombrero: el del escorpion, a la medida de la arana. Radio 1; el origen, en el medio del borde

PERFIL = [(.012, .660), (.06, .645), (.16, .565), (.30, .435), (.46, .300), (.64, .175), (.82, .070), (.94, .012), (1.0, -.030)]
def ala(r):
    p = PERFIL
    for (a, za), (b, zb) in zip(p, p[1:]):
        if r <= b: return za+(zb-za)*(r-a)/(b-a)
    return p[-1][1]

def gastado(p, a):
    """el ala viene vencida y con dos mordiscos, de tanta pelea"""
    r = Vector(p.xy).length; m = .13*np.exp(-((a-5.35)/.10)**2)+.07*np.exp(-((a-2.5)/.08)**2); k = 1-m*max(0, (r-.7)/.3)
    return Vector((p.x*k, p.y*k, p.z+r*r*(.022*sin(2*a+.6)+.016*sin(3*a+2))))

def sobre(r, a, alto=0.):
    return gastado(Vector((r*cos(a), r*sin(a), ala(r)+alto)), a % (2*pi))

def sombrero():
    P = []
    # la paja cae en escalones: cada vuelta de tejido monta sobre la de abajo
    esc = []
    for i in range(len(PERFIL)-1):
        (r0, z0), (r1, z1) = PERFIL[i:i+2]; esc += [(r0+(.012 if i else 0), z0-(.008 if i else 0)), (r1, z1+.012)]
    copa = torno('copa', esc, 'paja', 72, lambda r, z, i, k: r, gastado); P.append(copa)
    P.append(torno('forro', [(r*.985, z-.045) for r, z in PERFIL[::-1]], 'paja_abajo', 72, deforma=gastado))
    A = np.linspace(0, 2*pi, 73)
    P.append(tubo('ribete', [sobre(1., a, -.018) for a in A], .030, 'paja', 6, (2, .1)))
    for a in np.linspace(0, 2*pi, 30, endpoint=False)+azar.normal(0, .02, 30):       # puntadas del ribete
        c = sobre(1., a, -.018); d = Vector((cos(a), sin(a), 0)); P.append(tubo('puntada', [c+Vector((-sin(a), cos(a), 0))*t for t in (-.014, .014)], .038, 'paja_abajo', 6))
    for a in np.linspace(0, 2*pi, 12, endpoint=False)+.13:                          # varillas de bambu, por adentro
        P.append(tubo('varilla', [sobre(r, a, -.058) for r in (.10, .40, .70, .97)], .012, 'paja', 4))
    P.append(torno('punta', [(.075, .605), (.080, .650), (.045, .700), (.012, .712)], 'faja', 12))   # remate de la copa
    for a in np.r_[azar.uniform(0, 6.28, 12), azar.normal(5.35, .10, 6)]:               # hebras sueltas
        b = sobre(.98, a, -.02); g = a+azar.normal(0, .4); L = azar.uniform(.07, .16)
        P.append(tubo('hebra', [b, b+Vector((cos(g), sin(g), azar.uniform(-.5, .15)))*L*.5, b+Vector((cos(g), sin(g), azar.uniform(-.9, .1)))*L], (.010, .008, .002), 'paja', 3))
    # la faja roja, con el nudo atras a un costado
    P.append(torno('faja', [(.285, .452), (.290, .478), (.380, .405), (.470, .328), (.480, .300)], 'faja', 48, deforma=gastado))
    P.append(torno('ribete_faja', [(.468, .322), (.486, .318), (.490, .290), (.472, .286)], 'faja_oscura', 48, deforma=gastado))
    g0 = 1.05; nudo = sobre(.42, g0, .045)
    P.append(modificar(objeto('nudo', *caja(nudo, (.055, .075, .05), g0), 'faja'), 'SUBSURF', levels=2))
    for g, L, w in ((g0-.30, .74, .060), (g0+.34, .60, .055)):                         # las puntas del lazo, sobre el ala y colgando
        t = np.linspace(0, 1, 9); d = Vector((cos(g), sin(g), 0)); s = Vector((-sin(g), cos(g), 0)); C = []
        for q in t:
            r = .42+L*q; C.append(sobre(min(r, 1.), g, .040+.022*sin(q*8))+d*max(0, r-1.)-Vector((0, 0, 1.4))*max(0, r-1.)+s*.05*sin(q*5))
        V = [c+s*l*w*(.7+.5*q) for c, q in zip(C, t) for l in (-1, 1)]; V[-1] = V[-1]-d*.06
        P.append(modificar(objeto('lazo', V, [(2*i, 2*i+2, 2*i+3, 2*i+1) for i in range(8)], 'faja'), 'SOLIDIFY', thickness=.014))
    # un corte de katana en la copa, cosido con hilo rojo
    for q in np.linspace(.56, .86, 6):
        a = 4.1+(q-.7)*.9
        P.append(tubo('costura', [sobre(q, a-.05, .010), sobre(q+.01, a, .026), sobre(q+.02, a+.05, .010)], .010, 'faja_oscura', 4))
    P.append(tubo('tajo', [sobre(q, 4.1+(q-.7)*.9, .012) for q in np.linspace(.52, .90, 8)], np.r_[.002, np.full(6, .010), .002], 'paja_abajo', 4))
    return juntar('sombrero', P)

def caja(c, h, giro=0.):
    m = Matrix.Rotation(giro, 3, 'Z'); V = [Vector(c)+m@Vector((x*h[0], y*h[1], z*h[2])) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    return V, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]

# Donde va puesto, en ejes de la arana (los del .glb): la misma cuenta esta en sombrero.gd
LUGAR, ESCALA, ATRAS, LADO = Vector((.02, -.08, 1.54)), .74, .38, .10
def puesto():
    return Matrix.Translation(LUGAR)@Matrix.Rotation(-ATRAS, 4, 'X')@Matrix.Rotation(LADO, 4, 'Y')@Matrix.Scale(ESCALA, 4)

def cordones():
    """lo que solo se ve puesto: la vincha que apoya en la cabeza y los cordones atados abajo"""
    m = puesto().inverted(); P = []; n = 28
    A = [2*pi*j/n for j in range(n)]
    V = [Vector((.44*cos(a), .44*sin(a), .27)) for a in A]+[m@Vector((.27*cos(a), -.10+.25*sin(a), 1.22)) for a in A]
    P.append(objeto('vincha', V, [(j, n+j, n+(j+1) % n, (j+1) % n) for j in range(n)], 'faja_oscura', [(0, 0)]*4*n))
    for w in (-1, 1):
        P.append(tubo('cordon', [m@Vector(c) for c in curva([(w*.36, -.14, 1.56), (w*.43, -.24, 1.34), (w*.44, -.36, 1.12), (w*.34, -.48, .90), (w*.14, -.56, .74), (0, -.58, .71)], 5)], .026/ESCALA, 'faja', 6))
        P.append(tubo('punta', [m@Vector(c) for c in curva([(0, -.59, .71), (w*.07, -.64, .62), (w*.09, -.62, .50)], 4)], .022/ESCALA, 'faja', 6))
    P.append(modificar(objeto('nudo', *caja(m@Vector((0, -.60, .71)), (.075, .06, .06)), 'faja'), 'SUBSURF', levels=2))
    return juntar('cordones', P)


# ---- la mesita: baja y redonda, de patas curvas, con almohadon y un soporte para el sombrero

ALTO, RADIO = 1.0, 1.35
def mesita():
    P = []; n = 48
    tapa = torno('tapa', [(1.18, ALTO-.20), (1.30, ALTO-.18), (RADIO, ALTO-.13), (RADIO, ALTO-.05), (1.31, ALTO), (1.16, ALTO), (1.14, ALTO-.025), (1.05, ALTO-.025)], 'marco', n, lambda r, z, i, k: i*.05)
    P.append(tapa)
    V = [(1.05*cos(2*pi*j/n), 1.05*sin(2*pi*j/n), ALTO-.025) for j in range(n)]; P.append(objeto('centro', V, [tuple(range(n))], 'tabla', [(x/2.4+.5, y/2.4+.5) for x, y, _ in V], liso=False))
    P.append(torno('faldon', [(1.04, ALTO-.34), (1.10, ALTO-.32), (1.10, ALTO-.18)], 'marco', n, lambda r, z, i, k: i*.06))
    P.append(torno('bajo', [(.0, ALTO-.19), (1.2, ALTO-.19)][::-1], 'marco', n))
    for k in range(4):                                                              # patas de garra, curvas
        a = pi/4+k*pi/2; d = np.array((cos(a), sin(a), 0)); C = [d*r+np.array((0, 0, z)) for r, z in ((.98, ALTO-.18), (1.10, ALTO-.36), (1.12, .42), (1.02, .20), (1.06, .05), (1.20, -.06))]
        P.append(tubo('pata', curva(C, 4), np.interp(np.linspace(0, 1, 21), [0, .25, .7, .9, 1], [.17, .16, .085, .085, .11]), 'marco', 8, (.35, .25)))
    P.append(torno('aro', [(.99, .22), (1.05, .25), (1.05, .30), (.99, .33), (.94, .30), (.94, .25), (.99, .22)], 'marco', n, lambda r, z, i, k: i*.03))
    for k in range(4):                                                              # clavos de laton en el faldon
        a = k*pi/2; P.append(modificar(objeto('clavo', *caja((1.10*cos(a), 1.10*sin(a), ALTO-.25), (.03, .06, .06), a), 'laton'), 'SUBSURF', levels=1))
    # almohadon rojo
    cojin = objeto('cojin', *caja((0, 0, ALTO+.075), (.66, .66, .10), .22), 'faja'); modificar(cojin, 'SUBSURF', levels=3)
    for v in cojin.data.vertices:                                                   # esquinas en punta y el medio hundido
        x, y = v.co.x, v.co.y; r = (x*x+y*y)**.5; v.co.xy *= 1+.22*max(0, r-.35)/.3; v.co.z -= .05*max(0, 1-r/.35) if v.co.z > ALTO+.075 else 0
    P.append(cojin)
    for k in range(4):
        a = .22+pi/4+k*pi/2; b = Vector((.74*cos(a), .74*sin(a), ALTO+.06)); d = Vector((cos(a), sin(a), -.25)); P.append(tubo('borla', [b-d*.06, b, b+d*.05, b+d*.17], (.02, .045, .035, .055), 'faja_oscura', 7))
    # el soporte: un palo torneado con una bocha arriba, donde calza la copa
    P.append(torno('soporte', [(.19, ALTO+.09), (.20, ALTO+.14), (.09, ALTO+.18), (.065, ALTO+.26), (.09, ALTO+.31), (.06, ALTO+.36), (.06, ALTO+.44), (.20, ALTO+.50), (.25, ALTO+.60), (.19, ALTO+.70), (.02, ALTO+.75)], 'marco', 18, lambda r, z, i, k: i*.05))
    return juntar('mesita', P)


# ---- la cola: la de verdad, sacada de escorpion.glb, acomodada y colgada de dos sogas

COLA = ['cola1', 'cola2', 'cola3', 'cola4', 'cola5', 'aguijon']
# lo mismo que COLA_ESTIRADA en modelo_escorpion.gd (ancho, largo, alto)
ESTIRADA = [(1.1, 1.2, 1.1), (1.15, 1.3, 1.15), (1.2, 1.4, 1.2), (1.25, 1.5, 1.25), (1.3, 1.6, 1.3), (1.45, 1.9, 1.45)]
# hacia donde apunta cada tramo, en grados: vencida por el peso y con el aguijon levantado
ANGULOS = [-34, -16, 4, 30, 66, 112]
TAMANO_COLA = 1.12                              # el origen es el techo; todo cuelga para abajo

def cola():
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=RAIZ+'/juego/jefes/escorpion/escorpion.glb')
    nuevos = [o for o in bpy.data.objects if o not in antes]; arm = next(o for o in nuevos if o.type == 'ARMATURE'); hueso = {b.name: b.matrix_local.copy() for b in arm.data.bones}
    # cada tramo: dado vuelta para el costado (la cola vive en el plano Y-Z; aca, en X-Z)
    M = {}; p = Vector((0, 0, 0)); puntos = [p.copy()]
    for i, h in enumerate(COLA):
        rest = hueso[h]
        # en su plano: Y del hueso -> direccion (cos, sin); el eje X del hueso queda de costado
        a = radians(ANGULOS[i]); y = Vector((cos(a), 0, sin(a))); x = Vector((0, -1, 0)) if (rest.to_3x3()@Vector((1, 0, 0))).x > 0 else Vector((0, 1, 0)); z = x.cross(y)
        G = Matrix((x, y, z)).transposed().to_4x4(); G.translation = p
        M[h] = G@Matrix.Diagonal((*ESTIRADA[i], 1))@rest.inverted()
        largo = (hueso[COLA[i+1]].translation-rest.translation).length if i < 5 else 1.1; p = p+y*largo*ESTIRADA[i][1]; puntos.append(p.copy())
    M['abdomen2'] = M['cola1']; piezas = []
    for o in [o for o in nuevos if o.type == 'MESH' and o.vertex_groups and o.name.split('.')[0] in ('quitina', 'brillo')]:
        g = {k.index: k.name for k in o.vertex_groups}; me = o.data; fuera = []
        for v in me.vertices:
            w = [(g[e.group], e.weight) for e in v.groups]; t = sum(q for n, q in w if n in COLA); s = sum(q for n, q in w if n in M)
            if t < .02 or s <= 0: fuera.append(v.index); continue
            v.co = sum(((M[n]@v.co)*(q/s) for n, q in w if n in M), Vector())
        bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.verts[i] for i in fuera], context='VERTS'); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        # el corte, limpio: un plano al empezar el primer tramo
        a = radians(ANGULOS[0]); no = Vector((cos(a), 0, sin(a))); r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:], plane_co=no*.16, plane_no=no, clear_inner=True)
        if o.name.startswith('quitina'):
            bordes = [e for e in r['geom_cut'] if isinstance(e, bmesh.types.BMEdge)]; caras = bmesh.ops.triangle_fill(bm, use_beauty=True, edges=bordes)['geom']; me.materials.append(material('carne')); n = len(me.materials)-1
            for f in caras:
                if isinstance(f, bmesh.types.BMFace): f.material_index = n; f.smooth = False
        bm.to_mesh(me); bm.free(); o.vertex_groups.clear(); o.modifiers.clear(); o.parent = None; o.matrix_world = Matrix(); piezas.append(o)
        for m in me.materials: m.name = m.name.split('.')[0]
    for o in nuevos:
        if o not in piezas: bpy.data.objects.remove(o)
    # las dos sogas: varias vueltas alrededor de la cola, un nudo y el tiro hasta el techo
    S = []; abajo = min(p.z for p in puntos)
    sube = max(p.z for p in puntos)+.75
    for i, corre in ((0, 0.), (4, 1.1)):            # la segunda se abre, para no atravesar el aguijon
        a = radians(ANGULOS[i]); y = Vector((cos(a), 0, sin(a))); z = Vector((-sin(a), 0, cos(a))); x = Vector((0, 1, 0)); c = puntos[i]+(puntos[i+1]-puntos[i])*(.42 if i == 0 else .5)
        # el radio real de la cola ahi
        cerca = [v.co-c for o in piezas if o.name.startswith('quitina') for v in o.data.vertices if abs((v.co-c).dot(y)) < .12]; rz = max(abs(q.dot(z)) for q in cerca); rx = max(abs(q.dot(x)) for q in cerca)
        S.append(tubo('vueltas', [c+x*(rx+.03)*cos(t)+z*(rz+.03)*sin(t)+y*(.085*(t/(2*pi)-2)) for t in np.linspace(0, 8*pi, 97)], .048, 'soga', 6, (.8, .2)))
        arriba = c+z*(rz+.06) if abs(z.z) > .5 else c+(-z if z.x < 0 else z)*(rz+.06)
        S.append(modificar(objeto('nudo', *caja(arriba+Vector((0, 0, .06)), (.13, .11, .13), .4), 'soga'), 'SUBSURF', levels=2))
        S.append(tubo('tiro', curva([arriba, arriba+Vector((0, 0, .3)), Vector((arriba.x+corre*.93, 0, sube-.2)), Vector((arriba.x+corre, 0, sube))], 5), .045, 'soga', 6, (.8, .2)))
        for w in (-1, 1): S.append(tubo('cabo', [arriba+Vector((0, 0, .04)), arriba+Vector((.14*w, -.16, .02)), arriba+Vector((.18*w, -.22, -.22))], (.035, .035, .05), 'soga', 5))
    # todo cuelga del origen, centrado
    todo = piezas+S; medio_x = (min(p.x for p in puntos)+max(p.x for p in puntos))/2; T = Matrix.Scale(TAMANO_COLA, 4)@Matrix.Translation((-medio_x, 0, -sube))
    for o in todo: o.data.transform(T)
    sogas = juntar('sogas', S)
    for o in piezas:
        n = o.name.split('.')[0]; o.name = o.data.name = 'cola_'+n
    print('cola: de', round((abajo-sube)*TAMANO_COLA, 2), 'al techo')
    return piezas+[sogas]


for n in ('paja', 'paja_abajo', 'faja', 'faja_oscura', 'marco', 'tabla', 'laton', 'soga', 'carne'): material(n)
s, c = sombrero(), cordones(); exportar('sombrero.glb', [s, c])
m = mesita(); exportar('mesita.glb', [m])
k = cola(); exportar('cola.glb', k)
# el .blend para abrir y mirar: los colores aproximan los del juego, y cada cosa en su lugar
for n, h in {'paja': 'cda158', 'paja_abajo': '7a4f28', 'faja': 'c22a30', 'faja_oscura': '7d1a22', 'marco': '6b3328', 'tabla': 'a8763f', 'laton': 'd9a83a', 'soga': 'c9ab62', 'carne': '9fbf4a'}.items():
    material(n).diffuse_color = (*[(int(h[i:i+2], 16)/255)**2.2 for i in (0, 2, 4)], 1)
for o in (s, c): o.location = (0, 0, ALTO+.42)
for o in k: o.location = (0, 2.5, 7)
bpy.ops.file.pack_all(); bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=AQUI+'/trofeos.blend', compress=True)
