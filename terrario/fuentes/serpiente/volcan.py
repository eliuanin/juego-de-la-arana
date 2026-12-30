"""El terrario de Kiyohime por dentro: basalto negro, el campanario roto, la rama en diagonal, la muda, la lampara y el bebedero.
Uso: python volcan.py juego/terrarios/serpiente [pieza ...]   (sin piezas, las hace todas)
Mismas herramientas y ejes (Godot, Y arriba) que ../escorpion/modelos.py. Donde va cada pieza: arena_serpiente.tscn.

Todo lo que se trepa son columnas de seis lados, con costados derechos y tapa plana, y el choque es la misma forma que se ve.
Las columnas siguen una sola red (COLUMNA), la misma que pinta el piso en piso_volcan.gdshader."""
import os, sys
SALIDA, PIEZAS = sys.argv[1], sys.argv[2:]
sys.argv[1:] = [SALIDA, SALIDA]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
from adornos import *
from adornos import lerp, bola, torno, tubo_choque
MX, MZ, ALTO = 42., 30., 18.                          # medio ancho, medio fondo y alto
COLUMNA = 2.0                                         # del centro de la columna a la punta
LADO = COLUMNA*3**.5                                  # de una columna a la de al lado
VIDRIO = 9.                                           # desde donde se ve el vidrio en los costados
def guardar(m, n, *a, **k): m.guardar(SALIDA+'/'+n, *a, **k)
def cuadro(m, x0, x1, y0, y1, z, mat): m.sumar([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [(0, 1, 2, 3)], mat, [(0, 1), (1, 1), (1, 0), (0, 0)])
def bloque(a, b): return np.array([(x, y, z) for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])], float)


# ---- las columnas
def red(x0, x1, z0, z1):
    """los centros de la red que caen ahi: puntas para +Z y -Z, filas cada 3, corridas media columna"""
    for j in range(int(np.floor(z0/(COLUMNA*1.5))), int(np.ceil(z1/(COLUMNA*1.5)))+1):
        for i in range(int(np.floor(x0/LADO))-1, int(np.ceil(x1/LADO))+1):
            x, z = (i+.5*(j % 2))*LADO, j*COLUMNA*1.5
            if x0 <= x <= x1 and z0 <= z <= z1: yield x, z
def seis(x, z, r): return [(x+r*sin(k*pi/3), z+r*cos(k*pi/3)) for k in range(6)]
def recortar(P):
    """lo que queda adentro de los vidrios"""
    for eje, lim, s in ((0, MX, 1), (0, MX, -1), (1, MZ, 1), (1, MZ, -1)):
        Q = []
        for a, b in zip(P, P[1:]+P[:1]):
            da, db = lim-s*a[eje], lim-s*b[eje]
            if da >= 0: Q.append(a)
            if da*db < 0: t = da/(da-db); Q.append((a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t))
        P = Q
        if len(P) < 3: return []
    return P
def prisma(m, P, y0, y1, mat='basalto', afina=.0, chanfle=.12):
    """una columna: el borde de arriba gastado, y alguna fractura acostada que la parte en tambores"""
    P = np.array(P); c = P.mean(0); n = len(P); F, V = [], []
    aro = lambda k, y: [(c[0]+(p[0]-c[0])*k, y, c[1]+(p[1]-c[1])*k) for p in P]
    cortes, y = [], y0+rng.uniform(1.6, 3.6)
    while y < y1-1.2: cortes.append(y); y += rng.uniform(1.8, 4.2)
    niveles = [(1-afina, y0)]
    for y in cortes: niveles += [(1, y-.09), (.955, y), (1, y+.09)]
    niveles += [(1, y1-chanfle), (1-chanfle/COLUMNA, y1)]
    for k, y in niveles: V += aro(k, y)
    for i in range(len(niveles)-1): F += [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for j in range(n)]
    a = np.array([V[f] for f in F[0]]); nn = np.cross(a[1]-a[0], a[3]-a[0]); fuera = a.mean(0)-[c[0], a.mean(0)[1], c[1]]
    if nn@fuera < 0: F = [f[::-1] for f in F]
    k = (len(niveles)-1)*n; F.append(tuple(range(k, k+n))); q = np.array([V[i] for i in F[-1][:3]])
    if np.cross(q[1]-q[0], q[2]-q[0])[1] < 0: F[-1] = F[-1][::-1]
    if y0 > .5: f = tuple(range(n)); F.append(f if F[-1][0] != k else f[::-1])
    m.sumar(V, F, mat)
    return np.array([(p[0], y, p[1]) for p in P for y in (max(y0, -.4), y1)])
