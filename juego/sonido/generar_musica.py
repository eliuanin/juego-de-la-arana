"""Genera la música de los jefes, desde cero, como generar.py los sonidos (no usa grabaciones de nadie).
Uso: python generar_musica.py [escorpion sapo mantis gekko serpiente]   (desde juego/sonido; necesita numpy, scipy y ffmpeg)

Cada jefe tiene un tema hecho de capas que duran lo mismo y se repiten sin corte (el eco del final ya
está sumado al principio). musica.gd las hace sonar todas juntas, siempre en el mismo punto, y sube o
baja cada una según cómo va la pelea:
  fondo    desde que se entra al terrario
  pulso    cuando el jefe termina de presentarse y empieza la pelea
  furia    en la segunda fase
  tercera  en la tercera fase (solo el escorpión tiene)
Los tambores de la música son de otro tono y otro color que los que avisan un ataque (el tambor del
sapo, las pinzas del escorpión, las hoces de la mantis, los chasquidos del gekko, el campanazo de la serpiente), para que no se confundan con ellos.
Se guardan en musica/<jefe>_<capa>.ogg."""
import os, sys, subprocess, tempfile, wave, zlib
import numpy as np
from scipy import signal
import generar as g
from generar import SR, T, banda, cae, modos, granos, garganta, tono, sumar

NOTAS = {'C': 0, 'C#': 1, 'Db': 1, 'D': 2, 'D#': 3, 'Eb': 3, 'E': 4, 'F': 5, 'F#': 6, 'Gb': 6, 'G': 7,
         'G#': 8, 'Ab': 8, 'A': 9, 'A#': 10, 'Bb': 10, 'B': 11}


def hz(nombre):
    """'Eb3' -> 155.6"""
    letra, octava = nombre[:-1], int(nombre[-1])
    return 440 * 2 ** ((NOTAS[letra] + 12 * (octava + 1) - 69) / 12)


def al(a, b): return g.azar.uniform(a, b)
def ruido(dur): return g.azar.standard_normal(int(SR * dur))


# ---- la pista: un rollo que se cierra sobre sí mismo

class Pista:
    def __init__(s, bpm, compases, por_compas=4):
        s.pulso = 60 / bpm; s.por_compas = por_compas
        s.largo = compases * por_compas * s.pulso
        s.n = int(round(s.largo * SR))
        s.seco = np.zeros((2, s.n)); s.envio = np.zeros((2, s.n))

    def en(s, pulso):
        """segundos de un pulso (contados desde el principio)"""
        return pulso * s.pulso

    def t(s):
        return np.arange(s.n) / SR

    def poner(s, x, en, vol=1., pan=0., eco=.3, humano=.006):
        """un sonido que empieza en "en" segundos; lo que pasa del final sigue en el principio"""
        x = np.asarray(x, float) * vol * al(.88, 1.0)
        i = int(round((en + al(-humano, humano)) * SR)) % s.n
        izq, der = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        hecho = 0
        while hecho < len(x):
            cuanto = min(len(x) - hecho, s.n - i)
            parte = x[hecho:hecho + cuanto]
            for c, v in ((0, izq), (1, der)):
                s.seco[c, i:i + cuanto] += parte * v
                s.envio[c, i:i + cuanto] += parte * v * eco
            hecho += cuanto; i = 0

    def tocar(s, x, pulso, **k):
        s.poner(x, s.en(pulso), **k)

    def sonar(s, sala=2.2, brillo=5000):
        """seco + eco de templo, en vuelta: el eco del final cae al principio"""
        sale = s.seco.copy()
        for c in range(2):
            t = T(sala * 1.3)
            ir = banda(g.azar.standard_normal(len(t)), 150, brillo) * np.exp(-6.9 * t / sala)
            ir[:int(SR * .018)] = 0
            for _ in range(9): ir[int(SR * al(.018, .09))] += al(-1, 1) * 8
            ir /= np.sqrt(np.sum(ir ** 2))
            sale[c] += np.fft.irfft(np.fft.rfft(s.envio[c]) * np.fft.rfft(ir, s.n), s.n)
        # sin lo que no se oye: dos vueltas para que el filtro arranque asentado
        dos = np.concatenate([sale, sale], 1)
        dos = signal.sosfilt(signal.butter(2, 32, 'high', fs=SR, output='sos'), dos)
        return dos[:, s.n:]


def sube_baja(t, sube, baja, total):
    return np.minimum(1, t / max(sube, 1e-4)) * np.clip((total - t) / max(baja, 1e-4), 0, 1)


def vuelta(p, periodo, fase=0.):
    """0 a 1 a 0, que da vueltas enteras en la pista (para que no salte al repetirse)"""
    veces = max(1, round(p.largo / periodo))
    return .5 - .5 * np.cos(2 * np.pi * (p.t() / p.largo * veces + fase))


# ---- instrumentos

def cuerda(f, dur=1.5, t60=1.5, brillo=5000, golpe=.5, zumbido=0., pos=.18):
    """cuerda pulsada (oud, koto, shamisen, biwa): Karplus-Strong. zumbido: el chirrido de la cuerda que
    roza el puente (sawari) del shamisen y la biwa"""
    dur = min(dur, t60 * 1.2)
    n = int(SR * dur); N = max(2, int(round(SR / f - .5)))
    exc = banda(g.azar.standard_normal(N), 60, brillo)
    exc -= np.roll(exc, max(1, int(N * pos)))
    x = np.zeros(n); x[:N] = exc
    a = np.zeros(N + 2); a[0] = 1; per = 10 ** (-3 / (f * t60)); a[N] -= per / 2; a[N + 1] -= per / 2
    y = signal.lfilter([1.], a, x); y /= np.max(np.abs(y)) + 1e-9
    if zumbido:
        y = (1 - zumbido) * y + zumbido * banda(np.tanh(y * 5), 600, 7000) * .7
    if golpe:
        y += banda(ruido(dur), 1200, 7000) * cae(T(dur), 160, .0004) * golpe * .35
    y[-int(SR * .02):] *= np.linspace(1, 0, int(SR * .02))
    return y


def parche(f, dur=.9, apaga=8., baja=1.6, chasquido=.25, brillo=1500):
    """cuero de tambor con la mano: el tono cae apenas después del golpe"""
    t = T(dur); fr = f * (1 + (baja - 1) * np.exp(-t * 28))
    x = tono(fr) * cae(t, apaga, .0012)
    x += .3 * tono(fr * 1.59) * cae(t, apaga * 1.8) + .14 * tono(fr * 2.14) * cae(t, apaga * 2.6)
    x += banda(ruido(dur), 120, brillo) * cae(t, 50, .0005) * chasquido
    return x


def tek(f=700, brillo=6000):
    """el borde del darbuka"""
    t = T(.25)
    return (modos(.25, [(f, 1, 42), (f * 1.73, .5, 60), (f * 2.9, .3, 80)]) * .6
            + banda(ruido(.25), 2200, brillo) * cae(t, 130, .0003))


def madera(f=330, dur=.35):
    """mokugyo: el pez de madera hueco de los templos"""
    return modos(dur, [(f, 1, 24), (f * 2.62, .3, 42), (f * 4.3, .12, 70)]) + banda(ruido(dur), 1500, 5000) * cae(T(dur), 300, .0002) * .3


def campana(f, dur=7., apaga=.6):
    """campana grande de templo: parciales que no son armónicos y que baten de a pares"""
    lista = []
    for r, v, k in [(1, 1, 1), (2.0, .6, 1.6), (2.76, .45, 2.2), (4.07, .25, 3.2), (5.4, .2, 4), (8.9, .08, 6)]:
        lista += [(f * r, v, k * apaga), (f * r * 1.0035, v * .7, k * apaga * 1.1)]
    golpe = banda(ruido(dur), 200, 1500) * cae(T(dur), 30, .002) * .15
    return modos(dur, lista, .001) + golpe


def cuenco(f, dur=8.):
    """cuenco de metal que canta"""
    return modos(dur, [(f, 1, .45), (f * 1.004, .8, .5), (f * 2.71, .45, .8), (f * 2.716, .35, .9), (f * 5.15, .18, 1.4)], .0005)


def kane(f=880, dur=1.6):
    """gong chiquito de mano"""
    return modos(dur, [(f, 1, 3), (f * 1.48, .7, 4), (f * 2.17, .5, 5), (f * 3.31, .35, 7), (f * 4.76, .2, 9)], .01)


