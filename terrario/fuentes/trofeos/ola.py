"""Lo que se ve del coletazo del tambor, hecho en Blender: la ola con garras de espuma (como las de los grabados
japoneses), la corona que salpica donde pega la cola y una gota. El charco y el rastro del piso son planos: los hace charco.gdshader.
Uso: python ola.py   (necesita bpy; escribe juego/trofeos/ola.glb y ola.blend aca al lado)
Ejes de Blender: Z arriba, avanza hacia -Y (en Godot, +Z). Origen en el piso, debajo de la cresta.
La ola y la corona se animan con formas (shape keys): "nace" es chica y sin rulo, sin formas esta entera, y "rompe" ya cayo.
Los colores los ponen ola.gdshader y espuma.gdshader segun el nombre del material."""
import bpy, os
import numpy as np
from math import pi, sin, cos
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(AQUI+'/../../..')
bpy.ops.wm.read_factory_settings(use_empty=True)
azar = np.random.default_rng(5)
FORMAS = ('entera', 'nace', 'rompe')


class Pieza:
    """junta partes que existen en las tres formas con los mismos vertices"""
    def __init__(self, nombre): self.nombre = nombre; self.V = {f: [] for f in FORMAS}; self.F = []; self.M = []; self.UV = []; self.mats = []
    def sumar(self, V, F, mat, UV=None):
        """V: una lista de puntos, o un diccionario con una por forma. UV: una por vertice"""
        if not isinstance(V, dict): V = {f: V for f in FORMAS}
        P = np.asarray(V['entera'], float); vol = sum(P[c[0]].dot(np.cross(P[c[i]], P[c[i+1]])) for c in F for i in range(1, len(c)-1))
        if vol < 0: F = [c[::-1] for c in F]      # todas las caras miran para afuera
        b = len(self.V['entera']); n = len(V['entera'])
        for f in FORMAS: assert len(V[f]) == n; self.V[f] += [tuple(map(float, p)) for p in V[f]]
        if mat not in self.mats: self.mats.append(mat)
        UV = UV if UV is not None else [(0, 0)]*n
        for c in F: self.F.append(tuple(b+i for i in c)); self.M.append(self.mats.index(mat)); self.UV += [UV[i] for i in c]
    def hacer(self, formas=True):
        me = bpy.data.meshes.new(self.nombre); me.from_pydata(self.V['entera'], [], self.F)
        for m in self.mats: me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        me.uv_layers.new().data.foreach_set('uv', np.array(self.UV, float).ravel()); me.polygons.foreach_set('material_index', self.M)
        me.polygons.foreach_set('use_smooth', [True]*len(self.F)); me.update()
        o = bpy.data.objects.new(self.nombre, me); bpy.context.scene.collection.objects.link(o)
        if formas:
            o.shape_key_add(name='Basis')
            for f in FORMAS[1:]: o.shape_key_add(name=f).data.foreach_set('co', np.array(self.V[f]).ravel())
        return o


def suave(P, n):
    """n puntos parejos sobre la curva que pasa por P (Catmull-Rom)"""
    P = np.asarray(P, float); Q = np.vstack([2*P[0]-P[1], P, 2*P[-1]-P[-2]]); S = []
    for t in np.linspace(0, len(P)-1, n):
        i = min(int(t), len(P)-2); u = t-i; a, b, c, d = Q[i:i+4]
        S.append(.5*(2*b+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-a-3*c+d)*u**3))
    return np.array(S)

def bola():
    """una bola de pocas caras, de radio 1"""
    V = [(0, 0, 1)]+[(sin(a)*cos(b), sin(a)*sin(b), cos(a)) for a in np.linspace(0, pi, 7)[1:-1] for b in np.linspace(0, 2*pi, 10, endpoint=False)]+[(0, 0, -1)]
    F = [(0, 1+j, 1+(j+1) % 10) for j in range(10)]
    for i in range(4): F += [(1+i*10+j, 1+(i+1)*10+j, 1+(i+1)*10+(j+1) % 10, 1+i*10+(j+1) % 10) for j in range(10)]
    return np.array(V), F+[(51, 41+(j+1) % 10, 41+j) for j in range(10)]
