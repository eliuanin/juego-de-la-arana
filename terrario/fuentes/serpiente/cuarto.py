"""El estudio donde esta la pecera de Kiyohime: modela, hornea la luz de noche y exporta.
Uso: python cuarto.py CARPETA_SALIDA [--rapido] [--foto CARPETA]
     python ../dormitorio/entintar.py /tmp/crudo CARPETA_SALIDA
Necesita bpy, numpy y pillow. Ejes de Godot (Y arriba, el fondo de la pecera es -Z); 1 unidad = 2 cm.
La pecera ocupa x +-43.5, z +-31.5 y apoya en la mesa del juego (140 x 116, tapa en y = -2.3): aca va el mueble de abajo.
Salen cuarto.glb ("Caja" = piso, paredes y techo; "Cosas" = lo demas, con borde de tinta; "Paisaje" = lo de la ventana),
paisaje.png y lo crudo del horno, que entintar.py convierte en caja.png y cosas.png.
Lo de afuera cuenta de donde sale su leyenda: el rollo de la campana, el campanario que se ve por la ventana, y la caja
sin abrir con la pantalla nueva de su lampara."""
import bpy, sys, os, numpy as np
from math import pi, sin, cos, radians
from mathutils import Vector
AQUI = os.path.dirname(os.path.abspath(__file__)); FUENTES = os.path.dirname(AQUI)
sys.path[:0] = [AQUI, FUENTES, os.path.join(FUENTES, 'dormitorio')]
import cuarto_pinturas
from cuarto_comun import *
SAL = sys.argv[1]; FOTO = sys.argv[sys.argv.index('--foto')+1] if '--foto' in sys.argv else None
PISO, TECHO, MX, ZF, ZD = -34., 100., 150., -86., 165.    # alturas, medio ancho, pared del rollo y pared de la puerta
VENT = (50., 128., 8., 74.)                                # hueco de la ventana: x, x, y, y
TAPA = -5.3                                                # hasta donde sube el mueble: la tapa la pone el juego
PINTADAS = cuarto_pinturas.todas()
escena = empezar(PINTADAS)
METAL, BRONCE, COBRE, JADE, CREMA, NEGRO = '#2f3742', '#8c6a3a', '#b0703a', '#2f6b60', '#d8cba6', '#1d1a22'


def caja():
    m = Malla('Caja'); q = lambda P, mat, uv: m.sumar(P, [(0, 1, 2, 3)], mat, uv)
    k = 190.
    q([(-MX, PISO, ZD), (MX, PISO, ZD), (MX, PISO, ZF), (-MX, PISO, ZF)], 'piso', [(0, 0), (2*MX/k, 0), (2*MX/k, (ZD-ZF)/k), (0, (ZD-ZF)/k)])
    q([(-MX, TECHO, ZF), (MX, TECHO, ZF), (MX, TECHO, ZD), (-MX, TECHO, ZD)], '#4a4750', None)
    fondo, lado = '#3f4d4e', '#5e4c45'
    W = lambda x0, x1, y0, y1: q([(x0, y0, ZF), (x1, y0, ZF), (x1, y1, ZF), (x0, y1, ZF)], fondo, None)
    a, b, c, d = VENT; W(-MX, a, PISO, TECHO); W(b, MX, PISO, TECHO); W(a, b, PISO, c); W(a, b, d, TECHO)
    q([(MX, PISO, ZD), (-MX, PISO, ZD), (-MX, TECHO, ZD), (MX, TECHO, ZD)], lado, None)
    q([(-MX, PISO, ZD), (-MX, PISO, ZF), (-MX, TECHO, ZF), (-MX, TECHO, ZD)], lado, None)
    q([(MX, PISO, ZF), (MX, PISO, ZD), (MX, TECHO, ZD), (MX, TECHO, ZF)], lado, None)
    return m