def soplo(notas, pulso, aire_=.25, vibrato=.007, armonicos=(1, .3, .12, .05), muraiki=0., glisa=.06):
    """flauta de caña (ney, shakuhachi) o cuerda frotada si lleva muchos armónicos. notas:
    (pulso en que empieza, cuántos pulsos dura, nota, fuerza), contados desde la primera"""
    fin = max(e + d for e, d, _, _ in notas) * pulso + .6
    n = int(SR * fin); t = np.arange(n) / SR
    f = np.full(n, hz(notas[0][2])); amp = np.zeros(n); vib = np.zeros(n); sopla = np.zeros(n)
    for e, d, nombre, fu in notas:
        i0 = int(e * pulso * SR); i1 = min(n, int((e + d) * pulso * SR))
        f[i0:] = hz(nombre)
        largo = (i1 - i0) / SR; tt = np.arange(n - i0) / SR
        env = np.minimum(1, tt / .09) * np.where(tt < largo, 1 - .15 * tt / max(largo, .1), np.exp(-(tt - largo) * 9))
        amp[i0:] = np.maximum(amp[i0:], env * fu)
        vib[i0:i1] = np.clip((tt[:i1 - i0] - .35) / .6, 0, 1)
        if muraiki:  # el golpe de aire al empezar la nota
            sopla[i0:] += np.exp(-tt / .07) * np.minimum(1, tt / .01) * muraiki * fu
    a = 1 - np.exp(-1 / (glisa * SR)); f = signal.lfilter([a], [1, a - 1], f, zi=[f[0] * (1 - a)])[0]
    amp = signal.lfilter([.004], [1, -.996], amp)
    f = f * (1 + vibrato * vib * np.sin(2 * np.pi * 5.1 * t) + .002 * np.sin(2 * np.pi * .7 * t))
    fase = 2 * np.pi * np.cumsum(f) / SR
    son = sum(v * np.sin((i + 1) * fase) for i, v in enumerate(armonicos))
    son = son * (f < 7000)
    aliento = banda(ruido(fin), 400, 6500)
    x = son * (1 - aire_) * amp + aliento * (.5 + .5 * np.sin(fase)) * aire_ * amp * 1.4
    return x + banda(ruido(fin), 800, 6000) * sopla * .5


def bordon(f, dur, voces=3, cents=7, corte=700, abre=None):
    """nota tenida de serrucho (armonio, cuerno, caña libre): voces apenas desafinadas.
    abre: de 0 a 1, cuánto se abre el filtro en cada momento"""
    t = T(dur); x = np.zeros(len(t))
    for v in range(voces):
        c = (v - (voces - 1) / 2) * cents * 2 / max(voces - 1, 1)
        x += signal.sawtooth(2 * np.pi * f * 2 ** (c / 1200) * t + al(0, 6.28))
    cerrado = banda(x, None, corte * .5); abierto = banda(x, None, corte * 1.6)
    if abre is None: abre = .5
    return (cerrado * (1 - abre) + abierto * abre) / voces


VOCALES = {'o': [(400, 80, 1), (780, 90, .6), (2450, 120, .12)], 'a': [(720, 90, 1), (1150, 100, .55), (2600, 130, .15)],
           'u': [(320, 70, 1), (700, 90, .35), (2350, 120, .07)]}


def coro(f, dur, vocal='o', voces=4, vib=.005):
    """voces de hombre tenidas, sin palabras"""
    t = T(dur); x = np.zeros(len(t))
    for v in range(voces):
        fr = f * 2 ** (al(-9, 9) / 1200) * (1 + vib * np.sin(2 * np.pi * al(4.2, 5.4) * t + al(0, 6.28))
                                             + .003 * np.sin(2 * np.pi * al(.1, .3) * t + al(0, 6.28)))
        x += g.unir(garganta(dur, fr, VOCALES[vocal], aire_=.12))
    return x / voces


def golpe_grave(f=42, dur=2.2):
    """golpe hondo de tambor enorme, con arena que vuela"""
    return parche(f, dur, 3.2, 2.2, .45, 700) + banda(ruido(dur), 300, 2500) * cae(T(dur), 7, .03) * .12


def cascabel(dur, cuantos, fuerza=1.):
    """sonajero seco"""
    return granos(dur, cuantos, 3000, 9500, 900) * fuerza


def tremolo(p, notas, desde, hasta, cada=.25, vol=.2, pan=.3, brillo=6000, t60=.5, sube=True):
    """la misma cuerda pulsada muy seguido (qanun, koto): notas se alternan"""
    k = 0; pulso = desde
    while pulso < hasta - 1e-6:
        fu = (.5 + .5 * (pulso - desde) / (hasta - desde)) if sube else 1
        p.tocar(cuerda(hz(notas[k % len(notas)]), .5, t60, brillo, .25), pulso, vol=vol * fu * al(.7, 1), pan=pan, eco=.4, humano=.003)
        k += 1; pulso += cada


def frase(p, notas, empieza, **k):
    p.tocar(soplo(notas, p.pulso, **{a: b for a, b in k.items() if a not in ('vol', 'pan', 'eco')}), empieza,
            vol=k.get('vol', .5), pan=k.get('pan', 0.), eco=k.get('eco', .45), humano=0)


def cuerdas(p, notas, vol, pan, **k):
    """notas: (pulso, nota, fuerza); varias notas en un mismo pulso salen rasgueadas"""
    for pulso, nombres, fu in notas:
        for i, nombre in enumerate(nombres.split('+')):
            p.poner(cuerda(hz(nombre), **k), p.en(pulso) + i * .028, vol=vol * fu, pan=pan, eco=k.get('eco_', .3))


# ---- instrumentos de cada jefe

def cana(notas, pulso, agudo=False):
    """caña doble del desierto (duduk grave, zurna aguda): nasal, con mucho armónico y poco aire"""
    arm = (1, .85, .7, .6, .5, .42, .35, .3, .24, .18, .13, .1) if agudo else (1, .7, .45, .3, .2, .13, .08, .05)
    x = soplo(notas, pulso, aire_=.08, vibrato=.012 if agudo else .008, armonicos=arm, muraiki=.25, glisa=.05)
    return banda(x, 180, 5200 if agudo else 3000)


def huesos(k=1.):
    """dos placas de caparazón que chocan: más agudo y más seco que la pinza de verdad (_chas en generar.py)"""
    b = al(.95, 1.05) * k
    return (modos(.12, [(1650 * b, 1, 95), (2870 * b, .55, 130), (4300 * b, .3, 170)])
            + banda(ruido(.12), 2500, 9000) * cae(T(.12), 260, .0002) * .5)


def bendir(f=88, fuerte=1.):
    """el tambor de marco del desierto, con la tripa que zumba debajo del cuero"""
    x = parche(f, .7, 9, 1.25, .25, 1800)
    zumba = banda(ruido(.7), 1800, 7000) * cae(T(.7), 22, .003) * .25
    return (x + zumba) * fuerte


def gimbri(f, dur=1.1):
    """bajo de tres cuerdas con caja de cuero (gnawa): la chapa de metal le pone el chirrido de arena"""
    return sumar((cuerda(f, dur, .7, 1700, .9, .5, .12), 0, 1), (parche(f * 1.5, .25, 18, 1.1, .1, 600), 0, .35))


def arena_cae(dur, fuerza=1.):
    """arena que se escurre: siseo que se hincha y se va"""
    t = T(dur)
    return g.aire(dur, lambda tt: 2600 + 1400 * np.sin(np.pi * np.clip(tt / dur, 0, 1)), 1.1,
                  lambda tt: np.sin(np.pi * np.clip(tt / dur, 0, 1)) ** 1.5) * fuerza * .25


def desde_abajo(dur=1.6):
    """lo que viene de abajo de la arena: un rumor que se junta y revienta en un golpe hondo"""
    t = T(dur)
    rumor = banda(ruido(dur), 30, 260) * (t / dur) ** 3 * .7 + granos(dur, 70, 300, 1800, 160, lambda n: np.sqrt(g.azar.random(n)))[:len(t)] * .2
    return np.concatenate([rumor, golpe_grave(40, 2.0) * 1.2])


def latigo(dur=.4):
    """la cola fina que restalla: un zumbido que corta el aire y el chasquido"""
    t = T(dur); i = int(SR * .12)
    silba = g.aire(.12, lambda tt: 1500 + 9000 * tt / .12, .7, lambda tt: (tt / .12) ** 2) * .4
    chas = banda(ruido(dur - .12), 2500, 10000) * cae(T(dur - .12), 140, .0002)
    return np.concatenate([silba, chas])


def enjambre(dur, cuantos):
    """las crías que corren por todos lados: patitas chiquitas"""
    return granos(dur, cuantos, 3800, 9500, 1800)


def croac(nota, dur=.6, golpes=11., boca=.8):
    """el sapo canta su sutra croando: la bolsa se llena y suelta, en la nota"""
    f = hz(nota)
    return g._croar(dur, f, f * .94, golpes, boca)