def macizo(n, zona, alto):
    """las columnas de una zona; alto(x, z) dice cuanto miden (menos de medio metro: no hay)"""
    m = Malla(); C = []
    for x, z in red(*zona):
        h = alto(x, z)
        if h < .5: continue
        P = recortar(seis(x, z, COLUMNA))
        if len(P) < 3 or np.ptp(np.array(P), axis=0).min() < .25: continue
        C.append(prisma(m, P, -.3, round(h*2)/2))
    guardar(m, n, C)
def escalera(ex, ez, alto, largo, sem):
    """columnas que bajan desde un rincon, cada una distinta de la de al lado"""
    k = np.random.default_rng(sem); azar = {}
    def f(x, z):
        d = np.hypot((x-ex)*.95, z-ez)/largo; a = azar.setdefault((round(x, 1), round(z, 1)), k.uniform(-1.3, 1.3))
        return (alto*(1-d)**1.15+a) if d < 1 else 0
    return f
def rincon_izquierda(): macizo('rincon_izquierda', (-MX-2, -29, -MZ-2, -17), escalera(-MX, -MZ, 12.5, 12.5, 4))
def rincon_derecha(): macizo('rincon_derecha', (29, MX+2, -MZ-2, -15), escalera(MX, -MZ, 14.5, 14.5, 8))
def rincon_frente(): macizo('rincon_frente', (-MX-2, -32, 19, MZ+2), escalera(-MX, MZ, 5.5, 10., 15))
SALIDA_X, SALIDA_M, SALIDA_Y = 13*LADO/2, LADO, 6.4       # la salida (columnas_salida.gd): el medio, medio ancho (dos columnas) y alto
def de_salida(x): return abs(x-SALIDA_X) < SALIDA_M
def fondo(n, x0, x1, sem):
    """los tubos de organo de atras: una sola fila, pegada a la pared, para dejarle lugar a la rosca. Detras de ella son bajos:
    al enroscarse, el cuello pasa por ahi"""
    k = np.random.default_rng(sem); alto = lambda x, z: 5.5+7.0*abs(sin(x*.115))**1.4+k.uniform(-1.2, 1.2) if abs(x) > 8.8 else 1.6+k.uniform(-.4, .4)
    altos = {round(x, 2): alto(x, z) for x, z in red(x0, x1, -MZ-.1, -MZ+.1)}; zona = (x0, x1, -MZ-.1, -MZ+.1); macizo(n, zona, lambda x, z: 0 if de_salida(x) else altos[round(x, 2)])
    if any(de_salida(x) for x in altos): macizo('columnas_salida', zona, lambda x, z: max(altos[round(x, 2)], 8.5) if de_salida(x) else 0)      # las dos que se hunden, mas altas que el tunel