def vigas(m):
    """zocalos, riel alto y las columnas de madera de una casa vieja"""
    c = '#2e211f'
    for y0, y1, g in ((PISO, PISO+5, 1.), (80, 85, 1.6), (TECHO-4, TECHO, 1.6)):
        m.caja((-MX, y0, ZF), (MX, y1, ZF+g), c, 'zyxX')
        m.caja((-MX, y0, ZD-g), (MX, y1, ZD), c, 'ZyxX'); m.caja((-MX, y0, ZF), (-MX+g, y1, ZD), c, 'xyzZ'); m.caja((MX-g, y0, ZF), (MX, y1, ZD), c, 'XyzZ')
    for x in (-MX+2.5, -48, 40, 138, MX-2.5): m.caja((x-2.5, PISO, ZF), (x+2.5, TECHO, ZF+2.4), c, 'zyY')
    for x in (-95, -20, 55, 118): m.caja((x-3, TECHO-7, ZF), (x+3, TECHO, ZD), c, 'Y', .5)


def mueble(m):
    """el mueble bajo la mesa: cajones de madera oscura, como un tansu"""
    x0, x1, z0, z1 = -62., 62., -50., 50.
    m.caja((x0, PISO+4, z0), (x1, TAPA, z1), 'madera', 'Y', .5, 60.)
    for x in (x0+4, x1-4):
        for z in (z0+4, z1-4): m.caja((x-3, PISO, z-3), (x+3, PISO+4, z+3), 'madera', 'yY')
    def cajones(cara, eje, medio, n):
        ancho = 2*medio/n
        for i in range(n):
            for j in range(2):
                a = -medio+i*ancho+1; b = a+ancho-2; y = PISO+6+j*11.2; s = np.sign(cara)
                p, q = (cara-s*.2, cara+s*1.) , None
                def c(u0, u1, y0, y1, d0, d1, mat, bis=.3):
                    if eje == 'z': m.caja((u0, y0, d0), (u1, y1, d1), mat, '', bis, 50.)
                    else: m.caja((d0, y0, u0), (d1, y1, u1), mat, '', bis, 50.)
                c(a, b, y, y+10.2, p[0], p[1], 'clara', .4)
                mid = (a+b)/2
                c(mid-4, mid+4, y+4.2, y+5.4, cara+s*1., cara+s*2.2, '#1d1a22')
                for u in (a+1.2, b-1.2): c(u-1.2, u+1.2, y+.3, y+9.9, cara+s*.9, cara+s*1.3, '#2a2430', .1)
    cajones(z1, 'z', x1-2, 4); cajones(z0, 'z', x1-2, 4); cajones(x1, 'x', z1-2, 3); cajones(x0, 'x', -z0-2, 3)


def marco(m, c, u, v, mat, borde=NEGRO, g=1.2, ancho=1.6):
    c, u, v = (np.array(k, float) for k in (c, u, v)); n = np.cross(u, v); n /= np.linalg.norm(n); U, W = u/np.linalg.norm(u), v/np.linalg.norm(v)
    for s in (-1, 1):
        m.caja(c+s*v-u-U*ancho, c+s*(v+W*ancho)+u+U*ancho+n*g, borde, '', .2); m.caja(c+s*u-v, c+s*(u+U*ancho)+v+n*g, borde, '', .2)
    m.plano(c+n*.35, u, v, mat)


def pared_rollo(m):
    """el fondo, lo que se ve peleando: el rollo de la campana, justo detras de ella"""
    z = ZF+2.8; y0, y1 = 2., 78.
    m.plano((0, (y0+y1)/2, z), (19, 0, 0), (0, (y1-y0)/2, 0), 'rollo')
    for y, r in ((y0, 2.), (y1, 1.3)):
        m.tubo([(-21, y, z+.6), (21, y, z+.6)], r, '#2a1f24', 10)
        for x in (-21.5, 21.5): m.torno((x, y-1.6, z+.6), [(.4, 0), (1.6, .8), (1.6, 2.4), (.4, 3.2)], COBRE, 10)
    m.tubo([(-14, y1, z), (0, y1+7, z-1), (14, y1, z)], .35, CREMA, 5)
    # dos tiras angostas a los costados, y el apoyo de abajo
    for x in (-34, 34): marco(m, (x, 44, ZF+2.6), (6, 0, 0), (0, 24, 0), 'tira', '#4a2f2a', 1., 1.2)