def garganta_baja(nota, dur, ronco=.18):
    """canto de garganta, como de monje: la misma garganta del sapo (generar.py), tenida y en la nota"""
    f = hz(nota); d = dur
    x = g._bestia(d, g.curva(d, (0, f * .97), (.15, f), (.85, f), (1, f * .96)), g.PECHO, ronco, .25, .05, 1.6)
    return x * sube_baja(T(d), .5, .9, d)


def ranita(f):
    """rana chica en la lluvia: kerok"""
    d = al(.12, .2)
    return g._croar(d, f, f * 1.15, al(28, 40), al(1.6, 2.2)) * .6


def gota_koto(nota):
    """gota que cae en la cuerda: koto agudo y corto"""
    return cuerda(hz(nota), .6, .35, 7000, .15, 0, .3)


def trueno(dur=6.):
    t = T(dur)
    x = banda(ruido(dur), 22, 220, 4) * (np.minimum(1, t / 1.2) * np.exp(-np.maximum(t - 1.2, 0) * .8))
    x *= 1 + .6 * banda(ruido(dur), None, 3) * 8
    return sumar((x, 0, 1), (granos(dur * .5, 40, 120, 700, 60), 0, .15))


def lluvia_cae(dur):
    return banda(ruido(dur), 1200, 9000) * .2 + granos(dur, int(dur * 220), 2500, 9000, 2200)[:int(SR * dur)] * .5


def hyoshigi():
    """las dos tablas que se golpean en el teatro antes de que pase algo"""
    una = lambda: modos(.25, [(2250 * al(.98, 1.02), 1, 55), (3650, .5, 75), (5300, .3, 105)]) + banda(ruido(.25), 3000, 9000) * cae(T(.25), 300, .0002) * .6
    return sumar((una(), 0, 1), (una(), .11, .8))


def paso_tatami():
    """un paso en el tatami: casi nada"""
    t = T(.18)
    return banda(ruido(.18), 500, 2600) * cae(t, 26, .015) + parche(140, .18, 30, 1.1, 0, 300) * .2


def subida(dur, centro=2000, octavas=1.):
    """un soplo que crece y se corta: las hoces que pasan"""
    return g.aire(dur, lambda tt: centro * (.5 + tt / dur), octavas, lambda tt: (np.clip(tt / dur, 0, 1)) ** 3) * .5


def fantasma(nota, dur, baja=.03):
    """voces que no son de nadie: aparecen al revés y se van cayendo de tono"""
    f = hz(nota); t = T(dur)
    x = np.zeros(len(t))
    for v in range(3):
        fr = f * 2 ** (al(-12, 12) / 1200) * (1 - baja * t / dur) * (1 + .006 * np.sin(2 * np.pi * al(4, 6) * t))
        x += g.unir(garganta(dur, fr, VOCALES['u'], aire_=.25))
    return x / 3 * (t / dur) ** 2 * np.clip((dur - t) / .08, 0, 1)


def campanita(nota, dur=2.5):
    """armónico de koto: casi una campanita"""
    f = hz(nota)
    return modos(dur, [(f, 1, 1.6), (f * 2, .3, 2.5), (f * 3, .1, 4)], .001)


# ---- El Viejo Rey de la Arena
# Un escorpión viejo que anda como un rōnin, un samurái vagabundo sin señor: sombrero de paja, vincha,
# barbijo. Sale de una cueva de arena, amenaza alzándose y haciendo chasquear las pinzas, escupe veneno.
# En la segunda fase pierde el sombrero y ataca desde abajo de la arena (la cola enterrada); en la
# tercera la cola se le parte en dos látigos y le bajan crías del lomo.
# El instrumento es el shamisen, el de los músicos que andaban de pueblo en pueblo: tres cuerdas, la
# púa grande que pega también en el cuero, y el chirrido de la cuerda que roza (sawari). Va en la escala
# de las canciones de camino (min'yō: D F G A C), no en la de la mantis. El viento y la arena siguen.

def shamisen(f, fuerte=1., dur=1.1, t60=.75):
    """una nota de shamisen: la cuerda con su chirrido y la púa que pega en el cuero"""
    cuerpo = parche(320 * al(.97, 1.03), .12, 40, 1.15, .6, 3500)
    return sumar((cuerda(f, dur, t60, 3600, 1.1, .42, .1), 0, 1), (cuerpo, 0, .35 * fuerte)) * fuerte


def shamisen_frase(p, notas, vol=.5, pan=0., eco=.3, octava=0):
    """notas: (pulso, nota o 'X' para un golpe de púa al cuero solo, fuerza)"""
    for pulso, nombre, fu in notas:
        if nombre == 'X':
            p.tocar(parche(300, .1, 45, 1.1, .8, 4000), pulso, vol=vol * .5 * fu, pan=pan, eco=eco)
            continue
        n = nombre[:-1] + str(int(nombre[-1]) + octava)
        p.tocar(shamisen(hz(n), fu), pulso, vol=vol * fu, pan=pan, eco=eco)


REY = [(0, 'D3', 1), (3, 'F3', .8), (4, 'G3', .9), (6, 'A3', 1), (7, 'G3', .6), (7.5, 'F3', .6), (8, 'G3', .9),
       (11, 'F3', .7), (12, 'D3', 1), (14, 'C3', .7), (15, 'D3', .9)]


def escorpion():
    def pista(): return Pista(240, 16, 8)   # pulso = corchea, 120 negras por minuto
    C = 8
    capas = {}

    # fondo: la cueva y el camino. Viento y arena, un bordón hondo, y el rōnin que toca su tema despacio, lejos
    p = pista()
    hincha = vuelta(p, p.largo / 2)
    p.poner(bordon(hz('D1'), p.largo, 3, 9, 260, hincha) * (.6 + .4 * hincha), 0, .6, 0, .25, 0)
    p.poner(bordon(hz('A1'), p.largo, 3, 7, 380, 1 - hincha) * .5, 0, .35, .15, .3, 0)
    for c in range(0, 16, 4):
        p.tocar(arena_cae(3.2), c * C + 3, vol=.6, pan=-.5 if c % 8 else .5, eco=.3)
    lento = [(q * 2, n, fu) for q, n, fu in REY]          # el tema al doble de largo, nota por nota
    shamisen_frase(p, lento, .42, -.2, .55)
    shamisen_frase(p, [(32 + q * 2, n, fu * .85) for q, n, fu in REY], .36, .2, .55)
    for c in range(2, 16, 5):
        p.tocar(granos(.5, 26, 220, 900, 90), c * C + 5, vol=.3, pan=al(-.6, .6), eco=.4)
    capas['fondo'] = p

    # pulso: la pelea. El shamisen a la carga (estilo tsugaru: rasguido, púa al cuero, notas que se
    # sueltan), un bajo de shamisen grueso y las placas del caparazón que marcan el paso
    p = pista()
    riff_a = [(0, 'D3', 1), (1, 'X', .8), (1.5, 'D3', .6), (2, 'A3', .9), (3, 'G3', .75), (3.5, 'F3', .6), (4, 'G3', .9),
              (5, 'X', .8), (5.5, 'A3', .7), (6, 'C4', .95), (7, 'A3', .8)]
    riff_b = [(0, 'D3', 1), (1, 'X', .8), (1.5, 'F3', .6), (2, 'G3', .9), (3, 'A3', .8), (3.5, 'G3', .6), (4, 'F3', .85),
              (5, 'X', .8), (5.5, 'D3', .7), (6, 'C3', .9), (7, 'D3', .85)]
    for c in range(16):
        riff = riff_a if c % 2 == 0 else riff_b
        shamisen_frase(p, [(c * C + q, n, fu) for q, n, fu in riff], .48, -.2, .3)
        raiz = {6: 'C2', 7: 'C2', 10: 'A1', 11: 'A1'}.get(c, 'D2')
        for q, fu in ((0, 1), (3, .6), (4, .85)):
            p.tocar(shamisen(hz(raiz), fu, 1.4, 1.0), c * C + q, vol=.5 * fu, pan=.05, eco=.2)
        for q, fu, pan in ((2, .8, .35), (6, .9, -.35), (7, .45, .35)):
            p.tocar(huesos(1 if pan < 0 else 1.12), c * C + q, vol=.24 * fu, pan=pan, eco=.2)
    shamisen_frase(p, [(12 * C + q, n, fu) for q, n, fu in REY], .5, .3, .35, 1)   # el tema arriba, contestando
    capas['pulso'] = p

    # furia: sin sombrero y con la cola bajo la arena. Golpes que suben de abajo y el shamisen picando
    # la misma nota muy rápido (hajiki), con el tema una octava arriba
    p = pista()
    for c in range(0, 16, 2):
        p.poner(desde_abajo(1.6), p.en(c * C) - 1.6, vol=.7, pan=0, eco=.45, humano=0)
    picado = ['D4', 'D4', 'C4', 'A3', 'D4', 'F4', 'G4', 'A4']
    for c in range(16):
        n = picado[c % len(picado)]
        tremolo(p, (n, n), c * C + 4, c * C + 8, .5, .22, .45, 4000, .45)
    for c in (0, 8):
        shamisen_frase(p, [(c * C + q, n, fu) for q, n, fu in REY], .45, -.35, .4, 1)
    for c in range(1, 16, 4):
        p.tocar(arena_cae(2.0, 1.3), c * C + 4, vol=.45, pan=al(-.7, .7), eco=.3)
    capas['furia'] = p

    # tercera: dos colas como látigos, cada una a su ritmo, las crías corriendo, y el shamisen rasgueando
    p = pista()
    for c in range(16):
        for q in (0, 3):
            p.tocar(latigo(), c * C + q, vol=.5, pan=-.55, eco=.35)
        for q in (1.5, 5, 6.5):
            p.tocar(latigo(), c * C + q, vol=.42, pan=.55, eco=.35)
        for q in (0, 2, 4, 6):  # rasguido de dos cuerdas a la vez
            for k, n in enumerate(('D4', 'A4')):
                p.poner(shamisen(hz(n), .8, .5, .35), p.en(c * C + q) + k * .018, vol=.18, pan=.25, eco=.3)
    x = enjambre(p.largo - .1, int(p.largo * 160))
    x = x[:p.n] * (.35 + .65 * vuelta(p, p.largo / 16))[:len(x)]
    p.poner(x, 0, .3, -.3, .35, 0)
    p.poner(enjambre(p.largo - .1, int(p.largo * 130))[:p.n] * (.35 + .65 * vuelta(p, p.largo / 16, .5))[:len(x)], 0, .26, .35, .35, 0)
    for c in range(0, 16, 2):
        p.tocar(golpe_grave(46, 1.6), c * C + 4, vol=.18, eco=.4)
    capas['tercera'] = p
    return capas, dict(sala=2.0, brillo=4200)