def fondo_izquierda(): fondo('fondo_izquierda', -29, -10.5, 21)
def fondo_medio(): fondo('fondo_medio', -10.5, 10.5, 22)
def fondo_derecha(): fondo('fondo_derecha', 10.5, 29, 23)
def tunel_salida():
    """el tubo que dejo la lava, atras de esas dos columnas: va por afuera de la pecera y cuelga de su pared. El medio de la
    boca en el origen, la pared en z = 0. Sin choque: se lo pone puerta_pared.gd"""
    m = Malla(); W = SALIDA_M; L = 7.6; k = np.random.default_rng(77)
    for s in (-1, 1):
        for i, z in enumerate((-2.0, -4.6, -7.2)): prisma(m, seis(s*(W+1.35), z, 1.75), 0, 7.6)
    for i, z in enumerate((-1.7, -3.4, -5.1, -6.8)):                                       # el techo: puntas de columnas rotas, mas bajas a los costados
        for j in range(-2, 3): x = j*1.9+.95*(i % 2); prisma(m, seis(x, z, 1.12), SALIDA_Y-.12*j*j-k.uniform(.0, .55), 8.0)
    m.caja((-W-.4, .1, -L), (W+.4, .43, .03), 'canto_lava', bis=.04)
    for s in (-1, 1): m.caja((s*(W-.12), .1, -2.2), (s*(W+1.3), SALIDA_Y+1., -.88), 'basalto', bis=.10)           # las jambas: que no se vea el vidrio de canto
    for g in range(7):                                                                    # las grietas con brasa, del fondo a la boca
        x = k.uniform(-W+.5, W-.5); z = -L; P = []
        while z < -1.2: P.append((x, z)); z += k.uniform(.6, 1.2); x = np.clip(x+k.uniform(-.6, .6), -W+.3, W-.3)
        for i in range(len(P)-1): (a, b), (c, d) = P[i], P[i+1]; w0, w1 = (.17*(1-j/len(P)) for j in (i, i+1)); m.sumar([(a-w0, .445, b), (a+w0, .445, b), (c+w1, .445, d), (c-w1, .445, d)], [(3, 2, 1, 0)], 'brasa')
    guardar(m, 'tunel_salida')
def repisas():
    """columnas quebradas que quedaron colgadas de la pared derecha: tres descansos para la telaraña. Pared en z = 0"""
    for n, y, cual in (('repisa_a', 0, ((-1, 0), (0, .5), (1, -.6))), ('repisa_b', 0, ((-.5, 0), (.5, .7))), ('repisa_c', 0, ((-1, -.5), (0, 0), (1, .5), (2, -.5)))):
        m = Malla(); C = []; g = np.random.default_rng(len(cual)*7)
        for i, h in cual:
            P = [(x, max(z, 0)) for x, z in seis(i*LADO, 1.7, COLUMNA)]; C.append(prisma(m, P, h*.5-g.uniform(1.8, 5.2), h*.5, afina=.05))
        guardar(m, n, C)


# ---- las paredes: abajo la roca, para atras del choque, y arriba el vidrio
def pared(n, L, perfil, sem, largos=False, extra=None):
    m = Malla(); M = L/2; k = np.random.default_rng(sem); a, b = (SALIDA_X-SALIDA_M, SALIDA_X+SALIDA_M) if n == 'pared_fondo' else (M, M)
    for x0, x1, y0 in ((-M, a, 0), (a, b, SALIDA_Y), (b, M, 0)):
        if x1 > x0: cuadro(m, x0, x1, y0, ALTO-.5, -.90, 'vidrio')
    m.caja((-M, ALTO-.6, -1.0), (M, ALTO, 0), 'marco_pecera', bis=.08); m.caja((-M, 0, -1.0), (M, .35, -.02), 'marco_pecera', bis=.06)
    if largos:
        for l in (-1, 1): m.caja((l*M, 0, -1.0), (l*(M+1.), ALTO, -.01), 'marco_pecera', bis=.10)
    x = -M
    while x < M-.01:                                  # medias columnas hundidas: de frente se ven tres caras
        w = min(k.uniform(1.7, 2.7), M-x); w = M-x if M-x-w < .8 else w; h = perfil(x+w/2)+k.uniform(-.9, .9)
        if h > .6:
            hueco = n == 'pared_fondo' and abs(x+w/2-SALIDA_X) < SALIDA_M+w/2                       # ahi va el tunel: la roca empieza mas arriba
            z = -.04-k.uniform(0, .22); P = [(x+.02, -.80), (x+w*.26, z), (x+w*.74, z), (x+w-.02, -.80)]; prisma(m, P, SALIDA_Y if hueco else 0, max(min(h, ALTO-.7), 9. if hueco else 0), 'basalto_fondo', chanfle=.10)
        x += w
    if extra: extra(m)
    guardar(m, n)
