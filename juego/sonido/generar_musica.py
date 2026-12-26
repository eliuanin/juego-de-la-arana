"""Genera la música de los jefes, desde cero, como generar.py los sonidos (no usa grabaciones de nadie).
Uso: python generar_musica.py [escorpion sapo mantis]   (desde juego/sonido; necesita numpy, scipy y ffmpeg)

Cada jefe tiene un tema hecho de capas que duran lo mismo y se repiten sin corte (el eco del final ya
está sumado al principio). musica.gd las hace sonar todas juntas, siempre en el mismo punto, y sube o
baja cada una según cómo va la pelea:
  fondo    desde que se entra al terrario
  pulso    cuando el jefe termina de presentarse y empieza la pelea
  furia    en la segunda fase
  tercera  en la tercera fase (solo el escorpión tiene)
Los tambores de la música son de otro tono y otro color que los que avisan un ataque (el tambor del
sapo, las pinzas del escorpión, las hoces de la mantis), para que no se confundan con ellos.
Se guardan en musica/<jefe>_<capa>.ogg."""
import os, sys, subprocess, tempfile, wave, zlib
import numpy as np
from scipy import signal
import generar as g
from generar import SR, T, banda, cae, modos, granos, garganta, tono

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


# ---- El Viejo Rey de la Arena: desierto, Re hijaz (D Eb F# G A Bb C), darbuka y oud, ney en la segunda fase