# ---- El sapo del tambor
# Un sapo gordo de mitología japonesa: solemne como un monje (se presenta con una reverencia, junta las
# palmas, vive en una sala de templo con tatamis, ranas de piedra, faroles y la soga sagrada) pero es un
# depredador que se come a la araña. Croa desde la panza, se infla, saca la lengua, toca el tambor para
# atacar. En la segunda fase ruge, toca el tambor y se larga a llover.
# La música es un sutra: el pez de madera marca el paso y el sapo lo canta croando, con su garganta.
# Ningún tambor de cuero: el único tambor es el suyo, el que avisa. Mi in (E F A B C).

def sapo():
    def pista(): return Pista(66, 10)
    capas = {}

    # fondo: la sala del templo. La campana grande y el canto de garganta, hondo y lento
    p = pista()
    for c in (0, 5):
        p.tocar(campana(hz('E2'), 9, .45), c * 4, vol=.6, pan=-.15 if c else .15, eco=.6)
    canto = [(0, 7.5, 'E2'), (8, 7.5, 'E2'), (16, 3.5, 'F2'), (20, 7.5, 'E2'), (28, 3.5, 'B1'), (32, 7.5, 'E2')]
    for q, d, n in canto:
        p.tocar(garganta_baja(n, d * p.pulso), q, vol=.5, pan=-.1, eco=.55, humano=0)
        p.tocar(garganta_baja(n[0] + str(int(n[1]) + 1), d * p.pulso, .12), q + .05, vol=.16, pan=.2, eco=.55, humano=0)
    p.poner(bordon(hz('E1'), p.largo, 2, 5, 200) * (.6 + .4 * vuelta(p, p.largo / 5)), 0, .35, 0, .3, 0)
    capas['fondo'] = p

    # pulso: el sutra. Pez de madera parejo, el sapo croa el tema, y la campanita del altar
    p = pista()
    for c in range(10):
        for pulso in range(4):
            p.tocar(madera(al(300, 312) if pulso else 290), c * 4 + pulso, vol=.42 if pulso == 0 else .3, pan=-.25, eco=.35, humano=.002)
    tema = [(0, 'E2', .9, 1), (1.5, 'E2', .35, .6), (2, 'F2', .8, .9), (3, 'E2', .8, .85),
            (4, 'B1', 1.3, 1), (6, 'C2', .5, .7), (6.5, 'B1', .9, .8)]
    for c in range(0, 10, 2):
        for q, n, d, fu in tema:
            n_ = {'E2': 'A2', 'F2': 'B2', 'B1': 'E2', 'C2': 'F2'}[n] if c == 6 else n   # una vuelta más arriba
            p.tocar(croac(n_, d * p.pulso * 1.1, 10.5), c * 4 + q, vol=.55 * fu, pan=.05, eco=.4)
    for c in range(0, 10, 2):
        p.tocar(kane(hz('B5'), 2.2), c * 4 + 2.5, vol=.16, pan=.45, eco=.5)
    cuerdas(p, [(c * 4 + 3, n, .8) for c, n in ((1, 'B3'), (3, 'C4'), (5, 'A3'), (7, 'B3'), (9, 'F3'))],
            .3, .35, dur=2.0, t60=1.8, brillo=4500, golpe=.4)
    capas['pulso'] = p

    # furia: la lluvia. Gotas en las cuerdas, ranas chicas que croan juntas, truenos lejos, y el shakuhachi
    p = pista()
    p.poner(lluvia_cae(p.largo - .1)[:p.n], 0, .35, 0, .3, 0)
    escala = ['E5', 'F5', 'A5', 'B5', 'C6', 'E6', 'B4', 'A4']
    for k in range(int(p.largo * 4.5)):
        p.poner(gota_koto(escala[g.azar.integers(len(escala))]), al(0, p.largo), vol=al(.12, .3), pan=al(-.8, .8), eco=.45, humano=0)
    for c in range(10):  # kero kero: tres ranas que se contestan
        for q, f, pan in ((0, 420, -.6), (.5, 520, .6), (1.5, 470, -.2), (2, 420, -.6), (2.5, 560, .6), (3.5, 470, -.2)):
            p.tocar(ranita(f * al(.97, 1.03)), c * 4 + q, vol=.32, pan=pan, eco=.35)
    for c in (2, 7):
        p.tocar(trueno(7.), c * 4 + 1, vol=.55, pan=al(-.4, .4), eco=.5)
    sh = dict(aire_=.27, vibrato=.014, muraiki=.8, vol=.28, pan=.15, eco=.5, glisa=.12)
    frase(p, [(0, 3, 'B4', .9), (3, 1, 'C5', .85), (4, 3.5, 'B4', 1)], 0, **sh)
    frase(p, [(0, 1.5, 'E5', 1), (1.5, .5, 'F5', .85), (2, 2, 'E5', .9), (4, 3.5, 'B4', 1)], 12, **sh)
    frase(p, [(0, 2, 'A4', .85), (2, 2, 'F4', .9), (4, 3, 'E4', 1)], 24, **sh)
    for c in range(10):
        for k in range(8):
            if k % 2:
                p.tocar(madera(al(420, 440), .25), c * 4 + k * .5, vol=.13, pan=.4, eco=.3)
    capas['furia'] = p
    return capas, dict(sala=3.0, brillo=3800)


# ---- La Mantis
# Una mantis ninja, entre asesina callada y maestra con honor: aparece de la neblina con los ojos
# encendidos, acecha agachada y quieta, se mueve en círculo, amaga golpes (frena, brilla y recién pega),
# desvía y contesta, se inclina si le desvían el remate. En la segunda fase la arena se oscurece, se le
# ponen rojos los ojos y le salen dos hoces fantasma violetas.
# Casi todo es silencio. Lo que suena, suena de a poco y a veces se corta antes de terminar, como sus
# amagues. Re in (D Eb G A Bb).