def pared_fondo(): pared('pared_fondo', 2*MX, lambda x: 11.+4.2*cos(x*.15)+1.2*sin(x*.6), 31, True)
def pared_izquierda(): pared('pared_izquierda', 2*MZ, lambda x: 2.4+8.5*np.clip((x-4)/24, 0, 1)**1.3+.8*sin(x*.5), 32)
def pared_derecha(): pared('pared_derecha', 2*MZ, lambda x: 2.4+8.5*np.clip((-x-2)/26, 0, 1)**1.3+.8*sin(x*.6), 33, extra=termometro)
def pared_frente():
    def rieles(m):                                    # las puertas corredizas, por donde entra la mano que le da de comer
        for a, b, z in ((-MX+.3, .7, -.55), (-.7, MX-.3, -.75)):
            for x in (a, b-.4): m.caja((x, .35, z-.12), (x+.4, ALTO-.6, z+.12), 'marco_pecera', bis=.04)
        m.caja((-.30, 7.2, -.42), (.30, 9.6, -.20), 'laton', bis=.08); m.caja((-.16, 8.0, -.20), (.16, 8.8, -.05), 'negro_laca', bis=.04)
    pared('pared_frente', 2*MX, lambda x: 1.7+4.*np.clip((abs(x)-24)/18, 0, 1)**1.4, 34, True, rieles)
def termometro(m):
    """32 grados: el lugar mas caliente de la casa"""
    m.caja((8.2, 11.6, -.70), (13.0, 14.6, -.34), 'negro_laca', bis=.14); cuadro(m, 8.7, 12.5, 12.1, 14.1, -.33, 'pantalla')
    for i, n in enumerate('32'):
        for s in {'3': 'abgcd', '2': 'abged'}[n]: a, b, w = dict(a=(0, 1, 1), g=(0, 0, 1), d=(0, -1, 1), b=(1, .5, 0), c=(1, -.5, 0), e=(-1, -.5, 0))[s]; X, Y, W, H = 9.5+i*1.25+a*.36, 13.1+b*.74, .36 if w else .08, .08 if w else .33; cuadro(m, X-W, X+W, Y-H, Y+H, -.31, 'negro')
    cuadro(m, 11.9, 12.2, 13.55, 13.85, -.31, 'negro')