def ventana(m):
    a, b, c, d = VENT; w = '#3a2a28'; z = ZF
    for x0, x1, y0, y1 in ((a-4, a, c-1, d+4), (b, b+4, c-1, d+4), (a, b, d, d+4)): m.caja((x0, y0, z-3), (x1, y1, z+2.6), w, 'z')
    m.caja((a-7, c-3, z-3), (b+7, c, z+9), w, 'z')
    for x in np.linspace(a, b, 5)[1:-1]: m.caja((x-.7, c, z-2.4), (x+.7, d, z-.4), w, 'yYz')
    for y in (c+22, c+44): m.caja((a, y-.6, z-2.2), (b, y+.6, z-.6), w, 'xXz')
    # la hoja corrediza de papel, corrida a un lado
    x0, x1 = a, a+19
    m.caja((x0, c, z+.2), (x1, d, z+.8), '#b9ad8e', 'z', .1)
    for x in np.linspace(x0, x1, 4): m.caja((x-.45, c, z+.8), (x+.45, d, z+1.6), w, 'z', .1)
    for y in np.linspace(c, d, 7): m.caja((x0, y-.45, z+.8), (x1, y+.45, z+1.6), w, 'z', .1)
    # bonsai y campanilla de viento en el alfeizar
    x = b-14
    m.caja((x-7, c, z+1), (x+7, c+3.4, z+8), METAL, 'y', .5)
    m.tubo([(x, c+3, z+4.5), (x-2.5, c+8, z+4.5), (x+1, c+12, z+4.5), (x+5, c+14, z+4.5)], (1.5, 1.2, .9, .5), '#4a2f2a', 7)
    for dx, dy, r in ((-4.5, 10, 3.6), (1.5, 14.5, 4.4), (6, 14.5, 3.), (-1, 11, 2.6)):
        m.torno((x+dx, c+dy-r*.5, z+4.5), [(.3, 0), (r, r*.35), (r*.8, r*.8), (.3, r)], '#3f6b4a', 9)
    m.tubo([(a+32, d, z+4), (a+32, d-8, z+4)], .25, CREMA, 5); m.torno((a+32, d-13, z+4), [(3, 0), (2.8, 1.4), (2.2, 3.6), (.6, 5)], '#3f7a6a', 12)
    m.tubo([(a+32, d-12, z+4), (a+32, d-17, z+4)], .2, CREMA, 5); m.plano((a+32, d-21, z+4), (2., 0, 0), (0, 4., 0), '#c26a34')


def campanita(m, x, y, z, e):
    """la campana de bronce de adorno, colgada de su caballete"""
    for l in (-1, 1): m.tubo([(x+l*8*e, y, z), (x+l*6*e, y+19*e, z)], 1.1*e, '#3a2a28', 7)
    m.tubo([(x-8.5*e, y+19*e, z), (x+8.5*e, y+19*e, z)], 1.3*e, '#3a2a28', 8)
    m.torno((x, y+3*e, z), [(5.4*e, 0), (5.*e, 1.2*e), (4.5*e, 4*e), (4.2*e, 8*e), (3.4*e, 11*e), (1.6*e, 12.4*e), (.3, 12.8*e)], '#35605a', 16)
    for h in (2.4, 8.4): m.torno((x, y+(3+h)*e, z), [(4.9*e-h*.06, 0), (4.9*e-h*.06, .7*e)], BRONCE, 16)
    m.tubo([(x, y+15.6*e, z), (x, y+19*e, z)], .5*e, BRONCE, 6)