def mantis():
    def pista(): return Pista(63, 9)
    capas = {}

    # fondo: la neblina. Aire que pasa, un shakuhachi muy lejos y armónicos de koto
    p = pista()
    niebla = g.aire(p.largo, lambda tt: 700 + 300 * np.sin(2 * np.pi * tt / p.largo * 3), 1.4, 1.)
    p.poner(niebla[:p.n] * (.4 + .6 * vuelta(p, p.largo / 3)), 0, .022, 0, .5, 0)
    p.poner(bordon(hz('D2'), p.largo, 2, 4, 300) * (.5 + .5 * vuelta(p, p.largo)), 0, .22, -.1, .4, 0)
    lejos = dict(aire_=.38, vibrato=.006, muraiki=.5, vol=.3, pan=-.25, eco=.7, glisa=.2)
    frase(p, [(0, 4, 'D4', .8), (4, 2.5, 'Eb4', .9), (6.5, 4, 'D4', .7)], 1, **lejos)
    frase(p, [(0, 3, 'A3', .8), (3, 1.5, 'Bb3', .85), (4.5, 5, 'A3', .7)], 21, **lejos)
    for c, n in ((0, 'A5'), (3, 'D6'), (6, 'Eb6')):
        p.tocar(campanita(n), c * 4 + 2.5, vol=.18, pan=.4, eco=.6)
    capas['fondo'] = p

    # pulso: la pelea. Pasos que se cortan, las tablas del teatro, biwa de a una nota, y el corazón
    p = pista()
    pasos = [(0, 0), (0, .5), (0, 1), (1, 2), (1, 2.5), (2, 0), (2, .5), (2, 1), (2, 1.5), (3, 3), (4, 0), (4, .5),
             (5, 1), (5, 1.5), (5, 2), (6, 3), (6, 3.5), (7, 0), (7, .5), (7, 1), (8, 2.5)]
    for c, q in pasos:
        p.tocar(paso_tatami(), c * 4 + q, vol=.32, pan=al(-.5, .5), eco=.35)
    for c in (0, 4):
        p.tocar(hyoshigi(), c * 4, vol=.3, pan=.2, eco=.6)
    biwa = [(1, 'D3', 1), (1.75, 'Eb3', .8),                       # amaga: dos notas y se corta
            (6, 'D3', 1), (6.75, 'Eb3', .8), (7.5, 'G3', .9), (8, 'A3', 1),   # ahora sí
            (13, 'Bb2', .9), (15.5, 'A2', .85),
            (18, 'D3', 1), (18.75, 'Eb3', .8),
            (22, 'D3+A3', 1), (25, 'G2', .9), (26, 'A2', .85), (27, 'Bb2', .9), (27.5, 'A2', .8),
            (30, 'D3', 1), (30.75, 'Eb3', .8), (31.5, 'G3', .9), (32, 'A3', 1), (34, 'Eb3', .9)]
    cuerdas(p, biwa, .45, -.2, dur=2.4, t60=2.0, brillo=3000, golpe=1., zumbido=.45, pos=.08)
    for c in range(9):
        p.tocar(parche(50, .9, 7, 1.3, .04, 400), c * 4, vol=.32, eco=.3)
        p.tocar(parche(50, .7, 8, 1.3, .04, 400), c * 4 + .35, vol=.2, eco=.3)
    sh = dict(aire_=.3, vibrato=.01, muraiki=.9, vol=.34, pan=.2, eco=.5, glisa=.06)
    frase(p, [(0, .75, 'Eb5', 1), (.75, .6, 'D5', .9)], 10, **sh)                         # amague
    frase(p, [(0, .75, 'Eb5', 1), (.75, 1.25, 'D5', .9), (2, 2.5, 'A4', 1)], 14, **sh)    # golpe
    frase(p, [(0, .75, 'Eb5', 1), (.75, .6, 'D5', .9)], 26, **sh)
    frase(p, [(0, .75, 'Eb5', 1), (.75, 1.25, 'D5', .9), (2, 1, 'Bb4', .9), (3, 2.5, 'A4', 1)], 29.5, **sh)
    capas['pulso'] = p

    # furia: oscuro, ojos rojos, hoces fantasma. Voces que aparecen al revés, dos soplos que se cruzan
    # como las dos hoces, el corazón al doble y un roce de cuerdas que no se resuelve
    p = pista()
    p.poner((bordon(hz('D1'), p.largo, 2, 3, 220) + bordon(hz('Eb1'), p.largo, 2, 3, 220) * .8)
            * (.5 + .5 * vuelta(p, p.largo / 3)), 0, .4, 0, .4, 0)
    for c in range(0, 9, 2):
        p.tocar(fantasma('D4', 3.4), c * 4, vol=.26, pan=-.35, eco=.6, humano=0)
        p.tocar(fantasma('A4', 3.0, .05), c * 4 + 1.5, vol=.2, pan=.35, eco=.6, humano=0)
    for c in range(9):
        d = 1.1
        p.poner(subida(d, 2400) * np.linspace(1, .3, int(SR * d)), p.en(c * 4 + 2) - d, vol=.3, pan=-.6, eco=.5, humano=0)
        p.poner(subida(d, 3000) * np.linspace(.3, 1, int(SR * d)), p.en(c * 4 + 3) - d, vol=.3, pan=.6, eco=.5, humano=0)
        p.tocar(cuenco(hz('A5'), 1.6) * cae(T(1.6), 3), c * 4 + 2, vol=.12, pan=-.6, eco=.5)
        p.tocar(cuenco(hz('Bb5'), 1.6) * cae(T(1.6), 3), c * 4 + 3, vol=.12, pan=.6, eco=.5)
        for q in (0, .35, .5, .85, 1, 1.35, 1.5, 1.85, 2, 2.35, 2.5, 2.85, 3, 3.35, 3.5, 3.85):
            if q % .5 == 0:
                p.tocar(parche(48, .6, 9, 1.3, .04, 400), c * 4 + q, vol=.2 if q % 1 else .3, eco=.3)
    for k in range(1, 9, 2):
        tremolo(p, ('D5', 'Eb5'), k * 4, k * 4 + 4, .125, .1, .45, 6500, .3)
    capas['furia'] = p
    return capas, dict(sala=3.4, brillo=3600)


# ---- Yamori, el Último Centinela
# Un gekko soldado que sigue de guardia porque nadie le avisó que la guerra terminó. Su puesto, de noche:
# la luna entra por la ventana redonda desde la que mira la puerta de la casa, el tablero de pasar lista
# tiene todas las tablitas dadas vuelta menos la suya, la armadura de un compañero está sentada vacía,
# las lanzas nadie las vino a buscar, y las noches las fue contando de a cinco hasta que se acabó la pared.
# Pelea con el farol de papel colgado de la cola. En la segunda fase se le caen el casco y la armadura, la
# cola pelea sola con el farol (la única luz) y él ataca desde la oscuridad, avisando con chasquidos.
# La música es una marcha para un ejército de uno. Va en cinco por compás, como contaba las noches (el
# quinto golpe es la raya que cruza), en la escala ritsu de la música de la corte (D E G A B): la flauta
# fue lleva el tema, el tambor grande marca el paso, la armadura suena con cada paso y la caracola de
# guerra llama. El órgano de boca (shō) es la luna. Ningún chasquido: los suyos avisan sus ataques.
# En la segunda fase la marcha se desarma (musica.gd: pulso_hasta = 2): el tambor pierde la cuenta, el
# kokyū (violín de tres cuerdas) llora el tema en hirajōshi (D E F A Bb), la caracola se queda sin aire
# y una nota fina que tiembla es la llama del farol.

def fue(notas, pulso):
    """flauta de caña travesera (ryūteki): aguda, casi sin vibrato, el golpe de aire al empezar"""
    x = soplo(notas, pulso, aire_=.17, vibrato=.0035, armonicos=(1, .34, .15, .07, .03), muraiki=.6, glisa=.022)
    return banda(x, 450, 9000)


def caracola(notas, fuerza=1.):
    """horagai, la caracola de guerra: labios que zumban, sube al empezar y cae cuando se acaba el aire.
    notas: (nota, segundos), seguidas y ligadas"""
    dur = sum(d for _, d in notas) + .25
    t = T(dur); f = np.zeros(len(t)); i = 0
    for nombre, d in notas:
        j = min(len(t), i + int(SR * d)); f[i:] = hz(nombre); i = j
    a = 1 - np.exp(-1 / (.05 * SR)); f = signal.lfilter([a], [1, a - 1], f, zi=[f[0] * (1 - a)])[0]
    f *= 1 - .08 * np.exp(-t / .07)                                       # entra de abajo
    f *= 1 - .16 * np.clip((t - (dur - .45)) / .45, 0, 1) ** 2            # se le acaba el aire
    f *= 1 + .004 * banda(ruido(dur), None, 6) * 12                      # el pulso de quien sopla
    fase = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(k * fase) / k ** .75 for k in range(1, 15))
    x = np.tanh(x * 1.6) * (1 + .22 * np.sin(2 * np.pi * 27 * t + .4 * np.sin(2 * np.pi * 3 * t)))
    x = banda(x, 130, 2600) + .5 * banda(x, 500, 1100)
    x += banda(ruido(dur), 300, 2200) * .05
    return unir_(x) * sube_baja(t, .1, .35, dur) * fuerza


def unir_(x): return x / (np.max(np.abs(x)) + 1e-9)


def en_vuelta(hacer, p, cruce=1.5):
    """un sonido tenido tan largo como la pista que se cierra sin salto: se hace un poco más largo y lo
    que sobra se funde con el principio. hacer(dur) devuelve el sonido"""
    x = hacer(p.largo + cruce); k = int(SR * cruce)
    y = x[:p.n].copy(); entra = np.linspace(0, 1, k)
    y[:k] = y[:k] * entra + x[p.n:p.n + k] * (1 - entra)
    return y