# ---- el campanario: la campana colgaba de aca. Va contra la pared del fondo, centrado en la campana
def campanario():
    m = Malla(); C = []; z = -MZ+1.75; k = np.random.default_rng(9)
    def viga(a, b, r, tapa=(None, None), sola=False):
        a, b = np.array(a, float), np.array(b, float); m.tubo([lerp(a, b, t) for t in np.linspace(0, 1, 7)], lambda i, w: r*(1+.03*sin(i*2.3+w)), 'madera_quemada', 8, tapas=tapa, uv=(.10, .5), giro=pi/8)
        if not sola: C.append(tubo_choque((a, b), r))
    def astillas(p, d, r, n=9):
        """donde se partio"""
        d = np.array(d, float)/np.linalg.norm(d); u = np.cross(d, [0, 0, 1.]); u /= np.linalg.norm(u); v = np.cross(d, u); p = np.array(p, float)
        for i in range(n):
            a = i*2*pi/n; q = lambda w, s: p+(u*cos(w)+v*sin(w))*r*s
            m.sumar([q(a, .95), q(a+.75, .95), q(a+.35, .2), q(a+.35, .75)+d*k.uniform(.4, 1.5)], [(0, 1, 3), (1, 2, 3), (2, 0, 3)], 'carbon')
    techo = lambda x: 17.45-5.1*(abs(x)/14.6)**.72+1.5*max(0, (abs(x)-11.4)/3.2)**2       # la caida, con la punta levantada
    for s in (-1, 1):
        viga((s*10.8, -.3, z), (s*9.4, 13.4, z), .74); m.caja((s*10.8-1.15, -.2, z-1.0), (s*10.8+1.15, .7, z+.75), 'basalto', bis=.10); C.append(bloque((s*10.8-1.15, -.3, z-1.0), (s*10.8+1.15, .7, z+.75)))
        for y in (2.2, 9.0): x = s*(10.8-(y+.3)*1.4/13.7); m.tubo([(x, y-.28, z), (x, y+.28, z)], lambda i, w: .88, 'bronce_viejo', 8, giro=pi/8, cerrar=(True, True))
        m.tubo([(s*10.0, 8.2, z), (s*8.4, 9.9, z), (s*6.9, 12.1, z)], lambda i, w: .34, 'madera_quemada', 7, uv=(.1, .3))                         # el puntal
        for x in (12.6, 11.0, 8.2, 6.6): m.tubo([(s*x, 12.4, z), (s*x, techo(x)-.2, z)], lambda i, w: .26, 'madera_quemada', 6, uv=(.1, .3))       # lo que sostiene el techo
    viga((-13.2, 12.7, z), (-4.0, 12.7, z), .62); astillas((-4.0, 12.7, z), (1, -.1, 0), .6)       # la viga de la campana, partida al medio
    viga((13.2, 12.7, z), (5.4, 12.7, z), .62); astillas((5.4, 12.7, z), (-1, -.1, 0), .6)
    P = [(-4.8, 12.7, z+.1), (-4.7, 11.4, z+.65), (-4.85, 9.7, z+.6), (-4.7, 8.1, z+.55)]                        # la soga cortada, quemada en la punta
    m.tubo([(-4.8, 12.7+.72*cos(a), z+.72*sin(a)) for a in np.linspace(0, 2*pi, 13)], lambda i, w: .20, 'soga', 7); m.tubo(P, lambda i, w: .21*(1+.12*sin(w*3+i*2)), 'soga', 7)
    for i in range(6): a = i*1.05; m.tubo([(-4.7, 8.2, z+.55), (-4.7+.35*cos(a), 7.5-.1*i, z+.55+.3*sin(a))], lambda i, w: (.10, .02)[i], 'carbon', 4)
    # el techo a dos aguas, de cobre verde de viejo: el medio es el agujero por donde cayo la campana
    for s, x0, x1 in ((-1, 3.4, 14.6), (1, 4.6, 14.6)):
        n, nx = 8, 13; X = np.linspace(x0, x1, nx); zz = np.linspace(-MZ+.05, -MZ+4.0, n); roto = k.uniform(-.9, .9, n); V = []
        for i, x in enumerate(X):
            for j in range(n): q = x+(roto[j] if i == 0 else 0); V.append((s*q, min(techo(q), 17.6), zz[j]))
        V = np.array(V); F = [(i*n+j, i*n+j+1, (i+1)*n+j+1, (i+1)*n+j) for i in range(nx-1) for j in range(n-1)]
        if s < 0: F = [f[::-1] for f in F]
        m.sumar(V, F, 'cobre_verde'); m.sumar(V-[0, .30, 0], [f[::-1] for f in F], 'madera_quemada', [(V[v][0]*.1, V[v][2]*.2) for f in F for v in f[::-1]])
        A = V[[i*n+n-1 for i in range(nx)]]; W = np.r_[A+[0, .12, .06], A-[0, .95, -.06], A+[0, .12, -.22], A-[0, .95, .22]]              # el frente: la tabla que marca la caida
        G = [(i, i+1, nx+i+1, nx+i) for i in range(nx-1)]; G = [f[::-1] for f in G] if s > 0 else G; m.sumar(W, G+[tuple(v+2*nx for v in f)[::-1] for f in G], 'cobre_verde')
        m.tubo(A+[0, .16, 0], lambda i, w: .26, 'cobre_borde', 6, cerrar=(True, True)); m.tubo(A-[0, .95, 0], lambda i, w: .15, 'bronce_viejo', 5, cerrar=(True, True))
        for j in range(0, n-1, 2): m.tubo(V[[i*n+j for i in range(nx)]]+[0, .06, 0], lambda i, w: .15, 'cobre_borde', 5, cerrar=(False, True))
        for i, t in ((0, 4), (4, 8), (8, 12)): e = V[[i*n, i*n+n-1, t*n, t*n+n-1]]; C.append(np.r_[e, e-[0, .4, 0]])
    guardar(m, 'campanario', C)