def tansu(m):
    """comoda escalonada a la izquierda del rollo: la campana chica y el incienso"""
    z0, z1 = ZF+2.5, ZF+22
    for x0, x1, al in ((-146., -114., 30.), (-114., -82., 18.), (-82., -54., 6.)):
        m.caja((x0, PISO, z0), (x1, al, z1), 'madera', 'yz', .5, 60.)
        y = PISO+3
        while y+10 < al:
            m.caja((x0+2, y, z1-.2), (x1-2, y+10, z1+1), 'clara', 'z', .4, 50.); m.caja(((x0+x1)/2-3, y+4.4, z1+1), ((x0+x1)/2+3, y+5.6, z1+2), NEGRO, 'z', .2); y += 11.5
    campanita(m, -68, 6, ZF+12, 1.1)
    m.torno((-98, 18, ZF+12), [(3.6, 0), (4.6, 1), (4.8, 5), (4.2, 5.4), (3.6, 2)], BRONCE, 14)          # incensario
    for k in (-1.2, .6, 1.8): m.tubo([(-98+k, 20, ZF+12), (-98+k*1.6, 30, ZF+12)], .18, '#4a3c40', 5)
    m.plano((-98.9, 30.4, ZF+12), (.35, 0, 0), (0, .35, 0), '#ffae50*5')
    m.torno((-132, 30, ZF+12), [(3, 0), (6, 5), (6.4, 10), (3, 14), (2.2, 17), (3, 18)], '#2f5d63', 16)   # jarron con ramas
    for dx, h in ((-7, 24), (3, 30), (9, 18)): m.tubo([(-132, 46, ZF+12), (-132+dx*.5, 46+h*.6, ZF+12), (-132+dx, 46+h, ZF+12)], (.5, .35, .15), '#4a2f2a', 5)
    marco(m, (-100, 58, ZF+2.6), (16, 0, 0), (0, 11.2, 0), 'ola', '#8c6a3a')


def biblioteca(m):
    """pared izquierda: libros de leyendas"""
    x0, x1, z0, z1 = -MX+1, -MX+20, -52., 36.; ys = [PISO+2, -14, 6, 26, 46]; f = 'madera'
    for z in (z0, (z0+z1)/2, z1): m.caja((x0, PISO, z-1), (x1, 66, z+1), f, 'xy', .3)
    for y in ys+[65]: m.caja((x0, y-1.4, z0+1), (x1, y, z1-1), f, 'xzZ', .25)
    m.plano((x0+.4, 16, (z0+z1)/2), (0, 0, -(z1-z0)/2), (0, 50, 0), '#2a1f24')
    for y in ys:
        for a, b in ((z0+1, -9), (-7, z1-1)):
            if (y, a) in ((6, -7), (26, z0+1)): continue
            libros(m, x0, x1, y, a, b, 15)
    campanita(m, x1-9, 6, 10, .75)
    m.torno((x1-8, 26, -34), [(3, 0), (5.4, 4), (5, 9), (2.4, 11)], '#a3593a', 14); m.torno((x1-8, 26, -18), [(2, 0), (3.4, 5), (1.4, 9), (1.8, 10)], JADE, 12)
    for z, y, c in ((-40, 65, '#6b5a48'), (-6, 65, '#35605a'), (16, 65, '#6b5a48')): m.caja((x0+2, y, z), (x1-2, y+9, z+18), c, 'xy')


def lampara(m, x, z):
    """lampara de pie de papel, la unica prendida"""
    for a in (0, 1, 2): g = a*2*pi/3; m.tubo([(x+cos(g)*7, PISO, z+sin(g)*7), (x, PISO+8, z)], .7, NEGRO, 6)
    m.tubo([(x, PISO+7, z), (x, PISO+40, z)], .9, NEGRO, 7)
    m.torno((x, PISO+40, z), [(6, 0), (9.6, 6), (10.4, 14), (9.6, 22), (6, 28)], '#f4c27a*.75', 16)
    for h in (0, 7, 14, 21, 28): r = 6+4.4*sin(pi*h/28)**.7; m.torno((x, PISO+39.7+h, z), [(r+.25, 0), (r+.25, .6)], '#3a2a28', 16)
    m.torno((x, PISO+68, z), [(6.4, 0), (6.4, 1.6), (1, 2.6)], NEGRO, 16)