def sho(notas, dur, sube=2.5, baja=2.5):
    """el órgano de boca de la corte: un racimo de lengüetas que se enciende con el aliento y bate"""
    t = T(dur); x = np.zeros(len(t))
    for nombre in notas:
        f = hz(nombre)
        for k, v in ((1, 1), (2, .45), (3, .3), (4, .16), (5, .1), (6, .06)):
            for c in (-3.5, 3.5):
                x += v * np.sin(2 * np.pi * f * k * 2 ** (c / 1200) * t + al(0, 6.28))
    x *= 1 + .05 * np.sin(2 * np.pi * .23 * t)
    x += banda(ruido(dur), 1500, 6000) * .03 * len(notas)
    return x / len(notas) / 2 * sube_baja(t, sube, baja, dur) ** 1.6


def odaiko(fuerte=1., f=56):
    """el tambor grande de la marcha, con mazo blando: hondo y redondo, sin chasquido"""
    d = 1.7; t = T(d)
    x = parche(f * al(.98, 1.02), d, 3.2, 1.35, .05, 420) + banda(ruido(d), 35, 180) * cae(t, 12, .004) * .25
    return x * np.minimum(1, t / .004) * fuerte


def kozane(fuerte=1.):
    """las láminas de la armadura que suenan con cada paso: un roce de laca y cordón, no un golpe"""
    d = .3; t = T(d)
    x = granos(d * .6, 22, 1400, 4200, 380)[:len(t)]
    x = np.pad(x, (0, len(t) - len(x)))
    x += modos(d, [(930, .5, 26), (1480, .35, 32), (2210, .2, 40)]) * .3
    return banda(x, 700, 5000) * np.minimum(1, t / .025) * fuerte


def kokyu(notas, pulso):
    """el violín de tres cuerdas, con arco: nasal y quebrado, se desliza de nota a nota"""
    x = soplo(notas, pulso, aire_=.05, vibrato=.016, armonicos=(1, .8, .62, .5, .4, .3, .24, .17, .12, .08, .05),
              muraiki=.04, glisa=.16)
    return banda(x, 220, 4200)


def llama(nota, dur):
    """la llama del farol: una nota finita que tiembla y se achica, nunca quieta"""
    t = T(dur); f = hz(nota)
    tiembla = .55 + .45 * np.tanh(banda(ruido(dur), None, 7) * 40)
    x = (np.sin(2 * np.pi * f * t) + .25 * np.sin(2 * np.pi * 2 * f * t + 1)) * tiembla
    x += g.aire(dur, 900, 1.3, 1.) * .04 * tiembla
    return x * sube_baja(t, .05, .05, dur)


CENTINELA = [(0, 1, 'D5', 1), (1, .5, 'E5', .85), (1.5, .5, 'G5', .9), (2, 2, 'A5', 1), (4, .5, 'B5', .95), (4.5, .5, 'A5', .85),
             (5, 1.5, 'G5', .95), (6.5, .5, 'E5', .8), (7, 2, 'D5', 1), (9, 1, 'E5', .85),
             (10, 1, 'G5', .95), (11, 1, 'A5', .95), (12, .5, 'B5', .9), (12.5, .5, 'D6', 1), (13, 2, 'B5', .95),
             (15, .5, 'A5', .85), (15.5, .5, 'G5', .8), (16, 1, 'E5', .9), (17, 2.6, 'D5', 1)]


def gekko():
    def pista(): return Pista(96, 12, 5)
    C = 5
    capas = {}

    # fondo: el puesto de noche. La luna en el shō, el viento por los agujeros del papel, y lejos una
    # caracola que llama a una tropa que no está
    p = pista()
    for c, acorde in ((0, ('D5', 'E5', 'A5', 'B5')), (4, ('E5', 'G5', 'A5', 'B5')), (8, ('D5', 'G5', 'A5', 'E6'))):
        p.tocar(sho(acorde, 4 * C * p.pulso + 3.5, 3.5, 3.5), c * C - 1.5, vol=.22, pan=.2, eco=.55, humano=0)
    p.poner(en_vuelta(lambda d: bordon(hz('D2'), d, 2, 5, 260), p) * (.6 + .4 * vuelta(p, p.largo / 2)), 0, .3, -.1, .3, 0)
    viento = en_vuelta(lambda d: g.aire(d, lambda tt: 600 + 250 * np.sin(2 * np.pi * tt / p.largo * 2), 1.2, 1.), p)
    p.poner(viento * (.3 + .7 * vuelta(p, p.largo / 4)), 0, .018, -.3, .4, 0)
    p.tocar(caracola([('D3', 1.6), ('A3', 1.1), ('D3', 2.0)]), 7, vol=.3, pan=-.45, eco=.85)
    p.tocar(caracola([('A2', 1.4), ('D3', 2.2)]), 37, vol=.24, pan=.45, eco=.85)
    lejos = [(q * 2, d * 2, n, fu * .8) for q, d, n, fu in CENTINELA[:10]]
    p.tocar(fue(lejos, p.pulso), 22, vol=.13, pan=.3, eco=.75, humano=0)
    capas['fondo'] = p

    # pulso: la marcha. El tambor en cinco (el quinto, la raya que cruza), la armadura en cada paso, la
    # flauta con el tema y la chirimía (hichiriki) abajo. Después pasa lista: llama tres veces y no
    # contesta nadie. Contesta la caracola, que es él: presente
    p = pista()
    for c in range(12):
        lista = c in (8, 9, 10)
        golpes = ((0, .55), (4, .3)) if lista else ((0, 1), (2, .6), (3.5, .32), (4, .95))
        if c == 11:
            golpes = ((0, .55), (4, 1.1), (4.5, .7))
        for q, fu in golpes:
            p.tocar(odaiko(fu, 50 if q == 4 else 56), c * C + q, vol=.62, pan=0, eco=.35)
        if not lista and c != 11:
            for q, pan in ((1, -.4), (3, .4)):
                p.tocar(kozane(), c * C + q, vol=.22, pan=pan, eco=.25)
    for c in (0, 4):
        p.tocar(fue(CENTINELA, p.pulso), c * C, vol=.42, pan=-.15, eco=.4, humano=0)
    abajo = [(q, d, n[:-1] + str(int(n[-1]) - 1), fu) for q, d, n, fu in CENTINELA]
    p.tocar(banda(cana(abajo, p.pulso), 200, 3000), 4 * C + .03, vol=.16, pan=.25, eco=.35, humano=0)
    for q, notas in ((40, [(0, .5, 'A5', 1), (.5, 1.3, 'G5', .9)]),
                     (45, [(0, .5, 'B5', 1), (.5, 1.3, 'A5', .9)]),
                     (50, [(0, .5, 'D6', 1), (.5, .4, 'B5', .85), (.9, 1.5, 'A5', .9)])):
        p.tocar(fue(notas, p.pulso), q, vol=.4, pan=-.15, eco=.7, humano=0)
    p.tocar(caracola([('D3', .7), ('A3', 1.5)], 1.), 55.5, vol=.42, pan=.1, eco=.55)
    capas['pulso'] = p

    # furia: sin casco ni armadura. La marcha se desarma: el tambor pierde la cuenta (5, 5, 4, 6, 3, 7...),
    # el kokyū llora el tema, la caracola se queda sin aire, la luna se oscurece y la llama del farol tiembla
    p = pista()
    q = 0
    for k, largo in enumerate((5, 5, 4, 6, 5, 3, 7, 5, 4, 6, 5, 5)):
        p.tocar(odaiko(1.05, 52), q, vol=.62, eco=.4)
        for b in range(1, largo - 1):
            p.tocar(odaiko(.32, 60), q + b, vol=.62, eco=.3)
        p.tocar(odaiko(.6, 56), q + largo - 1, vol=.62, eco=.35)
        p.tocar(odaiko(.45, 56), q + largo - .5, vol=.62, eco=.35)
        q += largo
    k1 = [(0, 3, 'A4', .9), (3, 1, 'Bb4', .85), (4, 4, 'A4', 1), (8, 1.5, 'F4', .85), (9.5, .5, 'E4', .7), (10, 6, 'D4', 1)]
    k2 = [(0, 2, 'D5', .9), (2, 1, 'E5', .8), (3, 2, 'F5', 1), (5, 3, 'E5', .9), (8, 2, 'D5', .85), (10, 1, 'Bb4', .8), (11, 5, 'A4', 1)]
    k3 = [(0, 1, 'D5', .9), (1, .5, 'E5', .8), (1.5, .5, 'F5', .9), (2, 3, 'A5', 1), (5, 1.5, 'F5', .9), (6.5, .5, 'E5', .75), (7, 7, 'D5', 1)]
    for q, notas in ((0, k1), (20, k2), (40, k3)):
        p.tocar(kokyu(notas, p.pulso), q + .5, vol=.36, pan=-.2, eco=.5, humano=0)
    p.tocar(caracola([('D3', .6), ('A3', .35), ('G3', 1.1)], .9), 16, vol=.3, pan=.45, eco=.7)
    p.tocar(caracola([('A2', .5), ('D3', .4), ('C3', 1.2)], .9), 36, vol=.28, pan=-.45, eco=.7)
    p.poner(en_vuelta(lambda d: sho(('D5', 'Eb5', 'A5', 'Bb5'), d, .01, .01), p, 3.), 0, .14, .1, .5, 0)
    p.poner(en_vuelta(lambda d: llama('D6', d), p, 2.), 0, .07, .35, .45, 0)
    p.poner(en_vuelta(lambda d: bordon(hz('D1'), d, 2, 4, 180), p) * (.4 + .6 * vuelta(p, p.largo / 3)), 0, .4, 0, .3, 0)
    capas['furia'] = p
    return capas, dict(sala=2.6, brillo=4400)


