"""La entrada de la casa donde esta la pecera de Yamori: el mueble de los zapatos, la puerta de calle y lo que hay alrededor.
Uso: python entrada.py juego/terrarios/gekko
Mismas herramientas y ejes que puesto.py; 1 unidad = 2 cm, como el dormitorio. La tapa del mueble es el nodo Mesa de
arena_guardia.tscn (104 x 84, arriba en y = -2.3). Es fondo: sin choques. Por la ventana redonda se ve la puerta."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_yo = sys.argv[1]; sys.argv = [sys.argv[0], _yo, 'ninguna']
from puesto import *
from puesto import cuadro, bloque, torno_en, guardar, lerp, soga
PISO, TECHO, XI, XD, ZF, ZD, ESC = -34., 92., -60., 118., -96., 128., -62.
MESA = -2.3
PX0, PX1, PY = -20., 24., 66.                         # la puerta de calle


def cuarto(m):
    q = lambda P, mat, uv=None: m.sumar(P, [(0, 1, 2, 3)], mat, uv); k = 60.
    q([(XI, PISO, ZD), (XD, PISO, ZD), (XD, PISO, ESC), (XI, PISO, ESC)], 'casa_piso', [(0, 0), (0, (XD-XI)/30), ((ZD-ESC)/k, (XD-XI)/30), ((ZD-ESC)/k, 0)])
    b = PISO-4; q([(XI, b, ESC), (XD, b, ESC), (XD, b, ZF), (XI, b, ZF)], 'casa_baldosa'); q([(XI, b, ESC), (XI, PISO, ESC), (XD, PISO, ESC), (XD, b, ESC)], 'casa_madera')      # el escalon donde se dejan los zapatos
    for x in np.arange(XI, XD, 14): cuadrito(m, x-.2, x+.2, ESC, ZF, b+.05)
    for z in np.arange(ZF+11, ESC, 11): cuadrito(m, XI, XD, z+.2, z-.2, b+.05)
    q([(XI, TECHO, ZF), (XD, TECHO, ZF), (XD, TECHO, ZD), (XI, TECHO, ZD)], 'casa_techo')
    W = lambda x0, x1, y0, y1: q([(x0, y0, ZF), (x1, y0, ZF), (x1, y1, ZF), (x0, y1, ZF)], 'casa_pared')
    W(XI, PX0, b, TECHO); W(PX1, XD, b, TECHO); W(PX0, PX1, PY+20, TECHO)
    q([(XD, b, ZD), (XI, b, ZD), (XI, TECHO, ZD), (XD, TECHO, ZD)], 'casa_pared'); q([(XI, b, ZD), (XI, b, ZF), (XI, TECHO, ZF), (XI, TECHO, ZD)], 'casa_pared'); q([(XD, b, ZF), (XD, b, ZD), (XD, TECHO, ZD), (XD, TECHO, ZF)], 'casa_pared')
    for a, c in (((XI, b, ZF), (PX0-5, b+5, ZF+1)), ((PX1+5, b, ZF), (XD, b+5, ZF+1)), ((XI, PISO, ESC), (XI+1, PISO+5, ZD)), ((XD-1, PISO, ESC), (XD, PISO+5, ZD)), ((XI, TECHO-3, ZF), (XD, TECHO, ZF+1.4))): m.caja(a, c, 'casa_blanco', bis=.2)
def cuadrito(m, x0, x1, z0, z1, y): m.sumar([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], [(0, 1, 2, 3)], 'casa_junta')


def puerta(m):
    b, z = PISO-4, ZF
    for x0, x1, y0, y1 in ((PX0-5, PX0, b, PY+25), (PX1, PX1+5, b, PY+25), (PX0, PX1, PY+20, PY+25), (PX0, PX1, PY, PY+4)): m.caja((x0, y0, z-2), (x1, y1, z+2.4), 'casa_blanco', bis=.3)
    cuadro(m, PX0, PX1, PY+4, PY+20, z-1, 'vidrio_puerta', (0, .02, 1, .30)); m.caja((1.4, PY+4, z-1), (2.6, PY+20, z+.6), 'casa_blanco', bis=.1)
    m.caja((PX0, b+.9, z-2), (PX1, 10, z), 'casa_puerta', bis=.2); m.caja((PX0, 60, z-2), (PX1, PY, z), 'casa_puerta', bis=.2)
    for x0, x1 in ((PX0, PX0+6), (PX1-6, PX1)): m.caja((x0, 10, z-2), (x1, 60, z), 'casa_puerta', bis=.2)
    cuadro(m, PX0+6, PX1-6, 10, 60, z-1.2, 'vidrio_puerta')                             # el vidrio esmerilado, con su reja
    for x in (-3.3, 7.3): m.caja((x-.7, 10, z-1.2), (x+.7, 60, z-.1), 'casa_puerta', bis=.15)
    for y in (27, 43.5): m.caja((PX0+6, y-.7, z-1.2), (PX1-6, y+.7, z-.1), 'casa_puerta', bis=.15)
    for x0, x1 in ((PX0+4, .4), (3.6, PX1-4)): m.caja((x0, b+7, z-.2), (x1, -8, z+.7), 'casa_puerta_hundida', bis=.5)
    m.caja((-7, -2.6, z-.1), (11, 3.4, z+.9), 'casa_amarillo', bis=.2); m.caja((-5.6, -.8, z+.8), (9.6, 1.6, z+1.1), 'casa_oscuro', bis=.1)      # el buzon
    m.caja((PX1-5, -4, z), (PX1-1.4, 9, z+.9), 'casa_amarillo', bis=.3); m.tubo([(PX1-3.2, 1, z), (PX1-3.2, 1, z+3.4)], lambda i, w: .9, 'casa_amarillo', 8); m.tubo([(PX1-3.2, 1, z+3.2), (PX1-11, .6, z+3.2)], lambda i, w: 1., 'casa_amarillo', 8, cerrar=(True, True)); m.tubo([(PX1-3.2, 6.2, z), (PX1-3.2, 6.2, z+1.5)], lambda i, w: 1., 'casa_oscuro', 8, cerrar=(True, True))
    m.caja((PX1-6, 20, z), (PX1-1, 22, z+1.4), 'casa_amarillo', bis=.2); t = np.linspace(0, 1, 9); m.tubo(np.c_[PX1-2+t*6, 21-4*np.sin(t*pi), 0*t+z+2.6], lambda i, w: .35, 'casa_amarillo', 5)     # la cadena
    m.caja((PX0, b+.1, z-1.6), (PX1, b+.8, z-1.2), 'lumbre', bis=0)                    # la luz de la vereda por abajo
    P = [(PX0+2, b+.12, z+.5), (PX1-2, b+.12, z+.5), (PX1+10, b+.12, z+24), (PX0+14, b+.12, z+24)]; m.sumar(P, [(3, 2, 1, 0)], 'casa_luz_piso')
    m.caja((-14, b, z+3), (18, b+.9, z+19), 'casa_felpudo', bis=.2); m.caja((-11.5, b+.85, z+5), (15.5, b+1.05, z+17), 'casa_oscuro', bis=.05)


def zapato(m, x, z, giro, col, e=1.):
    q = Malla(); q.tubo([(0, 1.5, 6.4), (0, 1.7, 5), (0, 2.1, 2), (0, 2.8, -1), (0, 3.2, -4), (0, 2.6, -5.6)], lambda i, w: ((.8, 2.1, 2.4, 2.1, 2.2, 1.4)[i], (.6, 1.3, 1.8, 2.5, 2.9, 2.2)[i]), col, 10, cerrar=(True, True)); q.caja((-2.4, 0, -5.8), (2.4, .9, 6.6), 'casa_blanco', bis=.4); q.tubo([(0, 5.2, -3.6), (0, 5.9, -3.6)], lambda i, w: (1.6, 2.2), 'casa_oscuro', 9, cerrar=(True, True))
    poner(m, q, (x, PISO-4, z), giro, e)
def cosas(m):
    b = PISO-4
    for i, (c, g, e) in enumerate((('casa_rojo', 0, 1.1), ('casa_azul', .15, .72), ('casa_oscuro', -.1, 1.2))):
        for s in (-1, 1): zapato(m, 40+i*15+s*2.9*e, ZF+22+i % 2*3, pi+g+s*.06, c, e)
    x = 38
    torno_en(m, (x+68, b, ZF+10), [(4.6, 0), (5, .8), (5.4, 19), (5.9, 19.6), (4.9, 19.6), (4.6, 3)], 'casa_oscuro', 14)     # paraguero
    for dx, dz, c in ((-1.5, 0, 'casa_rojo'), (1.8, 1, 'casa_azul')): m.tubo([(x+68+dx, b+2, ZF+10+dz), (x+68+dx*1.8, b+34, ZF+9+dz)], lambda i, w: (.8, 2.2)[i]*(1+.15*sin(w*5)), c, 12, cerrar=(True, True)); t = np.linspace(0, pi, 8); m.tubo(np.r_[[(x+68+dx*1.8, b+34, ZF+9+dz)], np.c_[x+68+dx*1.8+1.8-1.8*np.cos(t), b+42+1.8*np.sin(t), 0*t+ZF+9+dz]], lambda i, w: .55, 'casa_madera', 6)
    y = 38.                                                                                 # el perchero
    m.caja((36, y-2.5, ZF), (96, y+2.5, ZF+1.6), 'casa_madera', 60., .3)
    for i in range(5): X = 42+i*12; m.tubo([(X, y, ZF+1), (X, y-.6, ZF+5), (X, y+2, ZF+6)], lambda i, w: .7, 'casa_amarillo', 6)
    def abrigo(X, w, l, c):
        n = 15; A = np.linspace(0, pi, n); V = []
        for yy, r, p in ((y+1, 1.5, 3.4), (y-3, w*.72, 4.6), (y-9, w, 5.4), (y-22, w*.92, 5.6), (y-l, w*1.12, 6.4)): V += [(X+r*cos(a), yy, ZF+1.4+p*sin(a)+.7*sin(a*9+yy*.1)) for a in A]
        m.sumar(V, [(i*n+j+1, i*n+j, (i+1)*n+j, (i+1)*n+j+1) for i in range(4) for j in range(n-1)], c)
        for s in (-1, 1): m.tubo([(X+s*w*.8, y-5, ZF+4), (X+s*w*1.15, y-18, ZF+5), (X+s*w*1.12, y-33, ZF+5)], lambda i, w: (2.8, 2.6, 2.1)[i], c, 9, cerrar=(True, True))
    abrigo(54, 9, 52, 'casa_azul'); abrigo(78, 8, 38, 'casa_rojo'); torno_en(m, (90, y-1, ZF+7), [(6.5, 0), (6.6, .6), (3.4, 1.2), (3.2, 5), (.1, 5.6)], 'casa_oscuro', 14)
    m.caja((-52, 22, ZF), (-32, 58, ZF+1.4), 'casa_madera', 60., .3); cuadro(m, -50, -34, 24, 56, ZF+1.6, 'casa_espejo')                      # espejo
    m.sumar([(-47, 24, ZF+1.7), (-43, 24, ZF+1.7), (-34, 46, ZF+1.7), (-34, 54, ZF+1.7)], [(0, 1, 2, 3)], 'casa_blanco')
    m.caja((-52, 6, ZF), (-32, 9, ZF+1.4), 'casa_madera', 40., .2)
    for i, X in enumerate((-48, -42, -36)): m.tubo([(X, 7, ZF+1), (X, 6.4, ZF+3), (X, 7.6, ZF+3.4)], lambda i, w: .4, 'casa_amarillo', 5); m.caja((X-.7, -1-i, ZF+2), (X+.7, 6, ZF+2.5), 'casa_amarillo' if i % 2 else 'casa_blanco', bis=.1) if i != 1 else None
    X = XD                                                                                  # fotos en la pared de la derecha y la luz apagada del techo
    for z, yy, w, h in ((-30, 24, 12, 15), (4, 30, 16, 11), (40, 22, 11, 14)):
        m.caja((X-1.4, yy-h, z-w), (X, yy+h, z+w), 'casa_madera', 50., .3); m.sumar([(X-1.5, yy-h+2, z-w+2), (X-1.5, yy-h+2, z+w-2), (X-1.5, yy+h-2, z+w-2), (X-1.5, yy+h-2, z-w+2)], [(0, 1, 2, 3)], 'casa_espejo')
        for q, r in ((-3, 3.4), (4, 2.6)): m.tubo([(X-1.7, yy-h+3, z+q), (X-1.7, yy+1, z+q)], lambda i, w: (.1, r), 'casa_oscuro', 8, cerrar=(True, True)); m.tubo([(X-1.8, yy+1, z+q), (X-1.8, yy+1+r*1.6, z+q)], lambda i, w: (.1, r*.6), 'casa_oscuro', 8, cerrar=(True, True))
    m.tubo([(30, TECHO, -30), (30, TECHO-16, -30)], lambda i, w: .4, 'casa_oscuro', 5); torno_en(m, (30, TECHO-28, -30), [(10, 0), (10.4, .6), (5, 11), (1.2, 12.4)], 'casa_blanco', 16)


def mueble(m):
    """el mueble de los zapatos, abajo de la tapa, y arriba lo de cuidar al bicho y lo que se deja al entrar"""
    x0, x1, z0, z1 = -49., 49., -39., 39.; y = MESA-3; m.caja((x0, PISO+3, z0), (x1, y, z1), 'casa_madera', 60., .4)
    for a in (-1, 1):
        for s in (-1, 1): m.caja((a*44-2, PISO, s*34-2), (a*44+2, PISO+3, s*34+2), 'casa_oscuro')
    for i in range(3):
        a = x0+2+i*31.6; m.caja((a, PISO+5, z1-.3), (a+30.4, y-2, z1+1), 'casa_madera', 50., .3)
        for k in range(8): Y = PISO+8+k*2.4; m.caja((a+3, Y, z1+.8), (a+27.4, Y+1.3, z1+1.5), 'casa_oscuro', bis=.1)
        m.tubo([(a+15.2, y-4, z1+1), (a+15.2, y-4, z1+3)], lambda i, w: .9, 'casa_amarillo', 8, cerrar=(True, True))
    Y = MESA                                                                               # sobre la tapa queda una franja de 31 a 52 de cada lado
    torno_en(m, (40, Y, 14), [(2.6, 0), (3, .4), (5.6, 3), (5.2, 3.2), (2.8, .9), (.1, .8)], 'casa_azul', 16)                    # el cuenco de las llaves
    t = np.linspace(0, 2*pi, 14); m.tubo(np.c_[41+1.8*np.cos(t), 0*t+Y+3.4+.8*np.sin(t), 14+1.8*np.sin(t)], lambda i, w: .28, 'casa_amarillo', 5); m.caja((38.6, Y+2.4, 11.6), (39.5, Y+2.8, 15.4), 'casa_amarillo', bis=.1)
    for i, (g, c) in enumerate(((.2, 'casa_blanco'), (-.15, 'trapo_crema'), (.5, 'casa_blanco'))): q = Malla(); q.caja((-5.5, 0, -3.8), (5.5, .35, 3.8), c, bis=.05); poner(m, q, (41, Y+i*.36, -8), g)              # cartas sin abrir
    torno_en(m, (39, Y, -24), [(3, 0), (3.2, .5), (3.2, 7.6), (1.3, 10), (1.3, 12)], 'casa_puerta', 12); m.caja((35.4, Y+12, -25.2), (42, Y+14.6, -22.8), 'casa_blanco', bis=.3)                               # el rociador
    torno_en(m, (-39, Y, 20), [(4.8, 0), (5, .5), (5, 9), (4.4, 10)], 'casa_espejo', 14); torno_en(m, (-39, Y+10, 20), [(4.9, 0), (4.9, 2), (.1, 2.1)], 'casa_rojo', 14)                                   # el frasco de los grillos
    for i in range(3): m.tubo([(-38+i*1.5, Y+.8, 24.6), (-37+i*1.5, Y+1.2+i*.8, 24.9)], lambda i, w: .5, 'casa_oscuro', 6, cerrar=(True, True))
    m.caja((-46, Y, -20), (-34, Y+4, -4), 'casa_rojo', bis=.2); m.caja((-45.6, Y+4, -19), (-34.8, Y+7, -5), 'casa_azul', bis=.2)                                                                               # guia de gekkos y otro libro


m = Malla(); cuarto(m); puerta(m); cosas(m); mueble(m); guardar(m, 'entrada')