# ---- la rama: va a lo largo de X, de 0 a RAMA; la escena la acuesta en diagonal
RAMA = 51.6
CAIDA = .252   # lo que sube la rama por metro: con esto la punta de abajo queda a plomo
escuadra = lambda a: (abs(cos(a))**3+abs(sin(a))**3)**(-1/3)   # tronco algo cuadrado, para que se vea como el choque
def viga(a, b, ra, rb, ya=0., yb=0., plomo=0.):
    """el choque de un tronco: costados a plomo, lomo chato y una sola pieza. Con caras inclinadas o uniones la arania
    no lo puede trepar: cruza de golpe al otro lado y se cae"""
    return np.array([(x+y*plomo*(x == a), c+y, z) for x, r, c in ((a, ra, ya), (b, rb, yb)) for y in (-r, r) for z in (-r, r)])
def rama():
    m = Malla(); C = []; n = 44; xs = np.linspace(0, RAMA, n); g = ruidos(7., 3); g2 = ruidos(1.6, 5)
    grueso = lambda x: lerp(1.75, 1.0, x/RAMA)
    m.tubo(np.c_[xs, .10*np.sin(xs*.35), .22*np.sin(xs*.21)], lambda i, a: escuadra(a)*grueso(xs[i])*(1+.05*sin(a*5+xs[i]*.4)+.09*g(np.array(xs[i]), cos(a), sin(a))+.05*g2(np.array(xs[i]), cos(a), sin(a))), 'corteza_volcan', 16, ('corte', 'corte'), (1/11, 1))
    C.append(viga(0, RAMA, .96*grueso(0), .96*grueso(RAMA), plomo=CAIDA))
    for x, d, L, r in ((8, (.5, .5, -1), 2.6, .5), (17, (.6, .9, .5), 2.2, .42), (26, (.7, -.3, -1), 3.2, .5), (41, (.5, .8, -.6), 2.6, .36)):   # ramas quebradas
        d = np.array(d); P = [np.array([x, 0, 0])+d*(t*L+.4*(t > 0)) for t in np.linspace(0, 1, 5)]; m.tubo(P, lambda i, a: r*(1.3-.5*i/4)*(1+.1*sin(a*3)), 'corteza_volcan', 9, (None, 'corte'), (.12, .35))
    guardar(m, 'rama', C)
def rama_chica():
    """la que se abre para el lado de ella: desde la punta se llega a su cabeza. De 0 a 11 en X, casi acostada"""
    m = Malla(); P = [(0, 0, 0), (2.4, .15, .15), (5, .1, .1), (7.6, .25, -.1), (10.5, .2, 0)]
    m.tubo(P, lambda i, a: escuadra(a)*lerp(.95, .7, i/4)*(1+.07*sin(a*3+i)), 'corteza_volcan', 11, (None, 'corte'), (.1, .6))
    for q, d in ((2, (.8, .7, .9)), (3, (.9, .5, -.8))): p = np.array(P[q]); m.tubo([p, p+np.array(d)*1.1, p+np.array(d)*2.1+[.3, .3, 0]], lambda i, a: (.30, .2, .05)[i], 'corteza_volcan', 6, uv=(.12, .3))
    guardar(m, 'rama_chica', [viga(0, 10.5, .95, .7, 0, .2)])


# ---- la muda: la piel vieja, enganchada en la rama. Mismos ejes que la rama, sin choque
def muda():
    m = Malla(); P = [(11.5, -4.4, 2.6), (11.8, -2.4, 2.5), (12.6, .2, 2.35), (13.8, 1.95, 1.2), (15.0, 2.05, -.4), (16.0, .6, -2.05), (16.8, -1.8, -2.35), (18.0, -3.6, -2.3), (19.8, -3.9, -2.2), (21.4, -2.2, -2.25), (22.4, .2, -2.15), (23.6, 1.85, -.9), (24.6, 1.8, .7), (25.4, .2, 2.0), (25.8, -2.2, 2.3), (26.0, -4.6, 2.4), (26.6, -6.2, 2.5)]
    from scipy.interpolate import CubicSpline
    C = CubicSpline(np.arange(len(P)), P)(np.linspace(0, len(P)-1, 90)); n = 90; k = np.random.default_rng(2); aja = 1+.10*k.normal(size=n)
    punta = lambda i: min(1, .25+i/9, .1+(n-1-i)/14)
    # chata, porque adentro no hay nadie
    m.tubo(C, lambda i, a: (.98*punta(i)*aja[i], .26*punta(i)*(1+.3*sin(i*.9))), 'muda', 10, uv=(.22, 1))
    guardar(m, 'muda')


