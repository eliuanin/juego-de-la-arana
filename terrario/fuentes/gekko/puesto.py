"""El puesto de guardia de Yamori por dentro: las cuatro paredes, el cielorraso y lo de los rincones.
Uso: python puesto.py juego/terrarios/gekko [pieza ...]   (sin piezas, las hace todas)
Mismas herramientas y ejes (Godot, Y arriba) que ../escorpion/modelos.py. Donde va cada pieza: arena_guardia.tscn.

Yamori camina por el piso, las paredes y el techo como si fueran seis planos lisos, y la arana trepa por las cajas de la
escena: por eso las paredes tienen el frente en z = 0 y TODO va para atras (hasta -0.95), nada sale para el lado de la
pelea. Las paredes no llevan choque. Lo de los rincones si, y entra en 3.6 de cada lado, donde el jefe no llega."""
import os, sys
SALIDA, PIEZAS = sys.argv[1], sys.argv[2:]
sys.argv[1:] = [SALIDA, SALIDA]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
from adornos import *
from adornos import lerp, giro_y, bola, torno, soga
MX, MZ = 29., 23.                                     # medio ancho y medio fondo de la pecera
ALTO, ZOC, DIN = 13., 2.0, 8.6                        # alto del vidrio, de la tabla de abajo y del dintel
def guardar(m, n, *a, **k): m.guardar(SALIDA+'/'+n, *a, **k)
def bloque(a, b): return np.array([(x, y, z) for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])], float)
def cuadro(m, x0, x1, y0, y1, z, mat, uv=(0, 0, 1, 1)):
    """rectangulo que mira a +Z; uv = izquierda, arriba, derecha, abajo de la pintura"""
    u0, v0, u1, v1 = uv; m.sumar([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [(0, 1, 2, 3)], mat, [(u0, v1), (u1, v1), (u1, v0), (u0, v0)])
def rombo(m, x, y, z=-.03, r=.30):
    """tapaclavos de bronce, donde se cruzan las maderas"""
    m.sumar([(x-r, y, z-.05), (x, y-r, z-.05), (x+r, y, z-.05), (x, y+r, z-.05), (x, y, z)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], 'laton')


# ---- las paredes
def armazon(m, L, postes, abierto=()):
    """zocalo, dintel, postes, y arriba el vidrio de la pecera con su borde de metal. abierto = tramos (x0, x1) sin dintel"""
    M = L/2; m.caja((-M, 0, -.9), (M, .4, 0), 'viga_guardia', 9.); m.caja((-M, ALTO-.55, -.95), (M, ALTO, 0), 'marco_pecera', bis=.08); cuadro(m, -M, M, DIN+.6, ALTO-.5, -.80, 'vidrio')
    if M == MX:                                       # los largos llevan el metal de las esquinas
        for l in (-1, 1): m.caja((l*M, 0, -.95), (l*(M+.95), ALTO, -.01), 'marco_pecera', bis=.10)
    tramos = []; x = -M
    for a, b in sorted(abierto): tramos.append((x, a)); x = b
    for a, b in tramos+[(x, M)]: m.caja((a, DIN, -.9), (b, DIN+.6, 0), 'viga_guardia', 9.)
    for x in postes:
        m.caja((x-.42, .3, -.92), (x+.42, DIN+1.0, -.02), 'viga_guardia', 9., .08); rombo(m, x, DIN+.3)
        m.caja((x-.50, .38, -.93), (x+.50, 1.0, -.01), 'hierro_guardia', bis=.05)
def hoja(m, a, b, z, cual, ink=True):
    """una puerta corrediza de papel con su reja. cual = que pintura del atlas"""
    e = .02; c, f = cual % 4, cual//4; cuadro(m, a+.1, b-.1, ZOC, DIN, z, 'papel_guardia', ((c+e)/4, (f+e)/2, (c+1-e)/4, (f+1-e)/2))
    m.caja((a, .4, z-.1), (b, ZOC, z+.05), 'tabla_guardia', 7., .03)
    for x in (a+.15, b-.15): m.caja((x-.15, .4, z-.06), (x+.15, DIN, z+.18), 'reja_guardia', bis=.03)
    for y in (ZOC, DIN-.14): m.caja((a+.2, y-.12, z-.05), (b-.2, y+.12, z+.16), 'reja_guardia', bis=.03)
    for k in range(1, 4): x = lerp(a+.3, b-.3, k/4); cuadro(m, x-.055, x+.055, ZOC, DIN, z+.07, 'reja_fina')
    for k in range(1, 8): y = lerp(ZOC, DIN-.2, k/8); cuadro(m, a+.2, b-.2, y-.055, y+.055, z+.06, 'reja_fina')
    m.tubo([(b-.62, 4.4, z+.10), (b-.62, 5.2, z+.10)], lambda i, w: .13, 'hierro_guardia', 6, cerrar=(True, True))
def fila(m, a, b, cuales, sem):
    """hojas de papel de a hasta b, en dos rieles"""
    n = len(cuales)
    for i, c in enumerate(cuales): hoja(m, lerp(a, b, i/n), lerp(a, b, (i+1)/n), -.52 if i % 2 else -.74, c)
def numero(m, x, y, h, n):
    """un numero de pantallita, de siete palitos"""
    for s in {'2': 'abged', '4': 'fgbc'}[n]: a, b, w, v = dict(a=(0, 1, 1, 0), g=(0, 0, 1, 0), d=(0, -1, 1, 0), f=(-1, .5, 0, 1), b=(1, .5, 0, 1), e=(-1, -.5, 0, 1), c=(1, -.5, 0, 1))[s]; X, Y, W, H = x+a*h*.48, y+b*h, .20 if w else .05, .05 if w else .19; cuadro(m, X-W, X+W, Y-H, Y+H, -.42, 'negro')
def tachas(m, x, y, z, r=.17): m.sumar([(x+r*cos(a), y+r*sin(a), z) for a in np.arange(6)*pi/3]+[(x, y, z+.10)], [(i, (i+1) % 6, 6) for i in range(6)], 'laton')


RED = 4.2; CY = 6.0                                    # la ventana redonda: radio y altura del centro
def pared_fondo():
    """el puesto: la ventana redonda por donde mira la puerta de la casa, y puertas de papel a los costados"""
    m = Malla(); L, W, TOPE = 2*MX, 7.2, 10.8; armazon(m, L, (-MX+.42, -W, W, MX-.42), [(-W, W)]); m.caja((-W-.7, TOPE, -.92), (W+.7, TOPE+.55, -.02), 'viga_guardia', 9.)
    for l in (-W, W): m.caja((l-.42, DIN+.9, -.92), (l+.42, TOPE+.1, -.02), 'viga_guardia', 9., .08)
    n = 72; A = np.linspace(0, 2*pi, n, endpoint=False)+pi/n; V, UV = [], []           # el revoque, con el agujero
    for a in A:
        c, s = cos(a), sin(a); t = min((W-.3)/max(abs(c), 1e-6), ((TOPE-CY) if s > 0 else (CY-.4))/max(abs(s), 1e-6))
        for r in (RED, t): V.append((c*r, CY+s*r, -.30)); UV.append((c*r/14+.5, .5-s*r/14))
    # las esquinas del revoque quedan bien con puntos de mas
    F = [(2*i, 2*i+1, 2*((i+1) % n)+1, 2*((i+1) % n)) for i in range(n)]; m.sumar(V, F, 'yeso', [UV[v] for f in F for v in f])
    for sx in (-1, 1):
        for y, s in ((TOPE, 1), (.4, -1)):
            a = [i for i in range(n) if cos(A[i])*sx > 0 and sin(A[i])*s > 0]; k = [i for i in a if abs(abs(V[2*i+1][0])-(W-.3)) < 1e-3]; q = [i for i in a if i not in k]
            p = V[2*(max(k, key=lambda i: abs(sin(A[i]))))+1]; r = V[2*(max(q, key=lambda i: abs(cos(A[i]))))+1]; T = [p, (sx*(W-.3), y, -.30), r]; f = (0, 1, 2) if sx*s > 0 else (0, 2, 1); m.sumar(T, [f], 'yeso', [(T[v][0]/14+.5, .5-(T[v][1]-CY)/14) for v in f])
    t = np.linspace(0, 2*pi, 73); m.tubo(np.c_[(RED+.12)*np.cos(t), CY+(RED+.12)*np.sin(t), 0*t-.42], lambda i, w: (.40, .36), 'viga_guardia', 8, uv=(1/9, 1), giro=pi/8)      # el aro
    for a in np.arange(8)*pi/4+pi/8: rombo(m, (RED+.14)*cos(a), CY+(RED+.14)*sin(a), -.02, .24)
    for x in (-1.75, 1.75): h = (RED**2-x*x)**.5; m.caja((x-.10, CY-h, -.70), (x+.10, CY+h, -.52), 'reja_guardia', bis=.03)
    h = (RED**2-2.6**2)**.5; m.caja((-h, CY-2.6-.10, -.68), (h, CY-2.6+.10, -.50), 'reja_guardia', bis=.03)
    m.caja((-3.6, 1.0, -.32), (3.6, 1.4, -.02), 'tabla_guardia', 7., .05)              # el estante donde apoya el menton, gastado
    for x in (-2.9, 2.9): m.caja((x-.16, .5, -.32), (x+.16, 1.0, -.06), 'viga_guardia', 9.)
    fila(m, -MX+.84, -W-.42, (0, 4, 1, 2, 5), 3); fila(m, W+.42, MX-.84, (7, 3, 0, 5, 6), 5); guardar(m, 'pared_fondo')


def pared_frente():
    """el hueco de la puerta grande, y a los costados las banderas del castillo. Las hojas y la tranca van sueltas: porton()"""
    m = Malla(); L, W = 2*MX, 8.; armazon(m, L, (-MX+.42, -W, W, MX-.42), [(-W, W)])
    for l in (-W, W): m.caja((l-.42, DIN+.9, -.92), (l+.42, 11.3, -.02), 'viga_guardia', 9., .08)
    m.caja((-W-.9, 10.2, -.92), (W+.9, 11.2, -.02), 'viga_guardia', 9.); m.caja((-W+.4, DIN+.4, -.9), (W-.4, 10.3, -.4), 'tabla_guardia', 7.)
    for s in (-1, 1):
        a, b = (-MX+.84, -W-.42) if s < 0 else (W+.42, MX-.84); fila(m, a, b, (1, 0, 6, 7, 4) if s < 0 else (2, 4, 3, 0, 1), 11+s)
        c = (a+b)/2; tela(m, c, 1.35, 8.15, 1.3, 60+s, -.10)
        m.tubo([(c-1.75, 8.25, -.16), (c+1.75, 8.25, -.16)], lambda i, w: .12, 'laton', 8, cerrar=(True, True))
    guardar(m, 'pared_frente')
def porton():
    """las dos hojas de la puerta grande, con el origen en las bisagras, y la tranca, con el origen en su medio. Las mueve porton_guardia.gd"""
    for s, n in ((-1, 'puerta_izquierda'), (1, 'puerta_derecha')):
        m = Malla()
        for i in range(4): a, b = sorted((s*(.06+i*1.86), s*(.06+(i+1)*1.86-.05))); m.caja((a, .42, -.86), (b, 8.98, -.62-.03*(i % 2)), 'tabla_guardia', 7., .05)
        for y in (1.4, 3.5, 7.3):
            m.caja((s*.2, y-.34, -.62), (s*7.5, y+.34, -.50), 'hierro_guardia', bis=.03)
            for x in (.7, 2.0, 3.3, 4.6, 5.9, 7.1): tachas(m, s*x, y, -.50)
        for x in (2.3, 5.7): m.caja((s*x-.34, 4.4, -.60), (s*x+.34, 6.6, -.44), 'hierro_guardia', bis=.04); m.caja((s*x-.46, 4.6, -.46), (s*x+.46, 4.9, -.03), 'hierro_guardia', bis=.04); m.caja((s*x-.46, 6.1, -.46), (s*x+.46, 6.4, -.03), 'hierro_guardia', bis=.04)
        x, g = (-1.2, .05) if s < 0 else (.9, -.09)                                       # un papel pegado en cada una, para que no entre nada
        V = [(x+u*cos(g)-v*sin(g), 8.2+u*sin(g)+v*cos(g), -.47) for u, v in ((-.42, -1.5), (.42, -1.5), (.42, .72), (-.42, .72))]; m.sumar(V, [(0, 1, 2, 3)], 'papel')
        for v in (.3, -.2, -.7, -1.1): w = .24 if v != .3 else .32; m.sumar([(x+u*cos(g)-(v+q)*sin(g), 8.2+u*sin(g)+(v+q)*cos(g), -.455) for u, q in ((-w, -.07), (w, -.10), (w, .06), (-w, .09))], [(0, 1, 2, 3)], 'faja_oscura')
        m.V = [v-np.array([s*7.5, 0, -.74]) for v in m.V]; guardar(m, n)
    m = Malla(); m.caja((-7.3, -.6, -.19), (7.3, .6, .19), 'tranca', 9., .08); guardar(m, 'tranca')
def tela(m, x, w, arriba, abajo, sem, z=-.12):
    """bandera colgada contra la pared, con el borde de abajo comido"""
    k = np.random.default_rng(sem); n, h = 9, 8; V, UV = [], []; largo = k.uniform(-.2, 1.5, n)*np.r_[1, np.tile([.2, 1.3], n)[:n-1]]
    for i in range(n):
        for j in range(h): t = j/(h-1); y = lerp(arriba, abajo+largo[i], t); V.append((x+(i/(n-1)*2-1)*w, y, z+.055*sin(i*1.7+j*.35)*(.3+t)-.02)); UV.append((i/(n-1), (arriba-y)/(arriba-abajo)))
    F = [(i*h+j+1, (i+1)*h+j+1, (i+1)*h+j, i*h+j) for i in range(n-1) for j in range(h-1)]; m.sumar(V, F, 'bandera_guardia', [UV[v] for f in F for v in f])


def pared_izquierda():
    """las noches: los tablones donde las fue contando, de a cinco, hasta que se acabo la pared"""
    m = Malla(); L, W = 2*MZ, 8.6; armazon(m, L, (-MZ+.42, -W, 0, W, MZ-.42))
    for a, b, q in ((-W+.42, -.42, 0), (.42, W-.42, 0)): cuadro(m, a, b, .4, DIN, -.45, 'noches', (0, 0, .8, .98) if a < 0 else (.2, .02, 1, 1))
    for x in (-W+.42, -.42-.2, .42, W-.62): m.caja((x, .4, -.45), (x+.2, DIN, -.25), 'reja_guardia', bis=.03)
    fila(m, -MZ+.84, -W-.42, (5, 0, 2), 23); fila(m, W+.42, MZ-.84, (1, 3, 4), 25); guardar(m, 'pared_izquierda')


def pared_derecha():
    """pasar lista: una tablita por soldado, todas dadas vuelta menos la suya. Abajo, las lanzas que nadie vino a buscar"""
    m = Malla(); L, W = 2*MZ, 8.6; armazon(m, L, (-MZ+.42, -W, W, MZ-.42))
    m.caja((-W+.42, .4, -.90), (W-.42, DIN, -.62), 'tabla_guardia', 7., .03); cuadro(m, -7.6, 7.6, 2.6, 8.1, -.46, 'placas', (0, 0, 1, 1))
    for a, b in (((-7.9, 8.05, -.62), (7.9, 8.4, -.20)), ((-7.9, 2.3, -.62), (7.9, 2.65, -.20)), ((-7.9, 2.3, -.62), (-7.55, 8.4, -.22)), ((7.55, 2.3, -.62), (7.9, 8.4, -.22))): m.caja(a, b, 'viga_guardia', 9., .06)
    for x in (-7.7, 7.7):
        for y in (2.48, 8.22): rombo(m, x, y, -.12, .22)
    for i, y in enumerate((.85, 1.65)):                                                  # lanzas acostadas en sus ganchos
        s = 1 if i else -1; m.tubo([(-7.0*s, y, -.30), (5.4*s, y, -.30)], lambda i, w: .13, 'laca_oscura', 7, cerrar=(True, True)); m.tubo([(5.3*s, y, -.30), (5.8*s, y, -.30)], lambda i, w: .18, 'laton', 7, cerrar=(True, True))
        m.sumar([(5.8*s, y-.16, -.28), (5.8*s, y+.16, -.28), (7.2*s, y+.22, -.28), (7.8*s, y, -.28), (7.2*s, y-.10, -.28)], [(0, 1, 2, 3, 4)[::-s]], 'acero')
        for x in (-4.5, 0, 4.0): m.caja((x-.14, y-.32, -.62), (x+.14, y-.12, -.10), 'hierro_guardia', bis=.03); m.caja((x-.14, y-.2, -.20), (x+.14, y+.14, -.08), 'hierro_guardia', bis=.03)
    m.caja((3.6, 9.8, -.78), (6.6, 11.6, -.45), 'negro_laca', bis=.12); cuadro(m, 3.95, 6.25, 10.15, 11.25, -.44, 'pantalla')      # el termometro pegado al vidrio
    for i, n in enumerate('24'): numero(m, 4.35+i*.72, 10.7, .42, n)
    m.caja((5.72, 10.92, -.44), (5.90, 11.08, -.42), 'negro', bis=0)
    fila(m, -MZ+.84, -W-.42, (4, 7, 0), 33); fila(m, W+.42, MZ-.84, (0, 2, 5), 35); guardar(m, 'pared_derecha')


# ---- el cielorraso
def cielorraso():
    """cuadros pintados con el escudo del castillo, como en los palacios. y = 0 es el plano del techo: todo va para arriba.
    Es solo la vuelta: en el medio queda a la vista la tapa de tejido del terrario"""
    m = Malla(); X, Z, nx, nz = MX, MZ, 10, 8; k = np.random.default_rng(12); dx, dz = 2*X/nx, 2*Z/nz; faltan = {(2, 1), (7, 5), (8, 5), (4, 6)}; humo = {(3, 3), (6, 2), (5, 5), (1, 5), (7, 3), (4, 1)}
    for i in range(nx):
        for j in range(nz):
            if (i, j) in faltan or 2 <= i < nx-2 and 2 <= j < nz-2: continue
            c = 2 if (i, j) in humo else 3 if k.random() < .10 else (i+j) % 2; u, v = c % 2*.5, c//2*.5; e = .004
            x0, x1, z0, z1 = -X+i*dx, -X+(i+1)*dx, -Z+j*dz, -Z+(j+1)*dz; y = .42; m.sumar([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], [(0, 1, 2, 3)], 'techo_guardia', [(u+e, v+e), (u+.5-e, v+e), (u+.5-e, v+.5-e), (u+e, v+.5-e)])
    for i in range(nx+1):
        x = -X+i*dx; g = .30 if i in (0, 2, nx-2, nx) else .17
        for a, b in ((-Z, Z),) if i <= 2 or i >= nx-2 else ((-Z, -Z+2*dz), (Z-2*dz, Z)): m.caja((x-g, .0, a), (x+g, .55, b), 'viga_guardia', 9., .05)
    for j in range(nz+1):
        z = -Z+j*dz; g = .30 if j in (0, 2, nz-2, nz) else .17
        for a, b in ((-X, X),) if j <= 2 or j >= nz-2 else ((-X, -X+2*dx), (X-2*dx, X)): m.caja((a, .02, z-g), (b, .54, z+g), 'viga_guardia', 9., .05)
    m.caja((-.45, .06, -Z+2*dz), (.45, .5, Z-2*dz), 'marco_pecera', bis=.05)             # el travesano de la tapa
    for i in (2, nx-2):
        for j in (2, nz-2):
            x, z, r = -X+i*dx, -Z+j*dz, .42; m.sumar([(x-r, .01, z), (x, .01, z-r), (x+r, .01, z), (x, .01, z+r), (x, -.05, z)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], 'laton')
    guardar(m, 'cielorraso')


# ---- los rincones: el rincon de las paredes en 0,0 hacia +X +Z, hasta 3.7 de cada lado
def poner(m, q, p, giro=0., e=1.):
    """suma la malla q girada y movida"""
    mapa = []
    V = np.concatenate(q.V)@np.diag([e]*3); V = giro_y(V, giro)+np.array(p, float); u = 0; por = {}
    for f, k in zip(q.F, q.M): por.setdefault(k, []).append((f, q.UV[u:u+len(f)])); u += len(f)
    for k, L in por.items(): m.sumar(V, [f for f, _ in L], q.mats[k], [t for _, uv in L for t in uv])
def armadura(sem, cuerno):
    """la armadura vacia de un companero, sentada en su caja, mirando a +Z. Mide 5.2 de alto"""
    m = Malla(); m.caja((-1.0, 0, -.85), (1.0, 1.25, .85), 'laca_oscura', bis=.08); m.caja((-1.06, 1.05, -.9), (1.06, 1.3, .9), 'negro_laca', bis=.05)
    for x in (-.7, .7): m.caja((x-.10, .1, .84), (x+.10, 1.2, .93), 'laton', bis=.02)
    m.tubo([(0, 1.2, -.1), (0, 4.1, -.1)], lambda i, w: .12, 'viga_guardia', 6)
    def faja(y0, y1, r0, r1, mat, p=.78):                                                 # una tira de placas alrededor
        A = np.linspace(0, 2*pi, 14, endpoint=False); V = [(r*cos(a), y, r*p*sin(a)-.05) for y, r in ((y0, r0), (y1, r1)) for a in A]; m.sumar(V, [(j, 14+j, 14+(j+1) % 14, (j+1) % 14) for j in range(14)], mat)
    for i in range(5): y = 1.95+i*.30; faja(y, y+.27, .92-.015*i+.05, .92-.015*i, 'faja_oscura' if i % 2 else 'laca_oscura')
    for i in range(3):                                                                    # la pollera
        for q in range(5): a = pi*q/4; c = np.array([cos(a)*.98, 0, sin(a)*.82]); t = np.array([-sin(a), 0, cos(a)])*.30; o = np.array([cos(a), 0, sin(a)])*.12; m.sumar([c-t+o*(3-i)*.8+[0, 1.32+i*.22, 0], c+t+o*(3-i)*.8+[0, 1.32+i*.22, 0], c+t+o*(2-i)*.8+[0, 1.56+i*.22, 0], c-t+o*(2-i)*.8+[0, 1.56+i*.22, 0]], [(3, 2, 1, 0)], 'faja_oscura' if i % 2 else 'laca_oscura')
    for s in (-1, 1):
        for i in range(4): y = 3.35-i*.30; x0, x1 = 1.02+i*.09, 1.16+i*.10; m.caja((s*x0, y-.27, -.62), (s*x1, y, .52), 'laca_oscura' if i % 2 else 'faja_oscura', bis=.03)
        m.caja((s*.55, 3.28, -.42), (s*1.2, 3.42, .34), 'negro_laca', bis=.04)
    m.tubo([(-.75, 3.0, .75), (-.35, 2.7, .84), (0, 2.6, .86), (.35, 2.7, .84), (.75, 3.0, .75)], lambda i, w: .07, 'soga', 5)
    q = Malla(); torno(q, [(1.12, 3.55), (1.02, 3.78), (.90, 3.80), (.98, 4.0), (.80, 4.02), (.82, 4.12), (.78, 4.45), (.60, 4.78), (.30, 4.95), (.02, 5.0)], 'negro_laca', 16); V = q.V[0]
    V[:, 1] = np.where((V[:, 1] < 4.05) & (V[:, 2] > .35), 4.08, V[:, 1]); m.sumar(V, q.F, 'negro_laca'); torno(m, [(.10, 5.12), (.16, 5.0), (.16, 4.94)], 'laton', 8)
    m.sumar([(-.52, 4.10, .72), (.52, 4.10, .72), (.34, 4.02, 1.08), (-.34, 4.02, 1.08)], [(0, 3, 2, 1)], 'laca_oscura')
    m.caja((-.36, 3.45, .10), (.36, 4.0, .46), 'negro', bis=.12)                            # adentro no hay nadie
    if cuerno == 0:
        for s in (-1, 1): m.tubo([(s*.16, 4.25, .80), (s*.62, 4.62, .86), (s*.86, 5.2, .80)], lambda i, w: (.10, .06, .02)[i], 'laton', 5)
    if cuerno == 1: a = np.linspace(.15, pi-.15, 11); m.sumar([(r*cos(w), 5.0-r*sin(w)*k+.12, .84) for r, k in ((.70, .95), (.62, .60)) for w in a], [(i, i+1, 12+i, 11+i) for i in range(10)], 'laton')
    if cuerno == 2: m.tubo([(0, 4.2, .82), (0, 5.5, .80)], lambda i, w: (.09, .02)[i], 'laton', 5)
    return m
def rincon_armaduras():
    m = Malla(); m.caja((.02, -.1, .02), (3.7, .35, 3.7), 'tabla_guardia', 7., .05)
    poner(m, armadura(1, 1), (1.15, .35, 1.15), pi/4); poner(m, armadura(2, 0), (2.75, .35, .92), pi/7, .78); poner(m, armadura(3, 2), (.92, .35, 2.75), pi/2-pi/7, .78)
    m.caja((2.5, .35, 2.5), (3.4, .55, 3.4), 'negro_laca', bis=.04); torno_en(m, (2.95, .55, 2.95), [(.02, .06), (.22, .10), (.30, .30), (.26, .30), (.18, .02)][::-1], 'piedra_clara', 10)      # el cuenco de la ofrenda
    guardar(m, 'rincon_armaduras', [bloque((.02, -.3, .02), (3.7, .35, 3.7)), np.array([(x, y, z) for x, z in ((.02, .02), (3.6, .02), (3.6, 1.6), (1.6, 3.6), (.02, 3.6)) for y in (.3, 4.4)])])
def torno_en(m, c, perf, mat, n=10):
    q = Malla(); torno(q, perf, mat, n); m.sumar(q.V[0]+np.array(c), q.F, mat)
def rincon_lanzas():
    """el armero: lanzas de pie, dos quebradas, y las banderas enrolladas"""
    m = Malla(); k = np.random.default_rng(3); m.caja((.02, -.1, .02), (3.6, .30, 2.2), 'tabla_guardia', 7., .05); m.caja((.02, -.1, 2.1), (1.5, .30, 3.6), 'tabla_guardia', 7., .05)
    for y in (2.6, 6.2): m.caja((.05, y, 1.15), (3.6, y+.3, 1.5), 'viga_guardia', 9.)
    for x in (.12, 3.4): m.caja((x-.10, .2, 1.1), (x+.22, 7.2, 1.55), 'viga_guardia', 9.)
    for i, x in enumerate((.62, 1.17, 1.72, 2.27, 2.82)):
        roto = i in (1, 3); al = (4.6, 5.5)[i//2] if roto else k.uniform(8.2, 9.3); z = .86; m.tubo([(x, .3, z), (x+.02, al*.5, z), (x, al, z)], lambda i, w: .11, 'laca_oscura' if i % 2 == 0 else 'negro_laca', 7, cerrar=(True, True))
        if roto:
            for g in range(4): a = g*1.6; m.sumar([(x+.10*cos(a), al-.05, z+.10*sin(a)), (x+.10*cos(a+1.4), al-.05, z+.10*sin(a+1.4)), (x+.05*cos(a), al+k.uniform(.25, .6), z+.05*sin(a))], [(0, 1, 2)], 'carne_madera')
        else:
            m.tubo([(x, al-.7, z), (x, al+.05, z)], lambda i, w: .15, 'laton', 7); q = [(x-.17, al, z), (x, al, z+.07), (x+.17, al, z), (x, al, z-.07), (x-.21, al+.55, z), (x, al+.55, z+.08), (x+.21, al+.55, z), (x, al+.55, z-.08), (x, al+1.6, z)]
            m.sumar(q, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 8), (5, 6, 8), (6, 7, 8), (7, 4, 8)], 'acero')
    for x, z, h, c in ((.55, 2.55, 6.6, 'faja_oscura'), (1.05, 3.05, 5.8, 'azul_guardia')):
        m.tubo([(x, .3, z), (x*.7, h+1, z*.9)], lambda i, w: .08, 'laton', 6); m.tubo([lerp(np.array([x, .3, z]), np.array([x*.7, h+1, z*.9]), t) for t in (.22, .3, .6, .88, .93)], lambda i, w: (.12, .34, .30, .32, .12)[i]*(1+.12*sin(w*3)), c, 9); m.tubo([lerp(np.array([x, .3, z]), np.array([x*.7, h+1, z*.9]), t) for t in (.55, .575)], lambda i, w: .36, 'soga', 9)
    guardar(m, 'rincon_lanzas', [bloque((.02, -.3, .02), (3.6, 7.2, 1.55)), bloque((.02, -.3, 1.5), (1.5, 6., 3.6))])