def sillon(m):
    """el rincon de leer"""
    x, z, g = -116., 78., ((-116., 0, 78.), 12.)
    tela, t2 = '#6e4a38', '#7a5442'
    m.caja((x-17, PISO+6, z-22), (x+17, PISO+19, z+22), tela, 'y', 3., giro=g)
    m.caja((x-13, PISO+18, z-17), (x+17, PISO+24, z+17), t2, 'y', 2.4, giro=g)
    m.caja((x-20, PISO+14, z-22), (x-11, PISO+52, z+22), tela, '', 4., giro=g)
    for l in (-1, 1): m.caja((x-18, PISO+14, z+l*17), (x+17, PISO+33, z+l*26), tela, '', 4., giro=g)
    for dx in (-15, 14):
        for dz in (-21, 21): m.caja((x+dx-2, PISO, z+dz-2), (x+dx+2, PISO+6, z+dz+2), 'madera', 'yY', giro=g)
    n, k = 14, 10                                                                       # la manta, caida sobre un brazo
    P = [[(x-10+24*i/n+sin(j)*.6, PISO+34.4+sin(i*1.3+j)*.7-max(0, abs(j/k-.5)*2-.45)*24, z-22+(j/k-.5)*17+sin(i*.9)*.6) for j in range(k+1)] for i in range(n+1)]
    m.tela(np.array(P), JADE)
    lampara(m, -132, 44)
    X, Z = -120., 122.                                                                  # mesita con te y un libro abierto
    m.torno((X, PISO+17, Z), [(14, 0), (14, 2.4), (13, 3)], 'madera', 24)
    for a in range(4): q = a*pi/2+.6; m.tubo([(X+cos(q)*10, PISO, Z+sin(q)*10), (X+cos(q)*8, PISO+17, Z+sin(q)*8)], 1.3, '#3a2a28', 7)
    m.torno((X-4, PISO+20, Z-3), [(2.2, 0), (3, .5), (3.2, 5), (2.8, 5), (2.6, 1)], '#35605a', 12)
    m.torno((X-8, PISO+20, Z+5), [(2.6, 0), (4.2, 2.4), (3.8, 5.4), (1.6, 7), (.4, 8)], METAL, 12)
    for l in (-1, 1): m.caja((X+4+l*4-3.8, PISO+20, Z-6), (X+4+l*4+3.8, PISO+21, Z+5), CREMA, 'y', .3, giro=((X+4, 0, Z), 14))
    marco(m, (-MX+.4, 40, 70), (0, 0, -15), (0, 10.5, 0), 'ola', '#2a1f24')
    marco(m, (-MX+.4, 42, 108), (0, 0, -9), (0, 11.2, 0), 'calendario', '#4a2f2a')