# ---- la lampara: el foco pelado que quedo cuando se le cayo la pantalla. y = 0 es el techo
def lampara():
    m = Malla(); m.caja((-1.3, -.22, -1.3), (1.3, .5, 1.3), 'marco_pecera', bis=.08); torno(m, [(.05, -1.15), (.62, -1.10), (.72, -.75), (.60, -.30), (.62, -.2)], 'porcelana', 14); torno(m, [(.74, -.98), (.82, -.90), (.74, -.82)], 'bronce_viejo', 14)
    for a in (0, 2.1, 4.2): m.tubo([(.75*cos(a), -.9, .75*sin(a)), (.95*cos(a), -1.05, .95*sin(a)), (.98*cos(a+.1), -1.45, .98*sin(a+.1))], lambda i, w: .07, 'bronce_viejo', 5, cerrar=(True, True))   # los ganchos de la pantalla, doblados
    m.tubo([(1.2, -.1, 0), (2.4, -.45, -.5), (3.6, -.1, -1.6), (4.4, .25, -3.4), (4.6, .3, -9.9)], lambda i, w: .10, 'negro_laca', 6)
    guardar(m, 'lampara')
    m = Malla(); torno(m, [(.03, -2.75), (.42, -2.65), (.74, -2.30), (.80, -1.95), (.62, -1.5), (.40, -1.12)], 'foco', 16); guardar(m, 'foco')


def tapa():
    """el bastidor del tejido, con el hueco de la lampara. y = 0 es el techo: todo va para arriba"""
    m = Malla()
    for x in (-MX+.4, -14, 14, MX-.4): m.caja((x-.4, .02, -MZ), (x+.4, .6, MZ), 'marco_pecera', bis=.08)
    for z in (-MZ+.4, -10, 10, MZ-.4): m.caja((-MX, .04, z-.4), (MX, .58, z+.4), 'marco_pecera', bis=.08)
    guardar(m, 'tapa')


# ---- abajo
def bebedero():
    """el tacho de agua: para ella, el rio que cruzo. Radio 5, borde a 1.5"""
    m = Malla(); g = ruidos(1.3, 6); torno(m, [(4.9, -.3), (5.0, .3), (4.75, 1.2), (4.45, 1.5), (3.95, 1.5), (3.7, 1.15), (3.5, .5)], 'basalto', 18); torno(m, [(3.86, 1.08), (.02, 1.08)], 'agua', 18)
    guardar(m, 'bebedero', [np.array([(4.85*cos(a), y, 4.85*sin(a)) for a in np.arange(8)*pi/4+pi/8 for y in (-.3, 1.5)])])
def sandalia(m, p, giro, inc=0.):
    """la sandalia de paja del que ella persiguio"""
    c, s = cos(giro), sin(giro); ci, si = cos(inc), sin(inc)
    def q(V): V = np.array(V, float); V = np.c_[V[:, 0], V[:, 1]*ci+V[:, 2]*si, -V[:, 1]*si+V[:, 2]*ci]; return np.c_[V[:, 0]*c+V[:, 2]*s, V[:, 1], -V[:, 0]*s+V[:, 2]*c]+np.array(p, float)
    A = np.linspace(0, 2*pi, 16, endpoint=False); B = [(.52*np.sign(cos(a))*abs(cos(a))**.8*(1+.12*sin(a)), y, 1.15*sin(a)) for y in (0, .20) for a in A]; n = 16
    m.sumar(q(B), [(j, n+j, n+(j+1) % n, (j+1) % n) for j in range(n)]+[tuple(range(n, 2*n))[::-1]], 'paja_sandalia')
    for z in np.linspace(-.8, .8, 6): m.tubo(q([(-.45, .22, z), (.45, .22, z)]), lambda i, w: .05, 'soga', 4)
    for l in (-1, 1): m.tubo(q([(0, .22, .75), (l*.28, .55, .3), (l*.46, .3, -.35)]), lambda i, w: .08, 'faja_oscura', 5)