def escorpion():
    def pista(): return Pista(90, 12)
    capas = {}

    p = pista(); t = p.t()
    abre = vuelta(p, p.largo / 3)
    for f, pan in ((hz('D2'), -.25), (hz('A2'), .25), (hz('D3'), 0)):
        p.poner(bordon(f, p.largo, 3, 8, 650, abre) * (.75 + .25 * abre) * (.6 if f > 120 else 1), 0, .55, pan, .3, 0)
    for c in range(0, 12, 2):
        p.tocar(parche(58, 2.0, 5.5, 1.8, .2, 900), c * 4, vol=.9, eco=.45)
    # un lamento frotado, como un rabab: se tensa medio tono y vuelve
    frase(p, [(0, 2, 'Eb3', .8), (2, 3.5, 'D3', 1)], 4 * 4 + 1, aire_=.06, armonicos=[1 / i for i in range(1, 12)], vibrato=.01, vol=.32, pan=-.35, eco=.5)
    frase(p, [(0, 1.5, 'A3', .7), (1.5, 1.5, 'Bb3', 1), (3, 3, 'A3', .8)], 10 * 4 + 1, aire_=.06, armonicos=[1 / i for i in range(1, 12)], vibrato=.01, vol=.3, pan=.35, eco=.5)
    capas['fondo'] = p

    p = pista()
    for c in range(12):  # maqsum: DUM tek . tek DUM . tek .
        b = c * 4
        for pulso in (0, 2):
            p.tocar(parche(96, .6, 11, 1.3, .3, 2200), b + pulso, vol=.62, pan=-.05, eco=.2)
        for pulso, fu in ((.5, 1), (1.5, .85), (3, 1), (2.5, .35), (3.5, .4)):
            p.tocar(tek(al(690, 740)), b + pulso, vol=.28 * fu, pan=.25, eco=.2)
    A = [(0, 'D3', 1), (1, 'Eb3', .8), (1.5, 'F#3', .7), (2, 'G3', .9), (2.5, 'F#3', .6), (3, 'Eb3', .8), (3.5, 'D3', .7),
         (4, 'D3', 1), (5, 'C3', .8), (5.5, 'D3', .6), (6, 'Eb3', .9), (7, 'D3', .8)]
    B = [(0, 'A3', 1), (1, 'Bb3', .9), (1.5, 'A3', .7), (2, 'G3', .8), (2.5, 'F#3', .7), (3, 'G3', .8), (3.5, 'A3', .7),
         (4, 'G3', 1), (5, 'F#3', .8), (5.5, 'Eb3', .7), (6, 'F#3', .8), (6.5, 'Eb3', .7), (7, 'D3', .9)]
    for c, frase_ in ((0, A), (2, A), (4, A), (6, A), (8, B), (10, A)):
        cuerdas(p, [(c * 4 + q, n, fu) for q, n, fu in frase_], .42, -.3, dur=1.2, t60=.9, brillo=4500, golpe=.6, zumbido=.15, pos=.15)
    for c in range(12):
        raiz = 'A1' if c in (8, 9) else 'D2'
        cuerdas(p, [(c * 4, raiz, 1), (c * 4 + 1.5, raiz, .7)], .5, 0, dur=1.4, t60=1.0, brillo=1400, golpe=.3)
    capas['pulso'] = p

    p = pista()
    ney = dict(aire_=.22, vibrato=.009, muraiki=.35, vol=.42, pan=.2, eco=.45)
    frase(p, [(0, 3, 'A4', .9), (3, 1, 'Bb4', .8), (4, 3.5, 'A4', 1)], 0, **ney)
    frase(p, [(0, 1.5, 'G4', .8), (1.5, .5, 'F#4', .7), (2, 2, 'G4', .9), (4, 3.5, 'A4', 1)], 8, **ney)
    frase(p, [(0, 2, 'D5', 1), (2, 1, 'C5', .85), (3, 1, 'Bb4', .85), (4, 3.5, 'A4', 1)], 16, **ney)
    frase(p, [(0, 1, 'G4', .8), (1, 1, 'F#4', .8), (2, 2, 'Eb4', .9), (4, 3.5, 'D4', 1)], 24, **ney)
    frase(p, [(0, 2, 'F#4', .8), (2, 2, 'G4', .85), (4, 3, 'A4', 1), (7, 1, 'Bb4', .9)], 32, **ney)
    frase(p, [(0, 2, 'C5', 1), (2, 1, 'Bb4', .85), (3, 1, 'A4', .85), (4, 2.5, 'G4', .9)], 40, **ney)
    for c in range(1, 12, 2):  # redoble al final de cada dos compases
        for k in range(4):
            p.tocar(tek(al(700, 760)), c * 4 + 3 + k * .25, vol=.12 + .06 * k, pan=.3, eco=.25)
    for c in range(12):  # sonajas del riq a contratiempo
        for pulso in (1, 3):
            p.tocar(granos(.12, 30, 4500, 11000, 500), c * 4 + pulso, vol=.18, pan=al(-.5, .5), eco=.3)
    for c in range(0, 12, 4):  # cuerno grave que se hincha
        x = bordon(hz('D2'), 5.5, 4, 10, 500, curva_(5.5, (0, 0), (.4, 1), (1, .2)))
        p.tocar(x * sube_baja(T(5.5), 1.8, 2.5, 5.5), c * 4, vol=.38, eco=.5)
    capas['furia'] = p

    p = pista()
    for c in range(12):
        p.tocar(golpe_grave(), c * 4, vol=.55, eco=.5)
        if c % 2:
            p.tocar(golpe_grave(50, 1.5), c * 4 + 2.5, vol=.4, eco=.5)
    pares = [('D5', 'Eb5'), ('F#5', 'G5'), ('A5', 'Bb5'), ('G5', 'F#5'), ('Eb5', 'D5'), ('D5', 'Eb5')]
    for k, par in enumerate(pares):
        tremolo(p, par, k * 8, k * 8 + 8, .25, .3, .45, 6500, .4)
    x = cascabel(p.largo - .1, int(p.largo * 120))
    x = x[:p.n] * (.3 + .7 * vuelta(p, p.largo / 12))[:len(x)]
    p.poner(x, 0, .26, -.45, .4, 0)
    p.poner(cascabel(p.largo - .1, int(p.largo * 90))[:p.n] * (.3 + .7 * vuelta(p, p.largo / 12, .5))[:len(x)], 0, .22, .45, .4, 0)
    capas['tercera'] = p
    return capas, dict(sala=2.4, brillo=4500)


def curva_(dur, *puntos):
    p = np.array(puntos); return np.interp(np.linspace(0, 1, int(SR * dur)), p[:, 0], p[:, 1])


# ---- El sapo del tambor: templo, Mi in (E F A B C), shamisen pesado y pez de madera; en la lluvia, shakuhachi