def farol_muerto(m, p, r, giro, inc, k):
    """un farol quemado: aros, costillas y el papel que quedo"""
    q = Malla(); per = [(.42, -1.0), (.74, -.72), (.95, -.25), (.95, .25), (.74, .72), (.42, 1.0)]
    for y in (-1.02, .92): torno(q, [(.44, y), (.46, y+.12), (.02, y+.12)], 'negro_laca', 10); torno(q, [(.02, y), (.44, y)], 'negro_laca', 10)
    A = np.arange(10)*2*pi/10
    j0, i0, ancho = k.uniform(0, 10), k.uniform(1, 3), k.uniform(1.6, 2.6)                    # por donde se quemo
    for i in range(5):
        for j in range(10):
            lejos = np.hypot(((j-j0+5) % 10-5), (i-i0)*1.2)
            if lejos > ancho: a, b = A[j], A[(j+1) % 10]; (r0, y0), (r1, y1) = per[i], per[i+1]; q.sumar([(r0*cos(a), y0, r0*sin(a)), (r0*cos(b), y0, r0*sin(b)), (r1*cos(b), y1, r1*sin(b)), (r1*cos(a), y1, r1*sin(a))], [(3, 2, 1, 0)], 'papel_quemado' if lejos < ancho+1.1 else 'papel_viejo')
    for (rr, y) in per[1:-1]: t = np.linspace(0, 2*pi, 13); q.tubo(np.c_[rr*np.cos(t), 0*t+y, rr*np.sin(t)], lambda i, w: .035, 'reja_guardia', 4)
    V = np.concatenate(q.V)*r; c, s = cos(inc), sin(inc); V = V@np.array([[1, 0, 0], [0, c, s], [0, -s, c]]); V = giro_y(V, giro); V[:, 1] -= V[:, 1].min(); V += np.array(p, float); u = 0; por = {}
    for f, w in zip(q.F, q.M): por.setdefault(w, []).append(f)
    for w, L in por.items(): m.sumar(V, L, q.mats[w])