BOLA = bola()

def tubo(C, R, lados=6):
    """tubo por los centros C que se afina segun R; termina en punta"""
    C = np.asarray(C, float); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]+1e-9
    n = np.cross(T[0], (1., .13, .07)); V = []
    for c, t, r in zip(C, T, R):
        n = n-t*n.dot(t); n /= np.linalg.norm(n)+1e-9; b = np.cross(t, n); V += [c+r*(n*cos(2*pi*j/lados)+b*sin(2*pi*j/lados)) for j in range(lados)]
    F = [(i*lados+j, i*lados+(j+1) % lados, (i+1)*lados+(j+1) % lados, (i+1)*lados+j) for i in range(len(C)-1) for j in range(lados)]
    return V, F+[tuple(range(lados))[::-1], tuple((len(C)-1)*lados+j for j in range(lados))]


# ---- la ola: el perfil (adelante, alto) de atras hacia adelante. El lomo sube, hace el rulo y vuelve por la panza

ANCHO = 1.4                                      # medio ancho: OndaTambor.MEDIO
PERFIL = {
    'entera': [(-1.55, -.2), (-1.15, .10), (-.78, .50), (-.44, 1.02), (-.08, 1.45), (.32, 1.68), (.70, 1.60), (.93, 1.32), (.70, 1.38), (.40, 1.22), (.18, .88), (.12, .50), (.22, .15), (.42, -.2)],
    'nace': [(-.95, -.2), (-.76, -.02), (-.56, .12), (-.36, .27), (-.16, .40), (.04, .47), (.20, .44), (.31, .34), (.29, .31), (.27, .26), (.28, .18), (.30, .10), (.35, 0), (.42, -.2)],
    'rompe': [(-1.25, -.2), (-.95, .02), (-.62, .17), (-.25, .33), (.12, .47), (.52, .55), (.90, .46), (1.18, .20), (1.10, .18), (1.02, .16), (.98, .12), (.96, .06), (.98, 0), (1.02, -.2)]}
NV, NU = 40, 37; LABIO = 7/13                    # en que parte del perfil esta la punta del rulo
CURVAS = {f: suave(p, NV) for f, p in PERFIL.items()}

def en_ola(f, u, v):
    """el punto de la ola a lo ancho (u, de -1 a 1) y a lo largo del perfil (v, de 0 a 1)"""
    t = np.clip(v, 0, 1)*(NV-1); i = min(int(t), NV-2); a, z = CURVAS[f][i]*(1-t+i)+CURVAS[f][i+1]*(t-i)
    h = (1-.72*abs(u)**2.4)*(1+(.05*sin(5.1*u+1)+.03*sin(11*u)))  # mas baja en las puntas, y desprolija
    return np.array((ANCHO*u, -(a*h-.45*u*u), z*h if z > 0 else z))