def sapo():
    def pista(): return Pista(84, 12)
    capas = {}

    p = pista()
    uno = vuelta(p, p.largo, 0.); dos = 1 - uno  # dos acordes de caña que se van pasando
    for f, peso, pan in (('E3', uno, -.3), ('B3', uno, .3), ('E4', np.ones(p.n) * .7, 0), ('F3', dos, -.2), ('C4', dos, .25)):
        tenida = bordon(hz(f), p.largo, 3, 6, 1100, .3 + .4 * vuelta(p, p.largo / 3))
        p.poner(tenida * peso * (.7 + .3 * vuelta(p, p.largo / 6)), 0, .3, pan, .45, 0)
    for c in (0, 6):
        p.tocar(campana(hz('E2'), 8, .5), c * 4, vol=.55, pan=-.15 if c else .15, eco=.6)
    capas['fondo'] = p

    p = pista()
    A = [(0, 'E2', 1), (.75, 'E2', .45), (1.5, 'B2', .8), (2, 'C3', .9), (3, 'B2', .8), (3.5, 'A2', .7)]
    B = [(0, 'E2', 1), (.75, 'E2', .45), (1.5, 'F2', .9), (2, 'E2', .8), (3, 'B1', 1), (3.5, 'C2', .6)]
    for c in range(12):
        cuerdas(p, [(c * 4 + q, n, fu) for q, n, fu in (A if c % 2 == 0 else B)], .5, -.1, dur=1.0, t60=.7, brillo=3400, golpe=1., zumbido=.35, pos=.1)
        for pulso in (1, 3):
            p.tocar(madera(al(320, 340)), c * 4 + pulso, vol=.32, pan=-.35, eco=.35)
        if c % 4 == 3:
            p.tocar(madera(330), c * 4 + 3.5, vol=.2, pan=-.35, eco=.35)
            cuerdas(p, [(c * 4 + 2, 'A4', .8), (c * 4 + 2.5, 'B4', .8), (c * 4 + 3, 'C5', .9), (c * 4 + 3.5, 'E5', 1)],
                    .28, .4, dur=1.6, t60=1.6, brillo=6000, golpe=.4)
    capas['pulso'] = p

    p = pista()
    sh = dict(aire_=.27, vibrato=.012, muraiki=.7, vol=.4, pan=.15, eco=.45, glisa=.09)
    frase(p, [(0, 3, 'B4', .9), (3, 1, 'C5', .8), (4, 3.5, 'B4', 1)], 0, **sh)
    frase(p, [(0, 2, 'A4', .85), (2, 2, 'F4', .9), (4, 3.5, 'E4', 1)], 8, **sh)
    frase(p, [(0, 1.5, 'E5', 1), (1.5, .5, 'D5', .8), (2, 2, 'C5', .9), (4, 3.5, 'B4', 1)], 16, **sh)
    frase(p, [(0, 2, 'A4', .85), (2, 1, 'B4', .8), (3, 1, 'C5', .85), (4, 3.5, 'B4', 1)], 24, **sh)
    frase(p, [(0, 2, 'F5', 1), (2, 2, 'E5', .95), (4, 3.5, 'C5', 1)], 32, **sh)
    frase(p, [(0, 2, 'B4', .9), (2, 2, 'A4', .85), (4, 2.5, 'F4', .9), (6.5, 1, 'E4', .8)], 40, **sh)
    for c in range(12):
        for k in range(8):
            if k % 2:
                p.tocar(madera(al(430, 450), .25), c * 4 + k * .5, vol=.16, pan=.4, eco=.3)
        if c % 2 == 0:
            p.tocar(kane(al(860, 900)), c * 4 + 2, vol=.13, pan=-.45, eco=.5)
    for k, par in enumerate((('B4', 'C5'), ('E5', 'F5'))):
        tremolo(p, par, 32 + k * 8, 40 + k * 8, .25, .14, -.4, 6000, .5)
    capas['furia'] = p
    return capas, dict(sala=3.0, brillo=4000)


# ---- La Mantis: la última, Re in (D Eb G A Bb), solemne y con silencios; biwa, coro y cuenco, shakuhachi al final