# ---- Kiyohime, la serpiente
# La leyenda del templo Dōjō-ji: Kiyohime se enamora del monje Anchin, que le promete volver y huye. Ella lo
# persigue, cruza el río a nado y en el agua se vuelve serpiente. Él se esconde debajo de la campana del
# templo; ella se enrosca en la campana y la quema con el fuego de sus celos. En el teatro Nō (la obra
# Dōjōji) la bailarina se acerca a la campana en el ranbyōshi: un tambor de hombro solo, los gritos de los
# músicos y silencios larguísimos, un paso por vez; la campana cae sobre ella y sale demonio.
# Acá es una pitón blanca, orgullosa, enroscada en la campana de cobre (la pantalla caída de su lámpara),
# con la máscara de teatro colgada al costado: la mujer que fue. Muerde con desprecio, cuida su tesoro, y
# antes de atacar se queda quieta.
# La nota de la campana de verdad (el campanazo que avisa, sol: unos 98 Hz) es la tónica de todo. La
# música da vueltas alrededor de ese sol como ella alrededor de la campana y nunca se posa: las frases del
# nōkan terminan siempre en la bemol, medio tono arriba. La que la toca es ella, con el campanazo. En la
# segunda fase la flauta por fin cae en el sol: la quemó. Escala in (miyako-bushi): G Ab C D Eb.
# Ningún golpe de campana en la música (el suyo avisa), nada de siseos largos (sisea para atacar), nada
# grave y seco como la mordida, y ningún crujido de granos (las escamas): el fuego es un rugido hondo.

def nokan(notas, pulso):
    """la flauta del Nō: chillona, con mucho aire, entra desde abajo y la garganta (nodo) la ensucia"""
    x = soplo(notas, pulso, aire_=.3, vibrato=.005, armonicos=(1, .55, .42, .3, .2, .14, .09), muraiki=1.1, glisa=.1)
    return banda(np.tanh(x * 1.3), 480, 9000)


def hishigi(dur=1.3):
    """el chillido más agudo del nōkan, el que corta todo"""
    t = T(dur)
    f = 2350 * (1 - .07 * np.exp(-t / .05)) * (1 - .025 * np.clip((t - dur * .6) / (dur * .4), 0, 1))
    f = f * (1 + .006 * np.sin(2 * np.pi * 6.3 * t))
    fase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(fase) + .18 * np.sin(2 * fase + 1)
    x += banda(ruido(dur), 1800, 7000) * .22
    return np.tanh(x * 1.4) * sube_baja(t, .025, .35, dur)


def kakegoe(tipo, fuerza=1.):
    """los gritos de los que tocan los tambores del Nō: "yooo" largo, "ho" corto, "iya" que sube"""
    if tipo == 'yo':
        d = al(1.5, 2.0); fr = curva_(d, (0, 135), (.12, 172), (.65, 186), (.88, 192), (1, 158)); sube = .14
    elif tipo == 'ho':
        d = al(.5, .62); fr = curva_(d, (0, 195), (.2, 212), (1, 168)); sube = .03
    else:
        d = al(.8, .95); fr = curva_(d, (0, 165), (.3, 262), (.8, 276), (1, 225)); sube = .05
    t = T(d)
    fr = fr * al(.96, 1.04) * (1 + .014 * np.sin(2 * np.pi * 5.6 * t) * np.clip(t / d * 2 - .6, 0, 1))
    boca = [(440, 90, 1), (790, 110, .5), (2550, 190, .16), (265, 60, .55)]   # una o nasal y apretada
    x = g.garganta(d, fr, boca, .05, .07)
    return unir_(banda(x, 110, 5000)) * sube_baja(t, sube, .18, d) * fuerza


def curva_(dur, *puntos):
    p = np.array(puntos); return np.interp(np.linspace(0, 1, int(SR * dur)), p[:, 0], p[:, 1])


def kotsuzumi(golpe, fuerte=1.):
    """el tambor de hombro: "pon" abierto y que canta, "pu" suave, "ta" seco con la cuerda apretada"""
    if golpe == 'pon':
        x = parche(al(345, 362), 1.1, 4.5, 1.16, .22, 2800)
    elif golpe == 'pu':
        x = parche(al(330, 345), .7, 7, 1.08, .05, 1500) * .5
    else:
        x = parche(al(500, 540), .3, 22, 1.05, .45, 4000) * .8
    return x * fuerte


def taiko_no(golpe, fuerte=1.):
    """el tambor chato del Nō, con palillos: "ten" que suena, "tsu" apagado"""
    d = .45 if golpe == 'ten' else .2
    x = parche(al(228, 240), d, 13 if golpe == 'ten' else 34, 1.08, .55, 3800)
    x[:int(SR * .06)] += modos(.06, [(2600, 1, 120), (3900, .4, 160)]) * .25
    return x * fuerte * (1 if golpe == 'ten' else .55)


def campana_canta(f, dur, sag=None):
    """la campana que zumba sola, sin que nadie le pegue: sus parciales tenidos, que baten de a pares.
    sag: cuánto le baja el tono en cada momento (se derrite)"""
    t = T(dur); x = np.zeros(len(t)); k = 1 - (sag if sag is not None else 0)
    for r, v in ((1, 1), (2.0, .55), (2.76, .38), (4.07, .2), (5.4, .13), (8.9, .05)):
        for b, w in ((1, 1), (1.0035, .75)):
            fase = 2 * np.pi * np.cumsum(f * r * b * k * np.ones(len(t))) / SR
            x += v * w * np.sin(fase + al(0, 6.28))
    return x / 4


def fuego(dur):
    """el fuego de los celos: un rugido hondo que se hincha, sin chasquidos"""
    x = banda(ruido(dur), 45, 520, 4) + banda(ruido(dur), 300, 1300) * .25
    tiembla = .55 + .45 * np.tanh(banda(ruido(dur), None, 3) * 30)
    return x * tiembla


AMOR = [(0, 'G4', .9), (1, 'Ab4', .8), (2, 'C5', .9), (3, 'D5', 1), (5, 'Eb5', .85), (5.5, 'D5', .7), (6, 'C5', .8),
        (7, 'D5', .95), (9, 'G5', .85), (10, 'Eb5', .8), (11, 'D5', .9), (12, 'C5', .8), (12.5, 'Ab4', .7), (13, 'C5', .8),
        (14, 'D5', 1)]
# las vueltas del nōkan: arriba en la bemol, abajo en mi bemol y re, y otra vez la bemol. Nunca sol
VUELTAS = [[(0, 1.5, 'Ab5', .9), (1.5, .5, 'C6', .85), (2, 2, 'Ab5', 1), (4, 1, 'Eb5', .85), (5, 1.5, 'D5', .9),
            (6.5, .5, 'Eb5', .8), (7, 3, 'Ab5', 1)],
           [(0, 1, 'D5', .85), (1, 1, 'Eb5', .9), (2, 2, 'Ab5', 1), (4, .5, 'C6', .9), (4.5, 1.5, 'Eb6', 1),
            (6, 1, 'D6', .85), (7, 3, 'Ab5', .95)],
           [(0, 2, 'Eb5', .9), (2, 1, 'D5', .85), (3, 1, 'C5', .8), (4, 1, 'D5', .85), (5, 1, 'Eb5', .9), (6, 4, 'Ab5', 1)]]