def cuidados(m):
    """pared derecha: lo de cuidarla. La caja de la pantalla nueva sigue sin abrir"""
    x0, x1 = MX-22, MX-1; f = 'madera'
    for z in (-60, -8, 44):
        for x in (x0+1, x1-1): m.caja((x-1, PISO, z-1), (x+1, 44, z+1), METAL, 'y')
    ys = [PISO+6, -4, 20, 43]
    for y in ys: m.caja((x0, y-1.6, -61), (x1, y, 45), f, 'X', .3, 60.)
    # la caja sin abrir, adelante y con la etiqueta hacia la pecera
    m.caja((x0+1, 20, -50), (x1-1, 42, -24), '#a8804f', 'y', .4)
    m.plano((x0+.8, 31, -37), (0, 0, 11), (0, 10, 0), 'etiqueta')
    # termometro con 32, rociador, frascos
    m.caja((x0+2, -4, -48), (x1-6, 8, -30), NEGRO, 'y', .8)
    dig = {'3': 'abcdg', '2': 'abdeg'}; seg = dict(a=(0, 1, 1, 0), g=(0, 0, 1, 0), d=(0, -1, 1, 0), f=(-1, .5, 0, 1), b=(1, .5, 0, 1), e=(-1, -.5, 0, 1), c=(1, -.5, 0, 1))
    for i, n in enumerate('32'):
        cz = -42.5+i*6.6
        for s in dig[n]: a, b, h, v = seg[s]; m.plano((x0+1.8, 2+b*3.2, cz+a*1.9), (0, 0, 1.6 if h else .4), (0, .4 if h else 1.5, 0), '#ffae3a*3')
    m.torno((x0+10, -4, 4), [(3.4, 0), (3.8, .8), (3.8, 11), (1.4, 14), (1.4, 16)], '#3f7a6a', 12); m.caja((x0+5, 12, 2.6), (x0+13, 15, 5.4), CREMA)
    for z, al, c in ((18, 9, '#8a7a4a'), (27, 11, '#5f8a86'), (36, 8, '#7a5a62')):
        m.torno((x0+10, -4, z), [(3.6, 0), (3.8, .5), (3.8, al), (3, al+1)], c, 12); m.torno((x0+10, -3+al, z), [(3.4, 0), (3.4, 1.8)], '#2f2a30', 12)
    for y, z, c, h in ((-4, -20, '#4b5a3a', 8), (20, -14, CREMA, 5), (20, 8, JADE, 7), (20, 26, COBRE, 6)):
        m.caja((x0+2, y, z), (x1-2, y+h, z+15), c, 'y', .9)
    m.caja((x0+2, PISO+6, -52), (x1-2, -10, -16), '#9a7348', 'y', .6); m.caja((x0+2, PISO+6, -2), (x1-2, -12, 36), '#c8ab74', 'y', 4.)     # sustrato
    m.caja((x0+4, 43, -54), (x1-4, 56, -20), '#6b5a48', 'y'); m.torno((x0+10, 43, 20), [(6, 0), (8, 10), (7, 11)], '#a3593a', 14)
    marco(m, (MX-.4, 48, 74), (0, 0, 12), (0, 15, 0), 'peso', '#2a1f24')
    # gancho para serpientes, apoyado
    m.tubo([(MX-9, PISO, 62), (MX-2, 30, 56)], .8, '#9aa0ac', 8); m.tubo([(MX-2, 30, 56), (MX-1.6, 34, 55), (MX-4, 36, 53), (MX-6, 33, 52)], .6, '#9aa0ac', 7)
    m.tubo([(MX-3.6, 23, 57.4), (MX-2, 30, 56)], 1.5, NEGRO, 8)