def rincon_descanso():
    """donde tendria que dormir: el colchon doblado, sin usar, el te frio, y los faroles que ya quemo"""
    m = Malla(); k = np.random.default_rng(31); y = 0
    m.caja((.02, -.1, .02), (3.7, .25, 3.7), 'tabla_guardia', 7., .05)
    for i, (h, c) in enumerate(((.62, 'trapo_crema'), (.55, 'azul_guardia'), (.62, 'trapo_crema'), (.40, 'faja_oscura'))): e = .05*(i % 2); m.caja((.15+e, .25+y, .15+e), (2.35-e, .25+y+h, 1.95-e), c, bis=.20); y += h-.03
    m.tubo([(.35, .25+y+.28, .95), (2.1, .25+y+.28, .95)], lambda i, w: .30, 'laca_oscura', 10, cerrar=(True, True))
    farol_muerto(m, (.95, .25, 2.95), .72, .3, 1.35, k); farol_muerto(m, (2.35, .25, 3.05), .62, 1.9, .25, k); farol_muerto(m, (1.55, 1.05, 2.95), .55, 2.4, 1.2, k); farol_muerto(m, (3.05, .25, 2.2), .50, .9, 1.5, k)
    m.caja((2.6, .25, .35), (3.55, .75, 1.35), 'negro_laca', bis=.05); torno_en(m, (3.05, .75, .85), [(.16, .02), (.26, .16), (.28, .42), (.24, .42), (.20, .12), (.02, .10)], 'piedra_clara', 10)
    guardar(m, 'rincon_descanso', [bloque((.02, -.3, .02), (3.7, .25, 3.7)), bloque((.05, .2, .05), (2.35, 2.35, 2.0)), bloque((.1, .2, 2.0), (3.5, 1.6, 3.65))])


TODAS = [pared_fondo, pared_frente, porton, pared_izquierda, pared_derecha, cielorraso, rincon_armaduras, rincon_lanzas, rincon_descanso]
for f in TODAS:
    if not PIEZAS or f.__name__ in PIEZAS: f()