def baston(m, p, q):
    """el baston de anillos del monje"""
    p, q = np.array(p, float), np.array(q, float); d = (q-p)/np.linalg.norm(q-p); m.tubo([p, lerp(p, q, .5), q], lambda i, w: .15, 'mango', 7, cerrar=(True, True)); u = np.cross(d, [0, 0, 1.]); u /= np.linalg.norm(u)
    m.tubo([q-d*.5, q+d*.1], lambda i, w: .22, 'laton', 8, cerrar=(True, True)); aro = lambda c, r, g, e1, e2, n=13: m.tubo([c+(e1*cos(a)+e2*sin(a))*r for a in np.linspace(0, 2*pi, n)], lambda i, w: g, 'laton', 6)
    aro(q+d*.85, .80, .10, u, d); w = np.cross(d, u); m.tubo([q, q+d*1.95], lambda i, a: (.10, .04)[i], 'laton', 6)
    for s in (-1, 1):
        for h in (0, .3): aro(q+d*(.45+h)+u*s*.86, .30, .05, (u*.4+w*.9), d*-1)
    o = lerp(p, q, .72); m.tubo([o+w*.1, o+w*.3-[0, 1.1, 0]+u*.2, o+w*.24-[0, 2.4, 0]+u*.45, o+w*.3-[0, 3.4, 0]+u*.3], lambda i, a: ((.22, .5, .42, .16)[i], .06), 'trapo_monje', 8)
def restos():
    """lo que quedo del monje: una sandalia de cada lado del rio, y el baston. En los ejes de la arena"""
    m = Malla(); sandalia(m, (24.5, .02, 26.6), .8); guardar(m, 'sandalia')
    m = Malla(); sandalia(m, (0, 0, 0), 2.4); baston(m, (1.1, -5.2, 1.6), (-.6, 4.4, -.9)); guardar(m, 'baston')
def cascotes():
    """pedazos de columna y piedritas de lava al pie de las paredes. Una sola malla baja, sin choque"""
    m = Malla(); k = np.random.default_rng(77)
    for _ in range(150):
        lado = k.integers(0, 4); t = k.uniform(-1, 1); d = k.exponential(1.0)+.35
        if d > 4: continue
        x, z = ((t*(MX-1), s*(MZ-d)) if (s := (1 if lado % 2 else -1)) and lado < 2 else (s*(MX-d), t*(MZ-1)))
        if abs(x) < 13 and z < 0: continue
        r = k.uniform(.16, .52)*(1.3 if d < 1.2 else .8); V = np.array([(cos(a)*r*k.uniform(.7, 1.1), y, sin(a)*r*k.uniform(.7, 1.1)) for y in (-.05, r*k.uniform(.6, 1.1)) for a in np.arange(5)*2*pi/5]); V[5:, [0, 2]] *= .7
        m.sumar(V+[x, 0, z], [(j, 5+j, 5+(j+1) % 5, (j+1) % 5) for j in range(5)]+[(9, 8, 7, 6, 5)], 'canto_lava' if k.random() < .7 else 'canto_lava_claro')
    guardar(m, 'cascotes')


TODAS = [rincon_izquierda, rincon_derecha, rincon_frente, fondo_izquierda, fondo_medio, fondo_derecha, tunel_salida, repisas, pared_fondo, pared_frente, pared_izquierda, pared_derecha, campanario, rama, rama_chica, muda, lampara, tapa, bebedero, restos, cascotes]
for f in TODAS:
    if not PIEZAS or f.__name__ in PIEZAS: f()