def puerta(m):
    """corrediza de papel, entreabierta, con la luz del pasillo; y lo de salir"""
    a, b, y, z = 6., 84., 72., ZD; w = '#3a2a28'
    for x0, x1, y0, y1 in ((a-5, a, PISO, y+5), (b, b+5, PISO, y+5), (a, b, y, y+5)): m.caja((x0, y0, z-2.4), (x1, y1, z), w, 'Zy')
    m.plano(((a+b)/2, (PISO+y)/2, z-.3), (-(b-a)/2, 0, 0), (0, (y-PISO)/2, 0), '#e8a04a*.45')
    for x0, x1, zz in ((b-38, b, z-1.6), (a+20, a+58, z-2.6)):
        m.caja((x0, PISO, zz), (x1, y, zz+.7), '#b9ad8e', 'Zy', .1)
        for x in np.linspace(x0+.6, x1-.6, 4): m.caja((x-.6, PISO, zz-.8), (x+.6, y, zz), w, 'Z', .1)
        for yy in np.linspace(PISO+.6, y-.6, 7): m.caja((x0, yy-.6, zz-.8), (x1, yy+.6, zz), w, 'Z', .1)
    # paraguero, perchero con abrigo, ojotas de madera
    m.torno((106, PISO, z-12), [(6, 0), (6.6, 18), (7.2, 18.6), (6.2, 18.6), (5.4, 4)], '#2f5d63', 16)
    for dx, c, h in ((-2, '#35605a', 44), (2.6, NEGRO, 38)): m.tubo([(106+dx, PISO+2, z-12), (106+dx*2, PISO+h, z-9)], (.6, 2.), c, 8); m.tubo([(106+dx*2, PISO+h, z-9), (106+dx*2.3, PISO+h+6, z-9)], .6, '#8c6a3a', 6)
    m.caja((112, 40, z-1.4), (140, 44, z), 'madera', 'Z', .4)
    n = 18; P = []
    for yy, r, pr in ((41, 2.5, 3), (37, 8, 4), (33, 11, 4.6), (12, 10, 4.4), (-4, 12, 5)):
        P.append([(126+r*cos(pi*j/(n-1)), yy, z-1.4-pr*sin(pi*j/(n-1))-.5*sin(j*2.1+yy*.2)*(0 < j < n-1)) for j in range(n)])
    m.tela(np.array(P)[:, ::-1], '#7a5a42')
    for x in (34, 48):
        m.caja((x-4.5, PISO+2.4, z-30), (x+4.5, PISO+4.4, z-10), 'clara', '', .8)
        for d in (-25, -15): m.caja((x-4, PISO, z+d-1), (x+4, PISO+2.4, z+d+1), 'madera', 'yY')
        m.tubo([(x-3.6, PISO+4.4, z-17), (x, PISO+7, z-21), (x+3.6, PISO+4.4, z-17)], .6, '#8a3a2c', 6)


def piso_cosas(m):
    def disco(c, r, mat, n=48):
        V = [c]+[(c[0]+r*cos(2*pi*i/n), c[1], c[2]-r*sin(2*pi*i/n)) for i in range(n)]
        F = [(0, i+1, (i+1) % n+1) for i in range(n)]; U = [(.5, .5)]+[(.5+.5*cos(2*pi*i/n), .5+.5*sin(2*pi*i/n)) for i in range(n)]; m.sumar(V, F, mat, [U[i] for f in F for i in f])
    disco((10, PISO+.35, 90), 46, 'alfombra')
    for x, z, c in ((-42, 100, '#7c3a2c'), (-30, 130, '#2f5d63'), (64, 96, '#8a6a3a')):     # almohadones
        m.torno((x, PISO+.3, z), [(9, 0), (12, 1.6), (12, 3.4), (9, 4.8), (.4, 5.2)], c, 4, giro=((x, 0, z), 45+x))
    y = PISO+.6                                                                              # libros en el piso, uno abierto en la alfombra
    for w, h, l, c, g in ((17, 3.2, 23, '#2f5d63', 16), (15, 2.6, 21, '#7c2028', -6), (14, 3.4, 20, '#c8b48c', 24)):
        m.caja((88-w/2, y, 118-l/2), (88+w/2, y+h, 118+l/2), c, 'y', .2, giro=((88, 0, 118), g)); y += h
    for l in (-1, 1): m.caja((24+l*5.4-5.2, PISO+.6, 84), (24+l*5.4+5.2, PISO+2.2, 99), CREMA, 'y', .4, giro=((24, 0, 91), -22))
    m.caja((118, PISO, -74), (144, PISO+22, -50), '#9a7348', 'y', .5, giro=((131, 0, -62), 14)); m.caja((126, PISO+22, -72), (138, PISO+22.6, -52), '#c8ab74', 'y', .05, giro=((131, 0, -62), 14))
    # farol de papel del techo, apagado
    c = (20., TECHO, 50.); m.tubo([(c[0], TECHO, c[2]), (c[0], TECHO-14, c[2])], .5, NEGRO, 6)
    m.torno((c[0], TECHO-34, c[2]), [(5, 0), (12, 4), (15, 10), (12, 16), (5, 20)], '#8a8270', 20)
    for h, r in ((0, 5.4), (20, 5.4)): m.torno((c[0], TECHO-34+h, c[2]), [(r, 0), (r, 1.2)], NEGRO, 20)