def serpiente():
    capas = {}

    # fondo: la casa de noche y la campana que zumba sola, como si respirara. Un bordón hondo en sol, y
    # lejos, en el koto, la canción de cuando estaba enamorada: termina siempre en re, esperando a uno
    # que no vuelve
    p = Pista(60, 12)
    respira = vuelta(p, p.largo / 6)
    p.poner(en_vuelta(lambda d: campana_canta(hz('G2'), d), p, 3.) * (.35 + .65 * respira), 0, .2, .1, .55, 0)
    p.poner(en_vuelta(lambda d: bordon(hz('G1'), d, 2, 4, 220), p) * (.6 + .4 * vuelta(p, p.largo / 2)), 0, .18, 0, .3, 0)
    koto = dict(dur=2.6, t60=1.9, brillo=5200, golpe=.35, pos=.24)
    cuerdas(p, [(4 + q, n, fu) for q, n, fu in AMOR], .4, -.3, **koto)
    cuerdas(p, [(28 + q, n[:-1] + str(int(n[-1]) - 1), fu * .9) for q, n, fu in AMOR], .4, .3, **koto)
    for q, n in ((21, 'D6'), (45, 'G5')):
        p.tocar(campanita(n, 3.), q, vol=.12, pan=.45, eco=.6)
    capas['fondo'] = p

    # pulso: el ranbyōshi. El tambor de hombro solo, los gritos y silencios largos, como la bailarina que
    # se acerca a la campana: ella quieta antes de atacar. El nōkan da vueltas alrededor del sol y se
    # queda en la bemol, medio tono arriba, sin posarse
    p = Pista(60, 12)
    ciclos = [((0, 'yo'), (2.6, 'pon'), (4.4, 'ho'), (4.9, 'ta'), (5.6, 'pu')),
              ((0, 'yo'), (2.2, 'pon'), (3.6, 'pon', .55), (5.5, 'iya'), (6.1, 'ta')),
              ((0, 'yo'), (2.8, 'pon'), (4.5, 'ho'), (5, 'ta'), (5.5, 'pon', .7)),
              ((0, 'yo'), (2.3, 'pon'), (4, 'ho'), (4.4, 'pu'), (4.8, 'ta')),
              ((0, 'yo'), (2.5, 'pon'), (4, 'pu'), (5.4, 'iya'), (5.9, 'ta')),
              ((0, 'yo'), (2.2, 'pon'), (3.8, 'ho'), (4.3, 'ta'), (5, 'pon', .8), (6.2, 'pu'))]
    for k, ciclo in enumerate(ciclos):
        for cosa in ciclo:
            q, que = cosa[0], cosa[1]; fu = cosa[2] if len(cosa) > 2 else 1.
            if que in ('yo', 'ho', 'iya'):
                p.tocar(kakegoe(que, fu), k * 8 + q, vol=.34, pan=-.3 if k % 2 else -.15, eco=.5, humano=.04)
            else:
                p.tocar(kotsuzumi(que, fu), k * 8 + q, vol=.5, pan=.2, eco=.45, humano=.01)
    for q, notas in ((6.5, VUELTAS[0]), (22.5, VUELTAS[1]), (38.5, VUELTAS[2])):
        p.tocar(nokan(notas, p.pulso * .85), q, vol=.3, pan=-.1, eco=.55, humano=0)
    p.tocar(hishigi(1.4), 30.6, vol=.16, pan=-.1, eco=.6, humano=0)
    capas['pulso'] = p

    # furia: la campana cayó y sale el demonio. El baile rápido (kyū-no-mai): entra el tambor de palillos,
    # los gritos se apuran, la flauta chilla y ahora sí cae en el sol. El fuego ruge abajo, la campana
    # se derrite (le baja el tono y vuelve) y un bordón de sol con la bemol encima, que no se resuelve
    p = Pista(180, 36)       # tres pulsos por segundo: dura lo mismo que las otras capas
    for c in range(36):
        b = c * 4
        patron = (((0, 'ten', 1), (1.5, 'tsu', .8), (2, 'ten', .9), (3, 'ten', .8), (3.5, 'ten', .7)) if c % 4 != 3 else
                  ((0, 'ten', 1), (1, 'ten', .8), (2, 'ten', .9), (2.5, 'ten', .8), (3, 'ten', 1), (3.5, 'ten', .9)))
        for q, que, fu in patron:
            p.tocar(taiko_no(que, fu), b + q, vol=.42, pan=.25, eco=.35, humano=.004)
        for q, que in ((1, 'pon'), (2.5, 'ta')) if c % 2 else ((1, 'pon'), (3, 'pon')):
            p.tocar(kotsuzumi(que, .85), b + q, vol=.36, pan=-.25, eco=.4, humano=.004)
        if c % 2 == 0:
            que = 'iya' if c % 8 == 6 else ('yo' if c % 8 == 0 else 'ho')
            p.tocar(kakegoe(que, .9), b - (1.2 if que == 'yo' else .3), vol=.3, pan=-.35, eco=.45, humano=.02)
    vuelve = [(0, 1, 'Ab5', 1), (1, 1, 'Eb5', .85), (2, 1, 'D5', .85), (3, 1, 'Eb5', .9), (4, 2, 'Ab5', 1), (6, 4, 'G5', 1)]
    alto = [(0, 1, 'D6', .9), (1, 1, 'Eb6', .95), (2, 2, 'Ab6', 1), (4, 1, 'Eb6', .9), (5, 1, 'D6', .85), (6, 1, 'C6', .85),
            (7, 1, 'Ab5', .9), (8, 6, 'G5', 1)]
    for q, notas in ((0, vuelve), (16, alto), (48, vuelve), (64, VUELTAS[0][:4] + [(4, 4, 'G5', 1)]), (80, alto),
                     (112, vuelve), (128, alto)):
        p.tocar(nokan(notas, p.pulso * 1.5), q, vol=.3, pan=-.05, eco=.5, humano=0)
    for q in (44, 100, 140):
        p.tocar(hishigi(1.2), q, vol=.17, pan=-.05, eco=.55, humano=0)
    p.poner(en_vuelta(lambda d: fuego(d), p, 2.) * (.55 + .45 * vuelta(p, p.largo / 4)), 0, .5, 0, .35, 0)
    derrite = np.tile(.035 * vuelta(p, p.largo / 2), 2)
    p.poner(en_vuelta(lambda d: campana_canta(hz('G2'), d, derrite[:int(SR * d)]), p, 2.) * (.5 + .5 * vuelta(p, p.largo / 3, .25)),
            0, .22, .15, .5, 0)
    p.poner(en_vuelta(lambda d: bordon(hz('G1'), d, 2, 4, 240) + bordon(hz('Ab1'), d, 2, 4, 240) * .7, p)
            * (.5 + .5 * vuelta(p, p.largo / 3)), 0, .32, 0, .35, 0)
    capas['furia'] = p
    return capas, dict(sala=2.8, brillo=4200)


TEMAS = {'escorpion': escorpion, 'sapo': sapo, 'mantis': mantis, 'gekko': gekko, 'serpiente': serpiente}
## Qué tan fuerte queda todo junto (de 0 a 1): el volumen en el juego se ajusta en musica.gd.
NIVEL = .8
## Cuánto más fuerte que el fondo se oye cada capa, en decibeles (medido como se oye, no por el pico).
ENCIMA = {'fondo': 0., 'pulso': 1.5, 'furia': 0., 'tercera': -1.}


def fuerza(x):
    """qué tan fuerte se oye: casi lo más fuerte de a ratos de 0,4 segundos, sin contar los graves"""
    m = signal.sosfilt(signal.butter(2, 60, 'high', fs=SR, output='sos'), x.mean(0))
    v = int(SR * .4); k = len(m) // v
    return 20 * np.log10(np.percentile(np.sqrt((m[:k * v].reshape(k, v) ** 2).mean(1)), 90) + 1e-9)


def ogg(ruta, x):
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, 'x.wav')
        with wave.open(w, 'wb') as f:
            f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR)
            f.writeframes((np.clip(x.T, -1, 1) * 32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', w, '-c:a', 'libvorbis', '-q:a', '4', ruta], check=True)


if __name__ == '__main__':
    aca = os.path.dirname(os.path.abspath(__file__))
    os.makedirs(os.path.join(aca, 'musica'), exist_ok=True)
    for jefe in sys.argv[1:] or TEMAS:
        g.azar = np.random.default_rng(zlib.crc32(jefe.encode()))
        capas, eco = TEMAS[jefe]()
        sonando = {nombre: p.sonar(**eco) for nombre, p in capas.items()}
        base = fuerza(sonando['fondo'])
        sonando = {nombre: x * 10 ** ((base + ENCIMA[nombre] - fuerza(x)) / 20) for nombre, x in sonando.items()}
        todo = sum(sonando.values())
        cuanto = NIVEL / np.max(np.abs(todo))
        for nombre, x in sonando.items():
            ogg(os.path.join(aca, 'musica', f'{jefe}_{nombre}.ogg'), x * cuanto)
            rms = np.sqrt(np.mean((x * cuanto) ** 2))
            print(f'{jefe}_{nombre}: {x.shape[1] / SR:.1f} s, {20 * np.log10(rms + 1e-9):.1f} dB rms')