def mantis():
    def pista(): return Pista(66, 10)
    capas = {}

    p = pista()
    hincha = vuelta(p, p.largo / 2)
    p.poner(coro(hz('D2'), p.largo, 'o', 4) * (.65 + .35 * hincha), 0, .55, -.15, .5, 0)
    p.poner(coro(hz('A2'), p.largo, 'u', 3) * (.4 + .6 * vuelta(p, p.largo / 2, .5)), 0, .32, .2, .5, 0)
    p.poner(np.sin(2 * np.pi * hz('D1') * p.t()) * (.5 + .5 * hincha), 0, .16, 0, 0, 0)
    for c, pan in ((0, -.4), (5, .4)):
        p.tocar(cuenco(hz('A4') * .99, 9), c * 4 + 2, vol=.28, pan=pan, eco=.6)
    capas['fondo'] = p

    p = pista()
    biwa = [(0, 'D3', 1), (1.5, 'Eb3', .8), (2, 'D3', .9), (4, 'G2', 1), (6, 'A2', .8), (6.5, 'Bb2', .9),
            (8, 'D3+A3', 1), (13, 'Eb3', .85), (13.5, 'D3', .8), (15, 'A2', .9),
            (16, 'D3', 1), (17.5, 'Eb3', .8), (18, 'G3', .9), (20, 'A3', 1), (21, 'Bb3', .9), (22, 'A3', .85), (23.5, 'G3', .8),
            (24, 'D3+A3+D4', 1), (28, 'Eb3', .85), (29, 'D3', .8), (30, 'C3', .8), (31, 'A2', .9),
            (32, 'D3', 1), (33.5, 'Eb3', .8), (34, 'D3', .9), (36, 'G2', 1), (37, 'A2', .85), (38, 'D3', .9), (39.5, 'Eb3', .8)]
    cuerdas(p, biwa, .5, -.2, dur=2.6, t60=2.2, brillo=3000, golpe=1., zumbido=.45, pos=.08)
    for c in range(10):
        p.tocar(parche(50, 1.0, 7, 1.3, .05, 500), c * 4, vol=.36, eco=.3)
        p.tocar(parche(50, .8, 8, 1.3, .05, 500), c * 4 + .4, vol=.24, eco=.3)
        t_ = T(.5)  # kotsuzumi: "pon" que sube apenas y "ta" seco
        pon = tono(260 * (1 + .25 * (1 - np.exp(-t_ * 9)))) * cae(t_, 9, .001) + banda(ruido(.5), 800, 4000) * cae(t_, 90, .0004) * .3
        p.tocar(pon, c * 4 + 2.5, vol=.26, pan=.35, eco=.45)
        if c % 2:
            p.tocar(tek(1100, 5000), c * 4 + 1, vol=.2, pan=.35, eco=.45)
    capas['pulso'] = p

    p = pista()
    sh = dict(aire_=.26, vibrato=.012, muraiki=.8, vol=.42, pan=.18, eco=.45, glisa=.08)
    frase(p, [(0, 2, 'D5', 1), (2, 1, 'Eb5', .9), (3, 1, 'D5', .85), (4, 3.5, 'A4', 1)], 0, **sh)
    frase(p, [(0, 1, 'Bb4', .85), (1, 1, 'A4', .8), (2, 2, 'G4', .9), (4, 3.5, 'A4', 1)], 8, **sh)
    frase(p, [(0, 1, 'D5', .9), (1, 1, 'G5', 1), (2, 2, 'Eb5', .95), (4, 3.5, 'D5', 1)], 16, **sh)
    frase(p, [(0, 2, 'Bb4', .9), (2, 2, 'A4', .85), (4, 1, 'G4', .8), (5, 1, 'Eb4', .85), (6, 1.5, 'D4', 1)], 24, **sh)
    frase(p, [(0, 2, 'A4', .9), (2, 1, 'Bb4', .85), (3, 1, 'A4', .8), (4, 3, 'G4', .95), (7, 1, 'A4', .85)], 32, **sh)
    p.poner(coro(hz('D4'), p.largo, 'a', 3, .006) * (.3 + .7 * vuelta(p, p.largo)), 0, .2, -.3, .6, 0)
    p.poner(coro(hz('A4'), p.largo, 'a', 3, .006) * (.3 + .7 * vuelta(p, p.largo, .5)), 0, .14, .3, .6, 0)
    for k in range(2, 10, 2):
        tremolo(p, ('D5', 'A5'), k * 4, k * 4 + 4, .125, .1, -.45, 6500, .35)
    for c in range(10):
        for pulso in (1, 1.4, 2, 2.4, 3, 3.4):
            p.tocar(parche(52, .7, 9, 1.3, .05, 500), c * 4 + pulso, vol=.14 if pulso % 1 else .2, eco=.3)
    capas['furia'] = p
    return capas, dict(sala=3.4, brillo=3800)


TEMAS = {'escorpion': escorpion, 'sapo': sapo, 'mantis': mantis}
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