CAJA = caja(); COSAS = Malla('Cosas')
for f in (vigas, mueble, pared_rollo, ventana, tansu, biblioteca, sillon, cuidados, puerta, piso_cosas): f(COSAS)
CAJA, COSAS = CAJA.objeto(), COSAS.objeto()
COSAS.data.calc_loop_triangles(); print('TRIANGULOS', len(COSAS.data.loop_triangles))

# ------------------------------------------------------------------ luces, solo para hornear
luna = (7.6, 9., -15.)
luz('SUN', 'Luna', (0, 0, 0), 2.6, (.55, .70, 1.), np.array(luna)*-1, angle=radians(.8))
luz('AREA', 'Cielo', (89, 41, ZF-6), 30000, (.45, .65, 1.), (60, 10, 40), shape='RECTANGLE', size=76, size_y=62)
luz('POINT', 'Pecera', (0, 34, -4), 34000, (1, .62, .30), shadow_soft_size=10)
luz('POINT', 'Lampara', (-124, 30, 44), 30000, (1, .62, .28), shadow_soft_size=10)
luz('POINT', 'Rollo', (0, 70, ZF+28), 9000, (1, .72, .42), shadow_soft_size=8)
luz('POINT', 'Rincon', (104, 46, 0), 9000, (1, .70, .45), shadow_soft_size=8)
luz('POINT', 'Pasillo', (45, 24, ZD-9), 14000, (1, .55, .2), shadow_soft_size=5)
w = bpy.data.worlds.new('w'); escena.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.16, .24, .42, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .10
P = Malla('Pecera')                                              # la pecera y la mesa estorban la luz; no se exportan
P.caja((-70, TAPA, -58), (70, -2.3, 58), '#40291f')
for a in (-1, 1):
    for b in (-1, 1): P.caja((a*42, -2.3, b*30), (a*43.5, 19, b*31.5), '#40291f')
    P.caja((-43, -2.3, a*30), (43, 6, a*31.5), '#40291f'); P.caja((a*42, -2.3, -31), (a*43.5, 6, 31), '#40291f'); P.caja((-43, 18, a*30), (43, 19, a*31.5), '#40291f'); P.caja((a*42, 18, -31), (a*43.5, 19, 31), '#40291f')
PEC = P.objeto()

# ------------------------------------------------------------------ hornear
configurar_horno()
DIBUJOS = {'rollo', 'ola', 'tira', 'peso', 'calendario', 'etiqueta', 'alfombra'}
LADOS = {'Caja': 512, 'Cosas': 1024} if RAPIDO else {'Caja': 2048, 'Cosas': 4096}
chico = lambda p, o: p.center[2] > 86 and o.name == 'Cosas' or p.center[2] < PISO+1 and abs(p.normal[2]) < .5
if '--reves' in sys.argv: marcar_reves()
if FOTO:
    fotos(FOTO, (('pelea', (0, 34, 75), (0, 8, -30)), ('izq', (30, 30, 20), (-100, 10, 20)), ('der', (-30, 30, 20), (100, 10, 0)), ('frente', (0, 40, -20), (10, 0, 100)), ('alto', (130, 92, 150), (-30, -20, -20))), PEC, 24)
    sys.exit()

for o in (CAJA, COSAS):
    desplegar(o, LADOS, DIBUJOS, chico)
    if '--solo-uv' not in sys.argv: guardar_crudo(o, LADOS)

# ------------------------------------------------------------------ exportar, y lo de la ventana
M = Malla('Paisaje'); M.plano((89, 41, ZF-30), (75, 0, 0), (0, 46.9, 0), '#000001'); PAI = M.objeto()
exportar((CAJA, COSAS, PAI), 'cuarto', SAL+'/cuarto.glb')
cuarto_pinturas.noche().save(SAL+'/paisaje.png')