def ola():
    p = Pieza('ola'); U = np.linspace(-1, 1, NU); W = np.linspace(0, 1, NV)
    V = {f: [en_ola(f, u, v) for u in U for v in W] for f in FORMAS}
    F = [(i*NV+j, (i+1)*NV+j, (i+1)*NV+j+1, i*NV+j+1) for i in range(NU-1) for j in range(NV-1)]
    F += [tuple(range(NV)), tuple((NU-1)*NV+j for j in range(NV))[::-1]]
    p.sumar(V, F, 'ola_agua', [((u+1)/2, v) for u in U for v in W])
    # la espuma: bolas apretadas sobre el labio, algunas mas atras y otras al pie
    B, BF = BOLA; bolas = [(u, LABIO+azar.normal(0, .010), azar.uniform(.085, .15)) for u in np.linspace(-.97, .97, 25)]
    bolas += [(u, LABIO-.075+azar.normal(0, .016), azar.uniform(.05, .10)) for u in np.linspace(-.9, .9, 17)]
    bolas += [(u, .955, azar.uniform(.07, .15)) for u in np.linspace(-.98, .98, 17)]
    for u, v, r in bolas:
        u += azar.normal(0, .012); g = 1-.45*u*u; e = azar.uniform(.8, 1.25, 3); tam = {'entera': 1, 'nace': .5, 'rompe': 1.35 if v < .9 else 1.1}
        p.sumar({f: en_ola(f, u, v)+B*e*r*g*tam[f] for f in FORMAS}, BF, 'ola_espuma')
    # la espuma del lomo, que es lo que se ve jugando: una hilera en lo mas alto y lenguas que chorrean para atras
    for u in np.linspace(-.95, .95, 21):
        r = azar.uniform(.11, .19)*(1-.45*u*u); v = .43+azar.normal(0, .012)
        p.sumar({f: en_ola(f, u, v)+B*azar.uniform(.9, 1.1)*r*{'entera': 1, 'nace': .5, 'rompe': 1.3}[f] for f in FORMAS}, BF, 'ola_espuma')
    for k, u in enumerate(np.linspace(-.86, .86, 8)):
        baja = (.30 if k % 2 else .17)*azar.uniform(.8, 1.2); T = {}
        for f in FORMAS:
            C = suave([en_ola(f, u+.05*sin(3*q+k), .43-baja*q) for q in np.linspace(0, 1, 6)], 11); R = np.interp(np.linspace(0, 1, 11), [0, .4, .75, .9, 1], [.105, .060, .050, .062, .012])*(1-.4*u*u)
            T[f] = tubo(C, R*(.55 if f == 'nace' else 1), 7)
        p.sumar({f: T[f][0] for f in FORMAS}, T['entera'][1], 'ola_espuma')
    # las garras: de cada bola grande salen dedos que caen y se enganchan para atras
    for k, u in enumerate(np.linspace(-.92, .92, 13)):
        g = (1-.45*u*u)*azar.uniform(.8, 1.15)
        for dedo in range(3):
            s = (dedo-1)*.115+azar.normal(0, .02); L = g*(1. if dedo == 1 else .72)*(1.1 if k % 2 else .85); C = {}
            for f in FORMAS:
                b = en_ola(f, u, LABIO)+np.array((s*.5, 0, 0)); q = {'entera': [(0, 0), (.17, -.02), (.29, -.13), (.29, -.29), (.20, -.38)], 'nace': [(0, 0), (.05, 0), (.09, -.03), (.11, -.07), (.10, -.10)], 'rompe': [(0, 0), (.16, .10), (.33, .12), (.47, .04), (.54, -.10)]}[f]
                C[f] = suave([b+np.array((s*L*i/2.2, -a*L, z*L)) for i, (a, z) in enumerate(q)], 9)
            R = np.interp(np.linspace(0, 1, 9), [0, .35, .8, 1], [.075, .060, .034, .006])*g
            T = {f: tubo(C[f], R*(.5 if f == 'nace' else 1)) for f in FORMAS}; p.sumar({f: T[f][0] for f in FORMAS}, T['entera'][1], 'ola_espuma')
    return p.hacer()


# ---- la corona: el agua que salta en redondo donde pega la cola. Radio 1 y pico

def corona():
    """una copa de agua: una lamina con espesor, de borde desparejo, y en cada pico un dedo que se suelta en gotas"""
    p = Pieza('corona'); n = 13; B, BF = BOLA; M = 104; K = 9
    ang = np.array([2*pi*k/n+azar.normal(0, .07) for k in range(n)]); alto = np.array([azar.uniform(.80, 1.30)*(1 if k % 2 else .74) for k in range(n)])
    def pico(a):                                  # cuanto sube el borde en ese angulo: 0 en los valles
        d = (a-ang+pi) % (2*pi)-pi; return max(h*np.exp(-(x/.15)**2) for x, h in zip(d, alto))
    # por forma: radio abajo y arriba, alto del valle y del pico, espesor
    G = {'entera': (.52, .98, .34, .58, .085), 'nace': (.36, .48, .03, .13, .05), 'rompe': (1.15, 1.45, .02, .16, .05)}; V = {}
    for f, (r0, r1, valle, sube, e) in G.items():
        V[f] = []
        for i in range(M):
            a = 2*pi*i/M; h = valle+sube*pico(a)
            for k in range(2*K):                  # sube por afuera y baja por adentro
                t = (k if k < K else 2*K-1-k)/(K-1); g = e*(1-.8*t)*(1 if k < K else -1)
                r = r0+(r1-r0)*t**1.7*(.75+.25*h/(valle+sube))+g*.5; V[f].append((r*cos(a), r*sin(a), -.15+(h+.15)*t))
    F = [(i*2*K+k, ((i+1) % M)*2*K+k, ((i+1) % M)*2*K+k+1, i*2*K+k+1) for i in range(M) for k in range(2*K-1)]
    p.sumar(V, F, 'ola_agua', [(i/M, .05+.44*(k if k < K else 2*K-1-k)/(K-1)) for i in range(M) for k in range(2*K)])
    for a, h in zip(ang, alto):
        d = np.array((cos(a), sin(a), 0)); C = {}
        for f, (r0, r1, valle, sube, e) in G.items():
            z = valle+sube*h; b = d*(r1-.03)+np.array((0, 0, z-.10)); L = {'entera': .34*h, 'nace': .05, 'rompe': .30}[f]
            C[f] = suave([b, b+d*L*.35+np.array((0, 0, L*.55)), b+d*L*.85+np.array((0, 0, L*(.85 if f != 'rompe' else .1)))], 9)
        R = np.interp(np.linspace(0, 1, 9), [0, .5, 1], [.085, .055, .035]); T = {f: tubo(C[f], R*{'entera': 1, 'nace': .5, 'rompe': .7}[f], 8) for f in FORMAS}
        p.sumar({f: T[f][0] for f in FORMAS}, T['entera'][1], 'ola_agua', [(a/6.2832, .44+.09*i/8) for i in range(9) for _ in range(8)])
        for r, corre in ((azar.uniform(.060, .090), 0), (azar.uniform(.035, .055), .16), (azar.uniform(.02, .04), .30)):
            p.sumar({f: C[f][-1]+(d*corre+np.array((azar.normal(0, .02), azar.normal(0, .02), corre*.7)))*{'entera': 1, 'nace': .2, 'rompe': 1.5}[f]+B*r*{'entera': 1, 'nace': .4, 'rompe': .8}[f] for f in FORMAS}, BF, 'ola_espuma')
    # espuma suelta sobre el borde
    for i in range(46):
        a = azar.uniform(0, 2*pi); r = azar.uniform(.025, .055); w = azar.normal(0, .02, 3)
        p.sumar({f: np.array((r1*cos(a), r1*sin(a), valle+sube*pico(a)))+w*{'entera': 1, 'nace': .4, 'rompe': 2}[f]+B*r*{'entera': 1, 'nace': .4, 'rompe': 1.2}[f] for f, (r0, r1, valle, sube, e) in G.items()}, BF, 'ola_espuma')
    return p.hacer()


def gota():
    p = Pieza('gota'); B, BF = BOLA; p.sumar([(x*(1-.45*max(z, 0)), y*(1-.45*max(z, 0)), z*(1.7 if z > 0 else 1)) for x, y, z in B], BF, 'ola_espuma'); return p.hacer(False)


O = [ola(), corona(), gota()]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=RAIZ+'/juego/trofeos/ola.glb', export_format='GLB', use_selection=True, export_materials='EXPORT', export_image_format='NONE', export_animations=False, export_morph=True, export_morph_normal=True)
print('LISTO', {o.name: sum(len(p.vertices)-2 for p in o.data.polygons) for o in O})
# el .blend para mirar: cada cosa en su lugar, con colores parecidos
for n, h in {'ola_agua': '23688c', 'ola_espuma': 'fff5dc'}.items():
    bpy.data.materials[n].diffuse_color = (*[(int(h[i:i+2], 16)/255)**2.2 for i in (0, 2, 4)], 1)
for o, x in zip(O, (0, 4, 8)): o.location.x = x
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=AQUI+'/ola.blend', compress=True)
