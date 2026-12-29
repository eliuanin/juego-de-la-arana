"""Genera todos los sonidos del juego, desde cero (no usa grabaciones de nadie).
Uso: python generar.py [familia ...]   (desde juego/sonido; necesita numpy y scipy)

Cada función con @sonido(carpeta, cuántas) devuelve la onda de UNA variación; se guardan como
carpeta/nombre_1.wav, nombre_2.wav... Sonidos.tocar("nombre") elige una distinta cada vez.
"nivel" es la fuerza relativa del archivo; el volumen final se ajusta en sonidos.gd."""
import os, sys, wave, zlib
import numpy as np
from scipy import signal

SR = 44100
azar = np.random.default_rng(1)
FAMILIAS = {}


def sonido(carpeta, cuantas=1, nivel=0.8, repite=False):
    def anotar(f):
        FAMILIAS[f.__name__] = (f, carpeta, cuantas, nivel, repite)
        return f
    return anotar


# ---- herramientas

def T(dur): return np.arange(int(SR * dur)) / SR
def al(a, b): return azar.uniform(a, b)
def ruido(dur): return azar.standard_normal(int(SR * dur))
def cae(t, k, sube=.002): return np.minimum(t / sube, 1) * np.exp(-np.maximum(t - sube, 0) * k)
def lomo(t, centro, ancho): return np.exp(-((t - centro) / ancho) ** 2)
def unir(x): return x / (np.max(np.abs(x)) + 1e-9)
def duro(x, g=2.): return np.tanh(unir(x) * g) / np.tanh(g)


def banda(x, bajo=None, alto=None, orden=2):
    if bajo: x = signal.sosfilt(signal.butter(orden, bajo, 'high', fs=SR, output='sos'), x)
    if alto: x = signal.sosfilt(signal.butter(orden, alto, 'low', fs=SR, output='sos'), x)
    return x


def sumar(*partes):
    """partes: (onda, segundo en que entra, volumen)"""
    n = max(int(SR * en) + len(x) for x, en, _ in partes)
    s = np.zeros(n)
    for x, en, v in partes:
        i = int(SR * en); s[i:i + len(x)] += x * v
    return s


def aire(dur, tono, octavas, fuerza):
    """viento o filo: ruido con un color que se mueve. tono, octavas y fuerza: funciones del tiempo, o números"""
    n = int(SR * dur)
    f, t, Z = signal.stft(azar.standard_normal(n + 2048), SR, nperseg=1024, noverlap=896)
    c = np.broadcast_to(tono(t) if callable(tono) else tono, t.shape)
    o = np.broadcast_to(octavas(t) if callable(octavas) else octavas, t.shape)
    Z *= np.exp(-(np.log2(np.maximum(f, 20)[:, None] / c) / o) ** 2)
    x = signal.istft(Z, SR, nperseg=1024, noverlap=896)[1][:n]
    x /= np.sqrt(np.mean(x ** 2)) + 1e-9
    tt = np.arange(n) / SR
    return x * (fuerza(tt) if callable(fuerza) else fuerza)


def tono(frec):
    """onda pura que sigue una curva de frecuencias"""
    return np.sin(2 * np.pi * np.cumsum(frec) / SR)


def modos(dur, lista, desafina=.004):
    """cuerpo que resuena. lista: (frecuencia, volumen, qué tan rápido se apaga)"""
    t = T(dur); s = np.zeros(len(t))
    for f, v, k in lista:
        f *= 1 + al(-desafina, desafina)
        s += v * np.sin(2 * np.pi * f * t + al(0, 6.28)) * np.exp(-k * t)
    return s * np.minimum(t / .0006, 1)


def granos(dur, cuantos, f0, f1, apaga, reparto=lambda n: azar.random(n)):
    """crujido: muchos chasquidos chiquitos, cada uno con su tono"""
    s = np.zeros(int(SR * (dur + .06)))
    for en in reparto(cuantos) * dur:
        f = np.exp(al(np.log(f0), np.log(f1))); t = T(min(6 / apaga, .05))
        g = (np.sin(2 * np.pi * f * t) + .5 * azar.standard_normal(len(t))) * np.exp(-apaga * t * al(.7, 1.6)) * al(.2, 1) ** 2
        i = int(en * SR); s[i:i + len(g)] += g[:len(s) - i]
    return s


def sala(x, seg=.5, mezcla=.2, brillo=5000, atras=.012):
    """eco del lugar"""
    t = T(seg * 1.3)
    ir = banda(azar.standard_normal(len(t)), 180, brillo) * np.exp(-6.9 * t / seg)
    ir[:int(SR * atras)] = 0
    for _ in range(7): ir[int(SR * al(atras, .06))] += al(-1, 1) * 6
    ir /= np.sqrt(np.sum(ir ** 2))
    cola = signal.fftconvolve(x, ir)
    seco = np.pad(x, (0, len(cola) - len(x)))
    return seco + cola * mezcla


def garganta(dur, frec, formantes, aspero=.0, aire_=.05):
    """voz de animal: pulsos de cuerda vocal que pasan por la boca. formantes: (frecuencia, ancho, volumen)"""
    n = int(SR * dur); f = np.asarray(frec)[:n]
    if aspero: f = f * (1 + aspero * banda(azar.standard_normal(n), None, 90) * 12)
    fase = np.cumsum(f) / SR % 1
    x = np.where(fase < .6, np.sin(np.pi * fase / .6) ** 2, 0); x = np.diff(x, prepend=0) * 20
    x += azar.standard_normal(n) * aire_
    s = np.zeros(n)
    for ff, ancho, v in formantes:
        b, a = signal.iirpeak(min(ff, SR * .45), ff / ancho, fs=SR); s += v * signal.lfilter(b, a, x)
    return s


def curva(dur, *puntos):
    """línea quebrada suave: (parte del tiempo de 0 a 1, valor)"""
    p = np.array(puntos); return np.interp(np.linspace(0, 1, int(SR * dur)), p[:, 0], p[:, 1])


# ---- araña

def _patitas(una, dur=.055, cuantas=4):
    """apoyan de a cuatro patas, nunca del todo juntas"""
    return sumar(*[(una(), en, al(.5, 1)) for en in np.sort(azar.random(cuantas)) * dur])

def _paso(claro, tierra):
    t = T(.09)
    uña = modos(.09, [(al(1900, 2600) * claro, .5, 190), (al(3400, 4300) * claro, .3, 260)])
    return uña + banda(ruido(.09), 300, 1800) * cae(t, 75) * tierra * .5

@sonido('arana', 6, .30)
def paso_tierra(): return banda(_patitas(lambda: _paso(al(.5, .62), 1.1)), 120, 5000)
@sonido('arana', 6, .30)
def paso_arena(): return _patitas(lambda: aire(.13, al(2600, 3600), .8, lambda t: cae(t, 38, .008)) * .5 + granos(.07, 14, 2500, 7000, 700)[:int(SR * .13)] * .5)
@sonido('arana', 6, .30)
def paso_pared(): return sala(_patitas(lambda: _paso(al(1.1, 1.35), .15)), .12, .25, 9000)

@sonido('arana', 3, .55)
def salto():
    f0 = al(.9, 1.1)
    return sumar((aire(.32, lambda t: 500 * f0 * 2 ** (t * 7), .7, lambda t: lomo(t, .09, .07)), 0, .6),
                 (granos(.05, 12, 1200, 3500, 300), 0, .5),
                 (tono(curva(.14, (0, 90), (1, 190))) * cae(T(.14), 22), 0, .7))

@sonido('arana', 4, .6)
def dash():
    f0 = al(.9, 1.12)
    return sumar((aire(.34, lambda t: f0 * (900 + 3600 * np.exp(-((t - .07) / .06) ** 2)), .65, lambda t: lomo(t, .075, .05) + .25 * lomo(t, .16, .07)), 0, .7),
                 (aire(.3, 260, .8, lambda t: lomo(t, .06, .05)), 0, .4), (granos(.12, 16, 1500, 4500, 350), .01, .25))

@sonido('arana', 3, .6)
def aterriza():
    t = T(.3)
    return sumar((tono(70 + 80 * np.exp(-t * 40)) * cae(t, 20), 0, .9), (banda(ruido(.3), 150, 1400) * cae(t, 32), 0, .5),
                 (granos(.09, 9, 900, 2600, 220), .012, .6))

@sonido('arana', 4, .6)
def tela_tira():
    f0 = al(.92, 1.08); t = T(.3)
    silbo = aire(.3, lambda t: f0 * 1200 * 2 ** (np.minimum(t, .2) * 13), .35, lambda t: cae(t, 13, .012))
    hilo = tono(f0 * (700 + 2600 * (1 - np.exp(-t * 14)))) * cae(t, 20, .004) * (1 + .5 * np.sin(2 * np.pi * 95 * t))
    return sumar((silbo, 0, .5), (hilo, 0, .22), (banda(ruido(.03), 1500, 6000) * cae(T(.03), 160), 0, .6), (granos(.2, 26, 3000, 8000, 700), .02, .2))

@sonido('arana', 3, .6)
def tela_pega():
    f = al(150, 185); t = T(.55)
    cuerda = sum(np.sin(2 * np.pi * f * k * np.sqrt(1 + .0008 * k * k) * t + 2.2 * np.exp(-t * 26) * k) * np.exp(-t * (7 + 3 * k)) / k for k in range(1, 9))
    return sumar((cuerda, .006, .5), (aire(.12, lambda t: 1500 * np.exp(-t * 9), .8, lambda t: cae(t, 38)), 0, .6), (granos(.07, 14, 700, 2200, 260), 0, .5))

@sonido('arana', 4, .55)
def comer():
    return sumar((granos(.13, 30, 900, 4200, 260, lambda n: azar.beta(1, 2.4, n)), 0, .9),
                 (aire(.16, lambda t: 700 + 900 * lomo(t, .07, .03), .5, lambda t: lomo(t, .06, .035)), 0, .28),
                 (tono(curva(.09, (0, 180), (1, 90))) * cae(T(.09), 40), 0, .5))

@sonido('arana', 1, .6)
def curar():
    notas = [(392, 0), (587, .09), (784, .18), (1175, .29)]
    s = [(modos(1.5, [(f, 1, 4.2), (f * 2.01, .35, 7), (f * 3.9, .14, 13)]), en, .5) for f, en in notas]
    s.append((aire(1.3, lambda t: 2500 + 2500 * t, .5, lambda t: lomo(t, .4, .3)), 0, .06))
    return sala(sumar(*s), 1.2, .35, 6000)

@sonido('arana', 4, .75)
def herida():
    """un chistido ronco, como el de una tarántula enojada"""
    d = al(.3, .42); t = T(d)
    voz = garganta(d, curva(d, (0, al(330, 420)), (.25, al(480, 560)), (1, 210)), [(1300, 500, 1), (2700, 900, .8), (4600, 1500, .5)], .06, .5)
    rasca = aire(d, lambda t: 3600 - 3000 * t, .55, lambda t: cae(t, 9, .01)) * (.55 + .45 * signal.square(2 * np.pi * al(52, 66) * t))
    return sala(sumar((unir(voz) * cae(t, 8, .008), 0, .7), (rasca, 0, .28)), .35, .15)

@sonido('arana', 1, .8)
def muerte_arana():
    d = 1.3; t = T(d)
    voz = garganta(d, curva(d, (0, 520), (.12, 600), (1, 90)), [(1200, 450, 1), (2500, 900, .7)], .09, .6)
    return sala(sumar((unir(voz) * cae(t, 2.8, .01), 0, .8), (granos(.8, 40, 500, 2200, 160, lambda n: azar.beta(1.2, 1.6, n)), .45, .7),
                      (tono(45 + 60 * np.exp(-T(.5) * 20)) * cae(T(.5), 9), .85, .9)), 1., .3)


# ---- katana y golpes

def _acero(dur, base, apaga, brillo=1.):
    """hoja de acero: modos que no son armónicos, un poco dobles para que bata"""
    razones = [1, 2.76, 5.40, 8.93, 11.3, 13.34]
    l = []
    for i, r in enumerate(razones):
        f = base * r
        if f < 17000:
            v = brillo ** i / (1 + i * .45); l += [(f, v, apaga * (1 + i * .55)), (f * 1.0035, v * .6, apaga * (1 + i * .6))]
    return modos(dur, l, .012)

@sonido('combate', 5, .6)
def corte():
    p, f0 = al(.065, .085), al(.88, 1.12)
    return sumar((aire(.34, lambda t: f0 * (500 + 2900 * np.exp(-((t - p) / .045) ** 2)), .55, lambda t: lomo(t, p, .036) + .15 * lomo(t, p + .08, .06)), 0, .75),
                 (aire(.34, 7500, .5, lambda t: lomo(t, p + .012, .02)), 0, .22),
                 (_acero(.34, al(1150, 1350), 13) * lomo(T(.34), p + .05, .09), 0, .10))

@sonido('combate', 3, .8)
def corte_fuerte():
    p, f0 = .10, al(.9, 1.08)
    return sala(sumar((aire(.55, lambda t: f0 * (260 + 2300 * np.exp(-((t - p) / .055) ** 2)), .75, lambda t: lomo(t, p, .05) + .2 * lomo(t, p + .13, .09)), 0, .8),
                 (tono(curva(.4, (0, 60), (.25, 150), (1, 45))) * lomo(T(.4), p, .07), 0, .6),
                 (_acero(.55, al(820, 940), 7) * lomo(T(.55), p + .1, .16), 0, .16)), .4, .15)

@sonido('combate', 1, .45, repite=True)
def carga():
    """zumbido que se sostiene mientras carga: el juego le sube el tono y el volumen"""
    d = 2.; t = T(d); s = np.zeros(len(t))
    for f, v in ((110, 1), (110.5, .8), (165, .5), (220, .55), (221, .4), (330.5, .28), (440, .2), (661, .13), (880.5, .1), (1321, .06)):
        s += v * np.sin(2 * np.pi * f * t + al(0, 6)) * (1 + .3 * np.sin(2 * np.pi * azar.integers(2, 9) * t + al(0, 6)))
    return duro(s, 1.4) + _vuelta(aire(d + .4, 3000, .5, .12), .4) * (1 + .5 * np.sin(2 * np.pi * 7 * t))

@sonido('combate', 1, .75)
def cargada():
    """campana de templo chica: llegó a lleno"""
    return sala(sumar((_acero(1.6, 660, 3.2, .8), 0, .5), (_acero(1.2, 1480, 5, .7), .02, .22), (tono(90 + 120 * np.exp(-T(.35) * 30)) * cae(T(.35), 12), 0, .6),
                      (aire(.5, lambda t: 2000 + 9000 * t, .5, lambda t: cae(t, 9, .03)), 0, .12)), 1.3, .3, 7000)

@sonido('combate', 6, .5)
def chispazo():
    """la hoja llena larga rayitos"""
    d = al(.05, .11); t = T(d); f = al(70, 130)
    return sumar((banda(ruido(d), 1800, 9000) * (signal.square(2 * np.pi * f * t, .3) > 0) * cae(t, 26, .001), 0, .7), (granos(d, 14, 2500, 9000, 600), 0, .8), (tono(np.linspace(al(2200, 3200), 500, len(t))) * cae(t, 45), 0, .3))

@sonido('combate', 2, 1.)
def corte_cargado():
    p = .06; t = T(1.1)
    return sala(sumar((aire(.8, lambda t: 180 + 3400 * np.exp(-((t - p) / .06) ** 2) + 500 * np.exp(-t * 5), .95, lambda t: lomo(t, p, .05) + .45 * np.exp(-t * 7) * (t > p)), 0, .75),
                      (duro(tono(38 + 130 * np.exp(-t * 13)) * cae(t, 5.5, .01), 2.5), .03, .9),
                      (_acero(1.1, 540, 5, .85) * cae(t, 2.5, .05), .04, .28), (granos(.35, 50, 300, 1800, 120, lambda n: azar.beta(1, 3, n)), .07, .4)), .9, .28)

@sonido('combate', 4, .85)
def desvio():
    """las dos hojas se cruzan: chasquido, campanazo largo y chispas"""
    b = al(1020, 1180); t = T(1.1)
    return sala(sumar((_acero(1.1, b, 5.5, .95), 0, .55), (_acero(1.1, b * 1.47, 7, .9), .004, .4), (banda(ruido(.03), 2500) * cae(T(.03), 170, .0004), 0, .55),
                      (tono(150 + 260 * np.exp(-T(.16) * 45)) * cae(T(.16), 26), 0, .55), (granos(.3, 45, 5000, 13000, 420, lambda n: azar.beta(1, 2.5, n)), .015, .22),
                      (aire(.35, lambda t: 9000 - 9000 * t, .35, lambda t: cae(t, 12, .01)), .01, .07)), .8, .22, 9000)

@sonido('combate', 3, .65)
def guardia():
    b = al(480, 600)
    return sala(sumar((_acero(.35, b, 26, .6), 0, .6), (modos(.2, [(210, 1, 34), (345, .6, 42)]), 0, .7), (banda(ruido(.05), 900, 5000) * cae(T(.05), 90, .0006), 0, .5)), .25, .15)

def _trompada(f0, k, n=.5):
    t = T(n); return duro(tono(f0 + f0 * 1.9 * np.exp(-t * 38)) * cae(t, k), 1.8)

@sonido('combate', 4, .75)
def golpe_paja():
    return sumar((_trompada(72, 19), 0, .8), (granos(.16, 90, 1200, 7000, 420, lambda n: azar.beta(1, 2.6, n)), 0, .7),
                 (aire(.3, lambda t: 3200 - 5000 * t.clip(0, .3), .8, lambda t: cae(t, 17)), 0, .28), (modos(.12, [(al(260, 320), 1, 45)]), 0, .4))

@sonido('combate', 4, .85)
def golpe_caparazon():
    """filo contra quitina: crac seco y hueco"""
    b = al(.9, 1.12)
    return sala(sumar((_trompada(82, 18), 0, .7), (modos(.22, [(620 * b, 1, 38), (1130 * b, .8, 50), (1890 * b, .6, 65), (2950 * b, .4, 90)]), 0, .65),
                      (granos(.12, 40, 900, 5200, 300, lambda n: azar.beta(1, 3.4, n)), .002, .75), (banda(ruido(.02), 2500) * cae(T(.02), 240, .0004), 0, .5),
                      (_acero(.3, 1400, 17), .004, .08)), .3, .13)

@sonido('combate', 4, .85)
def golpe_carne():
    """filo contra algo gordo y mojado"""
    return sumar((_trompada(58, 14), 0, .9), (aire(.3, lambda t: 420 + 1300 * np.exp(-t * 22), .7, lambda t: cae(t, 17)), 0, .42),
                 (granos(.15, 16, 350, 1300, 110, lambda n: azar.beta(1, 2, n)), .012, .5), (banda(ruido(.025), 2000, 9000) * cae(T(.025), 180, .0005), 0, .35))

@sonido('combate', 3, .85)
def golpe_arana():
    return sumar((_trompada(66, 16), 0, .95), (granos(.1, 26, 700, 3000, 210, lambda n: azar.beta(1, 3, n)), 0, .7), (banda(ruido(.2), 250, 1500) * cae(T(.2), 28), 0, .4))


@sonido('escorpion', 3, .65)
def veneno_escupe():
    f0 = al(.9, 1.1)
    return sumar((aire(.3, lambda t: f0 * (2600 * np.exp(-t * 8) + 500), .6, lambda t: cae(t, 13, .008)), 0, .5), (tono(f0 * curva(.14, (0, 240), (1, 620))) * cae(T(.14), 24, .004), 0, .5),
                 (granos(.16, 18, 600, 2400, 170), .01, .4))

@sonido('escorpion', 3, .6)
def veneno_salpica():
    s = [(aire(.25, lambda t: 900 + 2600 * np.exp(-t * 25), .7, lambda t: cae(t, 20)), 0, .5), (aire(.6, 6000, .6, lambda t: cae(t, 6, .05)), .05, .10)]
    for _ in range(7):
        d = al(.03, .06); f = al(500, 1500); s.append((tono(np.linspace(f, f * al(1.5, 2.3), int(SR * d))) * np.hanning(int(SR * d)), al(.01, .3), al(.1, .35)))
    return sumar(*s)


# ---- los que usa la araña con lo que les sacó a los jefes: el tambor en la cola y el veneno

def _taiko(dur, f, apaga, palo=.6, sala_=1.4):
    """cuero grande tensado sobre un barril: el tono baja al soltarse, los modos del parche no son armónicos
    y abajo queda el aire del barril"""
    t = T(dur); s = np.zeros(len(t))
    for r, v, k in ((1, 1, 1), (1.593, .8, 1.6), (2.136, .6, 2.1), (2.296, .42, 2.5), (2.653, .32, 3), (3.156, .24, 3.8), (3.6, .2, 4.5), (4.6, .14, 6)):
        fr = f * r * (1 + al(-.008, .008)) * (1 + .42 * np.exp(-t * 24)); s += v * tono(fr) * np.exp(-t * apaga * k)
    s += .22 * np.sin(2 * np.pi * f * .5 * t) * np.exp(-t * apaga * .8) * np.minimum(t / .02, 1)
    s = duro(s * np.minimum(t / .0015, 1), 2.6)
    mano = banda(ruido(.07), 250, 2600) * cae(T(.07), 65, .0008); madera = modos(.12, [(al(520, 580), 1, 45), (al(980, 1080), .6, 60)])
    return sala(sumar((s, 0, 1.), (mano, 0, palo * 1.1), (madera, 0, palo * .6)), sala_, .22, 2600, .02)

@sonido('sapo', 4, .95)
def tambor(): return _taiko(1.5, al(66, 71), 3.6, .7)
@sonido('sapo', 3, 1.)
def tambor_doble(): return sumar((_taiko(2., 58, 2.8, .8), .014, 1.), (_taiko(1.6, al(76, 80), 3.8, 1.), 0, .55))

def _croar(d, f0, f1, golpes, boca=1.):
    """croa a pulsos: la bolsa se llena y suelta"""
    t = T(d); f = np.linspace(f0, f1, len(t)); pulso = np.clip(np.sin(2 * np.pi * np.cumsum(np.linspace(golpes, golpes * .75, len(t))) / SR), 0, 1) ** .5
    x = garganta(d, f, [(260 * boca, 90, 1.2), (560 * boca, 150, 1), (1150 * boca, 320, .5), (2300 * boca, 700, .16)], .05, .15)
    return unir(x) * (.25 + .75 * pulso) * np.sin(np.pi * np.minimum(t / d, 1)) ** .45


@sonido('sapo', 2, 1.)
def sapo_cae():
    """toda la mole contra la tierra"""
    t = T(1.8)
    return sala(sumar((duro(tono(38 + 95 * np.exp(-t * 9)) * cae(t, 3.4, .003), 4), 0, 1.), (_taiko(1.6, 47, 3), 0, .55), (granos(.7, 130, 150, 2200, 95, lambda n: azar.beta(1, 3.5, n)), .01, .8),
                      (aire(1.5, lambda t: 1500 * np.exp(-t * 1.6) + 200, 1., lambda t: cae(t, 3.6, .02)), .01, .28)), 1.3, .28, 3000)


# ---- bichos: grandes, roncos y sin notas limpias. Nada de tonos que suben ni gorjeos: eso los hace simpáticos.

def _bestia(d, frec, formas, ronco=.5, aire_=.5, rasga=.4, fuerza=3.):
    """gruñido: pulsos desparejos, uno fuerte y uno flojo (eso lo hace ronco), que pasan por un pecho grande y se
    rompen de tan fuertes. frec: curva de frecuencias. formas: (frecuencia, ancho, volumen)"""
    n = int(SR * d); f = np.asarray(frec)[:n]
    f = f * (1 + ronco * .16 * unir(banda(azar.standard_normal(n), None, 28)))
    vueltas = np.cumsum(f) / SR; k = vueltas.astype(int); fase = vueltas - k
    cada = azar.uniform(1 - ronco * .7, 1, k[-1] + 2) * np.where(np.arange(k[-1] + 2) % 2, 1 - ronco * .5, 1)
    x = np.exp(-fase * 9) * cada[k]; x = x - banda(x, None, 25)
    x = x + aire_ * azar.standard_normal(n) * (.15 + np.exp(-fase * 5)) * cada[k]
    x = np.tanh(x * 1.6); s = .12 * banda(x, None, 900)
    for ff, ancho, v in formas:
        b, a = signal.iirpeak(ff, ff / ancho, fs=SR); s = s + v * signal.lfilter(b, a, x)
    s = s * (1 - rasga * np.clip(unir(banda(azar.standard_normal(n), 25, 75)) * 1.6, 0, 1))
    return np.tanh(unir(s) * fuerza) / np.tanh(fuerza)

PECHO = [(170, 90, 1.1), (410, 160, 1.), (860, 300, .7), (1700, 700, .35)]
FAUCES = [(260, 120, 1.), (640, 220, 1.), (1350, 420, .8), (2500, 900, .5)]

def _raspa(d, base, ritmo, octavas=1.):
    """quitina arrastrada contra quitina: se traba y se suelta, chirría sin dar ninguna nota"""
    n = int(SR * d); s = np.zeros(n); en = 0.
    while en < d - .002:
        s[int(en * SR)] = al(.3, 1) * azar.choice((-1, 1)); en += 1 / (ritmo(en / d) if callable(ritmo) else ritmo) * al(.45, 1.7)
    s = s + azar.standard_normal(n) * .012; y = np.zeros(n)
    for r, v in ((1, 1), (1.37, .8), (1.93, .75), (2.71, .5), (3.66, .35)):
        ff = base * r * al(.94, 1.06); b, a = signal.iirpeak(ff, 11, fs=SR); y += v * signal.lfilter(b, a, s)
    return duro(banda(y, base * .5, base * 2 ** (1.6 + octavas)), 2.5)

def _sube(d, entra=.05, sale=.35):
    t = T(d); return np.minimum(t / entra, 1) * np.minimum((d - t) / (d * sale), 1) ** 1.3

def _mazazo(f, k, n=.6, g=3.5):
    """golpe grave que igual se oye en un parlante chico: va saturado"""
    t = T(n); return duro(tono(f + f * 2.4 * np.exp(-t * 30)) * cae(t, k, .001), g)

def _hueso(n, dur, grave=1.):
    return granos(dur, n, 180 * grave, 2100 * grave, 130, lambda m: azar.beta(1, 2.6, m))


# ---- escorpión

@sonido('escorpion', 6, .6)
def escorpion_paso():
    """una púa que se clava en la arena, con peso encima"""
    def una():
        b = al(.85, 1.15)
        return sumar((modos(.12, [(190 * b, 1, 42), (430 * b, .6, 60), (880 * b, .3, 95)]), 0, .55), (_mazazo(52, 24, .2), 0, .6), (aire(.2, 900, .9, lambda t: cae(t, 22, .008)), .004, .22), (_hueso(6, .05), 0, .4))
    return _patitas(una, .08, 3)

@sonido('escorpion', 4, .8)
def escorpion_amenaza():
    """un gruñido que sale del pecho, con las placas raspando"""
    d = al(.62, .8); f = al(50, 60)
    return sala(sumar((_bestia(d, curva(d, (0, f), (.35, f * 1.45), (1, f * .8)), PECHO, .8, .6) * _sube(d, .04), 0, .75),
                      (_raspa(d, al(620, 760), lambda p: 26 + 50 * p) * _sube(d, .08, .25), 0, .34), (aire(d, 1500, .8, lambda t: np.sin(np.pi * (t / d).clip(0, 1)) ** 2), 0, .06)), .6, .22, 2600)

def _chas(k):
    """pinza que cierra: seca, gruesa y con el hueso atrás"""
    b = al(.92, 1.08) * k
    return sumar((modos(.3, [(340 * b, 1, 26), (715 * b, .9, 34), (1290 * b, .6, 50), (2150 * b, .35, 80)]), 0, .6), (banda(ruido(.03), 700, 7000) * cae(T(.03), 150, .0004), 0, .7), (_mazazo(74 * k, 17, .35), 0, .75))

@sonido('escorpion', 3, .9)
def escorpion_pinza():
    return sala(sumar((aire(.25, lambda t: 260 + 950 * lomo(t, .07, .04), .8, lambda t: lomo(t, .07, .045)), 0, .55), (_raspa(.09, 900, 150) * T(.09) / .09, 0, .22), (_chas(1.), .085, .8), (_hueso(22, .1), .09, .5)), .45, .2, 3000)

@sonido('escorpion', 2, 1.)
def escorpion_tenaza():
    """las dos pinzas juntas: una guillotina"""
    return sala(sumar((aire(.3, lambda t: 160 + 800 * lomo(t, .08, .05), .9, lambda t: lomo(t, .08, .055)), 0, .6), (_raspa(.1, 640, 130) * T(.1) / .1, 0, .3), (_chas(.62), .09, .9), (_chas(.7), .112, .7),
                      (_mazazo(46, 7.5, .9), .09, .9), (_hueso(60, .28, .8), .095, .8)), .8, .28, 2600)

@sonido('escorpion', 3, .95)
def escorpion_cola():
    """algo muy pesado que corta el aire, y un gruñido de esfuerzo"""
    p = .11
    return sala(sumar((aire(.65, lambda t: 110 + 620 * np.exp(-((t - p) / .075) ** 2), .95, lambda t: lomo(t, p, .065) + .28 * lomo(t, p + .16, .11)), 0, .9),
                      (tono(curva(.5, (0, 46), (.25, 92), (1, 34))) * lomo(T(.5), p, .1), 0, .6), (_bestia(.42, curva(.42, (0, 80), (.3, 105), (1, 52)), FAUCES, .8, .8) * _sube(.42, .03), 0, .34)), .6, .2, 2800)

@sonido('escorpion', 3, .95)
def escorpion_latigo():
    p = .1
    return sala(sumar((aire(.2, lambda t: 260 * 2 ** (t * 24), .6, lambda t: (t / p).clip(0, 1) ** 2 * (t < p)), 0, .35), (banda(ruido(.08), 450, 9000) * cae(T(.08), 55, .0003), p, .9), (_mazazo(88, 13, .4), p, .8), (_hueso(20, .12), p, .5)), .8, .3, 4200)

@sonido('escorpion', 3, .85)
def escorpion_veneno():
    """arcada: junta el veneno en la garganta y lo larga"""
    return sala(sumar((_bestia(.3, curva(.3, (0, 95), (.3, 130), (1, 48)), FAUCES, 1., 1.) * _sube(.3, .01), 0, .7), (aire(.38, lambda t: 420 + 1300 * np.exp(-t * 9), .8, lambda t: cae(t, 10, .01)), 0, .5), (_hueso(26, .2, 1.1), .01, .55), (_mazazo(70, 18, .3), 0, .5)), .35, .15, 3000)

@sonido('escorpion', 3, .8)
def escorpion_veneno_cae():
    """revienta y se come lo que toca"""
    d = 1.1; hierve = granos(d, 240, 900, 6000, 420, lambda n: azar.beta(1, 1.9, n))
    return sumar((aire(.3, lambda t: 350 + 1100 * np.exp(-t * 22), .8, lambda t: cae(t, 16)), 0, .7), (_mazazo(80, 20, .3), 0, .5), (_hueso(24, .16), 0, .5), (hierve, .04, .4), (aire(d, 3300, .8, lambda t: cae(t, 3.6, .06)), .03, .16))

@sonido('escorpion', 2, .95)
def escorpion_escarba():
    """algo enorme se mueve abajo de la arena"""
    d = 1.15; t = T(d); rumor = duro(banda(ruido(d), 45, 210, 3) * (.45 + .55 * np.abs(np.sin(2 * np.pi * al(4, 6) * t))), 3.)
    return sumar((rumor * np.minimum(t / .2, 1) * np.minimum((d - t) / .15, 1), 0, .85), (_bestia(d, np.full(len(t), al(36, 42)), PECHO, 1., .9) * _sube(d, .3, .25), 0, .4),
                 (aire(d, lambda t: 600 + 500 * t, .9, lambda t: (.3 + .7 * t / d) * np.minimum((d - t).clip(0) / .1, 1)), 0, .2), (_raspa(d, 330, 45) * _sube(d, .2, .2), 0, .25), (granos(d * .95, 120, 160, 1300, 110, lambda n: azar.beta(2, 1.2, n)), 0, .5))

@sonido('escorpion', 2, 1.)
def escorpion_pua():
    """el aguijón revienta el piso"""
    return sala(sumar((_mazazo(48, 5.5, 1.1, 4.5), 0, 1.), (_hueso(140, .5), 0, 1.), (aire(1.1, lambda t: 1700 * np.exp(-t * 2.2) + 150, 1., lambda t: cae(t, 4.4, .008)), .005, .32), (_raspa(.25, 700, 160) * cae(T(.25), 13), 0, .4), (_bestia(.6, curva(.6, (0, 110), (1, 48)), FAUCES, .9, .8) * _sube(.6, .02), .03, .35)), 1., .28, 2600)

def _bramido(d, f0, f1, f2):
    """el grito del escorpión: rugido abajo, y arriba un chirrido de metal que no da nota"""
    f = curva(d, (0, f0), (.16, f1), (.55, f1 * .86), (1, f2)); e = _sube(d, .05, .5)
    return [(_bestia(d, f, FAUCES, .9, .9, .55, 4.) * e, 0, .9), (_bestia(d, f * .5, PECHO, 1., .5) * e, 0, .6),
            (_raspa(d, 980, lambda p: 190 - 110 * p, 1.) * e, 0, .45), (_raspa(d, 1420, lambda p: 150 - 90 * p, .7) * e, .015, .28)]

@sonido('escorpion', 3, 1.)
def escorpion_chillido():
    d = al(1.25, 1.5); f = al(.93, 1.07); return sala(sumar(*_bramido(d, 100 * f, 172 * f, 58 * f)), 1.5, .38, 3000)

@sonido('escorpion', 2, 1.)
def escorpion_quiebra():
    """se le arranca una parte: cruje, se desgarra y cae"""
    return sala(sumar((_chas(.55), 0, .8), (_hueso(130, .42), 0, 1.), (_raspa(.3, 520, 120) * cae(T(.3), 8), 0, .4), (aire(.5, lambda t: 850 * np.exp(-t * 3), .8, lambda t: cae(t, 7)), .04, .45),
                      (granos(.35, 30, 220, 900, 70), .08, .5), (_mazazo(56, 11), 0, .8), (_mazazo(62, 14, .45), .52, .7), (_hueso(24, .12), .52, .4)), .7, .24, 2800)

@sonido('escorpion', 1, 1.)
def escorpion_muerte():
    """se le va el aire, se desploma y todavía mueve las patas"""
    return sala(sumar(*_bramido(1.9, 150, 185, 34), (_mazazo(42, 4.2, 1.4, 4.5), 1.7, 1.), (_hueso(90, .6, .8), 1.7, .9), (aire(1.2, 700, 1., lambda t: cae(t, 3.6, .02)), 1.7, .28),
                      (_bestia(1.5, curva(1.5, (0, 44), (1, 21)), PECHO, 1., 1.2) * _sube(1.5, .15, .7), 2.05, .5), (_raspa(.9, 600, lambda p: 34 - 26 * p) * _sube(.9, .05, .6), 2.3, .22)), 1.8, .34, 2600)

@sonido('escorpion', 2, .75)
def escorpion_chasquido():
    """cierra las pinzas dos veces, despacio, avisando"""
    return sala(sumar((_chas(.95), 0, .8), (_chas(.8), .13, 1.)), .5, .24, 2600)

@sonido('escorpion', 2, .95)
def escorpion_agarra():
    """la tiene entre las pinzas y aprieta"""
    d = .95
    return sala(sumar((_chas(.7), 0, .8), (_raspa(d, 420, lambda p: 22 + 75 * p) * _sube(d, .06, .15), .03, .5), (_bestia(d, curva(d, (0, 52), (1, 96)), PECHO, .9, .7) * _sube(d, .1, .15), 0, .7), (_hueso(30, .8, .8), .1, .55)), .6, .2, 2600)

@sonido('escorpion', 2, .85)
def escorpion_cruza():
    """cruza las pinzas adelante: se cierra el portón"""
    return sala(sumar((_chas(.75), 0, .7), (_chas(.58), .075, .9), (_raspa(.42, 540, lambda p: 95 - 60 * p) * cae(T(.42), 5, .02), .08, .42)), .7, .25, 2600)

@sonido('escorpion', 4, .6)
def cria():
    """patitas que corren y un bufido con dientes"""
    d = al(.24, .36); f = al(120, 150)
    return sumar((_bestia(d, curva(d, (0, f), (.3, f * 1.5), (1, f * .8)), [(480, 200, 1.), (1100, 380, 1.), (2300, 800, .5)], 1., .8, .7) * _sube(d, .01), 0, .6), (_raspa(d, 1500, lambda p: 60 + 60 * p, .6) * _sube(d, .02), 0, .35), (granos(d, 22, 900, 3200, 260), 0, .4))

@sonido('escorpion', 3, .75)
def cria_muere():
    """se aplasta: cáscara y jugo"""
    return sumar((_hueso(46, .13, 1.7), 0, 1.), (aire(.26, lambda t: 380 + 1200 * np.exp(-t * 26), .7, lambda t: cae(t, 18)), .008, .6), (_mazazo(96, 24, .25), 0, .6), (_bestia(.2, curva(.2, (0, 230), (1, 90)), FAUCES, 1., 1.2) * cae(T(.2), 14), 0, .4))


# ---- sapo

def _guerra(dur, f, apaga, eco=2.):
    """tambor de guerra: el cuero se rompe de tan fuerte, y abajo le contesta el pecho del sapo"""
    t = T(dur); s = _taiko(dur, f, apaga, 1.2, .1)[:len(t)]
    s = duro(s, 3.2) * np.exp(-t * apaga * .25)
    pecho = _bestia(min(dur, .9), curva(min(dur, .9), (0, f * .95), (1, f * .55)), PECHO, .7, .5) * _sube(min(dur, .9), .02, .7)
    return sala(sumar((s, 0, 1.), (pecho, .01, .32), (_hueso(26, .1), 0, .5), (aire(.7, lambda t: 420 * np.exp(-t * 2) + 90, .9, lambda t: cae(t, 6, .01)), 0, .25)), eco, .34, 1700, .025)

@sonido('sapo', 4, 1.)
def sapo_tambor(): return _guerra(1.5, al(54, 59), 3.4)
@sonido('sapo', 3, 1.)
def sapo_tambor_doble(): return sumar((_guerra(1.9, 47, 2.6, 2.4), .02, 1.), (_guerra(1.3, al(66, 70), 4.), 0, .5))

@sonido('sapo', 4, .9)
def sapo_croa():
    """no croa: gruñe desde la panza, casi se cuentan los golpes de la garganta"""
    d = al(.95, 1.25); f = al(34, 41)
    return sala(sumar((_bestia(d, curva(d, (0, f), (.3, f * 1.7), (.7, f * 1.4), (1, f * .7)), PECHO, .75, .5, .2, 3.5) * _sube(d, .06, .45), 0, 1.), (_bestia(d, curva(d, (0, f * 2), (.3, f * 3.1), (1, f * 1.5)), [(300, 140, 1.), (720, 260, .6)], .9, .9) * _sube(d, .1, .5), .01, .3)), 1.3, .3, 1900)

@sonido('sapo', 1, 1.)
def sapo_furia():
    """el rugido: se abre de a poco y tapa todo"""
    d = 2.3; f = curva(d, (0, 46), (.22, 118), (.6, 104), (1, 40)); e = _sube(d, .12, .5)
    return sala(sumar((_bestia(d, f, FAUCES, .85, .9, .45, 4.5) * e, 0, 1.), (_bestia(d, f * .5, PECHO, 1., .5, .2, 4.) * e, 0, .8), (_bestia(d, f * 1.41, [(520, 240, 1.), (1500, 600, .6)], 1., 1.1, .7) * e, .03, .35), (_guerra(1.6, 46, 2.8), .02, .6)), 2.2, .4, 2400)

@sonido('sapo', 3, .9)
def sapo_lengua():
    """un latigazo de carne"""
    return sala(sumar((aire(.4, lambda t: 200 + 1050 * lomo(t, .1, .06), .9, lambda t: lomo(t, .09, .06)), 0, .8), (_bestia(.32, curva(.32, (0, 70), (.3, 120), (1, 50)), FAUCES, .9, .9) * _sube(.32, .01), 0, .5), (granos(.2, 34, 240, 1100, 90), 0, .6), (_mazazo(84, 20, .3), .07, .5)), .5, .18, 2400)

@sonido('sapo', 2, .95)
def sapo_agarra():
    """la carne se cierra encima"""
    return sala(sumar((_mazazo(66, 14, .4), 0, .8), (aire(.45, lambda t: 260 + 800 * np.exp(-t * 14), .8, lambda t: cae(t, 9)), 0, .7), (granos(.4, 60, 170, 900, 75), 0, .9), (_bestia(.55, curva(.55, (0, 60), (1, 38)), PECHO, 1., .8) * _sube(.55, .05), .03, .5)), .5, .2, 1900)

@sonido('sapo', 2, .95)
def sapo_salta():
    return sala(sumar((_bestia(.45, curva(.45, (0, 58), (.4, 110), (1, 60)), FAUCES, .85, .8) * _sube(.45, .02), 0, .6), (_mazazo(48, 9, .7), .1, 1.), (_hueso(60, .3, .8), .1, .7), (aire(1., lambda t: 130 + 520 * lomo(t, .3, .17), 1., lambda t: lomo(t, .28, .16)), .05, .8)), .9, .25, 2200)

@sonido('sapo', 2, 1.)
def sapo_aplasta():
    """le cae el mundo encima"""
    t = T(2.2)
    return sala(sumar((duro(tono(40 + 120 * np.exp(-t * 11)) * cae(t, 2.6, .002), 6.), 0, 1.), (_mazazo(74, 12, .5, 5.), 0, .7), (_hueso(190, .8, .8), .005, 1.), (aire(1.8, lambda t: 900 * np.exp(-t * 2) + 110, 1.1, lambda t: cae(t, 2.8, .01)), 0, .45),
                      (granos(1.3, 60, 200, 1500, 110, lambda n: azar.beta(1.6, 2.4, n)), .3, .35), (_bestia(.8, curva(.8, (0, 72), (1, 34)), PECHO, .9, .8) * _sube(.8, .02), .04, .5)), 2., .36, 1900, .02)

@sonido('sapo', 2, .9)
def sapo_infla():
    """junta aire y el cuero se estira hasta casi romperse"""
    d = .85
    return sala(sumar((aire(d, lambda t: 240 + 420 * t / d, .7, lambda t: np.sin(np.pi * (t / d).clip(0, 1)) ** .8), 0, .5), (_bestia(d, curva(d, (0, 34), (1, 66)), PECHO, .8, 1.) * _sube(d, .15, .15), 0, .7), (_raspa(d, 260, lambda p: 18 + 40 * p) * _sube(d, .2, .1), 0, .45)), .7, .2, 1900)

@sonido('sapo', 2, .85)
def sapo_desinfla():
    d = 1.2
    return sala(sumar((aire(d, lambda t: 850 * np.exp(-t * 1.6), .8, lambda t: cae(t, 2.6, .02)), 0, .6), (_bestia(d, curva(d, (0, 74), (1, 24)), FAUCES, 1., 1.2) * _sube(d, .03, .8), 0, .7)), .7, .2, 2200)

@sonido('sapo', 3, 1.)
def sapo_rebota():
    """el corte pega en la panza dura y la fuerza vuelve"""
    t = T(.8); f = al(56, 63)
    return sala(sumar((duro(tono(f * (1 + 1.8 * np.exp(-t * 34))) * cae(t, 6., .001), 5.), 0, 1.), (_taiko(.7, f * 1.6, 9, 1.4, .1), 0, .45), (_hueso(20, .06), 0, .5), (_bestia(.4, curva(.4, (0, 88), (1, 50)), PECHO, .8, .6) * _sube(.4, .02), .04, .4)), 1., .28, 2000)

@sonido('sapo', 1, 1.)
def sapo_traga():
    """la garganta se cierra, y baja"""
    nudo = lambda f, k: _mazazo(f, k, .5)
    return sala(sumar((_bestia(.5, curva(.5, (0, 82), (1, 36)), FAUCES, 1., 1.) * _sube(.5, .02), 0, .6), (nudo(74, 13), .16, .8), (granos(.8, 90, 130, 700, 60), .05, .8), (nudo(56, 9), .42, 1.), (aire(.9, 300, .8, lambda t: lomo(t, .36, .2)), 0, .5), (_bestia(.9, curva(.9, (0, 38), (1, 25)), PECHO, .9, .6) * _sube(.9, .1, .6), .6, .5)), 1.1, .35, 1300)

@sonido('sapo', 1, 1.)
def sapo_escupe():
    d = .9
    return sala(sumar((_bestia(d, curva(d, (0, 44), (.25, 128), (1, 46)), FAUCES, 1., 1.2, .5, 4.) * _sube(d, .04), 0, .9), (granos(.6, 110, 180, 1200, 80, lambda n: azar.beta(1.3, 2, n)), .06, .9), (_mazazo(54, 8, .7), .13, .9), (aire(.8, lambda t: 260 + 850 * lomo(t, .18, .11), .9, lambda t: lomo(t, .17, .11)), 0, .6)), 1., .25, 2200)

@sonido('sapo', 1, 1.)
def sapo_muerte():
    d = 2.3
    return sala(sumar((_bestia(d, curva(d, (0, 105), (.15, 122), (.6, 58), (1, 22)), FAUCES, 1., 1., .5, 4.) * _sube(d, .05, .6), 0, .9), (_bestia(d, curva(d, (0, 52), (1, 20)), PECHO, 1., .6) * _sube(d, .05, .5), 0, .7), (_guerra(1.4, 52, 3.4), 1.5, .5), (_mazazo(40, 3., 1.8, 5.5), 2.25, 1.), (_guerra(2.4, 42, 2.), 2.25, .8), (_hueso(120, .8, .8), 2.25, .8),
                      (_bestia(1.6, curva(1.6, (0, 34), (1, 17)), PECHO, 1., 1.3) * _sube(1.6, .3, .7), 2.9, .35)), 2.4, .36, 1900)

@sonido('sapo', 1, .7, repite=True)
def estomago():
    """adentro de la panza: un corazón enorme muy cerca, carne que se mueve y el gruñido que viene de todos lados"""
    d = 6.; n = int(SR * d); s = [(np.zeros(n), 0, 1.)]
    for i in range(6):
        for en, v in ((0, 1.), (.26, .75)): s.append((_mazazo(44, 12, .4, 4.), i + en, v))
    for _ in range(26): k = al(.15, .45); s.append((granos(k, int(k * 70), 110, 520, 50), al(0, d - .6), al(.15, .45)))
    gru = _bestia(d + .5, 29 + 5 * np.sin(2 * np.pi * T(d + .5) / 3), PECHO, .8, .8) * (.5 + .5 * np.sin(2 * np.pi * T(d + .5) / 3 - 1.2)) ** 1.5
    return sumar(*s)[:n] + _vuelta(gru, .5) * .3 + _vuelta(aire(d + .5, 170, .9, .09), .5)


# ---- el juego

@sonido('juego', 1, .6)
def portal():
    s = [(modos(1.4, [(f, 1, 3.5), (f * 2.005, .3, 5)]), i * .07, .35) for i, f in enumerate((294, 440, 587, 880, 1175))]
    return sala(sumar(*s, (aire(1.2, lambda t: 500 * 2 ** (t * 3.2), .5, lambda t: lomo(t, .5, .28)), 0, .25)), 1.5, .4)

@sonido('juego', 1, .9)
def victoria():
    s = [(_taiko(1.3, 72, 4), en, v) for en, v in ((0, .6), (.24, .6), (.40, .7), (.56, 1.))]
    s += [(_acero(2.6, 440, 1.8, .7), .56, .35), (_acero(2.4, 659, 2.2, .6), .72, .22), (_acero(2.2, 880, 2.6, .6), .88, .18)]
    return sala(sumar(*s), 1.8, .3)

@sonido('juego', 1, .9)
def derrota():
    t = T(4.); gong = sum(v * np.sin(2 * np.pi * f * t + al(0, 6)) * np.exp(-t * k) * (1 + .25 * np.sin(2 * np.pi * al(.6, 2.2) * t)) for f, v, k in ((73, 1, .9), (110.5, .7, 1.1), (147, .55, 1.4), (187, .5, 1.6), (262, .4, 2), (371, .3, 2.6), (523, .2, 3.4), (787, .12, 4.4)))
    return sala(sumar((gong * np.minimum(t / .006, 1), 0, .6), (_taiko(1.6, 48, 3), 0, .5), (aire(2.5, 900, 1., lambda t: lomo(t, .35, .3)), 0, .08)), 2., .3)

@sonido('juego', 2, .35)
def boton(): return sumar((modos(.1, [(al(520, 560), 1, 55), (al(1180, 1240), .5, 80)]), 0, .8))


# ---- ambientes: van en estéreo y dan la vuelta sin que se note el corte

def _vuelta(x, cruce):
    """la cola del final se funde con el principio, así se repite sin salto"""
    n = int(SR * cruce); r = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(r) + x[-n:] * np.sqrt(1 - r); return y

def _vaiven(d, bajo, alto, lento):
    """sube y baja al azar, en ciclos enteros para que dé la vuelta"""
    t = T(d + 1.); s = sum(np.sin(2 * np.pi * k * t / d + al(0, 6.28)) / k ** .6 for k in range(1, lento)); s = (s - s.min()) / np.ptp(s)
    return bajo + (alto - bajo) * s

def _viento(d, grave, agudo):
    r = _vaiven(d, 0, 1, 7); m = lambda t: np.interp(t, T(d + 1.), r)
    return _vuelta(aire(d + 1., lambda t: grave + (agudo - grave) * m(t), .55, lambda t: .2 + .8 * m(t) ** 1.6), 1.)

def _poner(s, g, en, lado, v):
    n = s.shape[1]; i = (int(en * SR) + np.arange(len(g))) % n
    s[0, i] += g * v * np.cos((lado + 1) * np.pi / 4); s[1, i] += g * v * np.sin((lado + 1) * np.pi / 4)

def _grillo(f, veces):
    s = []
    for k in range(veces): n = int(SR * .018); s.append((np.sin(2 * np.pi * f * T(.018)[:n]) * np.hanning(n), k * .031, 1.))
    return sumar(*s)

@sonido('ambiente', 1, .5, repite=True)
def desierto():
    """noche: viento que va y viene, arena que corre, grillos lejos"""
    d = 20.; a = np.stack([_viento(d, 260, 620), _viento(d, 260, 620)]); b = np.stack([_viento(d, 2600, 5200), _viento(d, 2600, 5200)])
    s = a * .5 + a[::-1] * .2 + b * .10
    for f, lado, v in ((4150, -.7, .10), (4520, .6, .07)):
        en = al(0, 1)
        while en < d - .3: _poner(s, _grillo(f, 3), en, lado, v * al(.6, 1)); en += al(.7, 1.5) if azar.random() > .15 else al(2, 4)
    return s

@sonido('ambiente', 1, .5, repite=True)
def estanque():
    """agua quieta, insectos y ranitas del otro lado de las cañas"""
    d = 20.; s = np.stack([_viento(d, 350, 800), _viento(d, 350, 800)]) * .16
    for _ in range(150):
        k = al(.03, .09); f = np.exp(al(np.log(420), np.log(1500))); n = int(SR * k)
        _poner(s, tono(np.linspace(f, f * al(1.2, 1.9), n)) * np.hanning(n), al(0, d), al(-.6, .6), al(.03, .22))
    for f, lado, v in ((3300, .8, .09), (5100, -.8, .05)):
        en = al(0, 1)
        while en < d - .4: _poner(s, _grillo(f, 5), en, lado, v * al(.6, 1)); en += al(.5, 1.1) if azar.random() > .2 else al(1.5, 3)
    for lado, f, cada in ((-.6, 155, 2.6), (.7, 190, 3.3)):
        en = al(0, 2)
        while en < d - .5: _poner(s, sala(_croar(.22, f, f * 1.25, 34, 1.9), .8, .5, 2500), en, lado, al(.05, .11)); en += cada * al(.7, 1.7)
    return s

@sonido('ambiente', 1, .45, repite=True)
def casa():
    """la pecera de la mesa: zumba la lámpara, la casa en silencio, algún grillo"""
    d = 16.; t = T(d); s = np.stack([_viento(d, 200, 330), _viento(d, 200, 330)]) * .22
    lampara = sum(v * np.sin(2 * np.pi * f * t + al(0, 6)) for f, v in ((100, .5), (200, .3), (300, .12), (500, .06))) * .07; s += lampara
    en = .5
    while en < d - .5: _poner(s, _grillo(4350, 4), en, .5, .06 * al(.5, 1)); en += al(.9, 1.6) if azar.random() > .3 else al(2.5, 4)
    return s

@sonido('ambiente', 3, .5)
def rafaga():
    d = al(2.4, 3.2); return aire(d, lambda t: 380 + 700 * lomo(t, d * .45, d * .2), .5, lambda t: np.sin(np.pi * (t / d).clip(0, 1)) ** 2) * .6 + aire(d, 4800, .5, lambda t: np.sin(np.pi * (t / d).clip(0, 1)) ** 4) * .13

@sonido('sapo', 3, 1.)
def sapo_seco():
    """avisa un golpe derecho: el palo en el borde de madera del tambor, seco y sin cola"""
    f = al(610, 680)
    return sala(sumar((duro(modos(.3, [(f, 1, 30), (f * 1.71, .7, 44), (f * 2.9, .45, 70), (f * 4.6, .25, 95)]), 2.6), 0, 1.), (_hueso(16, .03, 2.2), 0, .5), (_mazazo(170, 30, .2), 0, .45)), .35, .16, 3600)

@sonido('sapo', 3, 1.)
def sapo_grave():
    """avisa la onda redonda: el centro del cuero, tan hondo que se siente en el piso"""
    f = al(37, 40); t = T(.9)
    return sala(sumar((duro(tono(f * (1 + 1.1 * np.exp(-t * 16))) * cae(t, 4.2, .006), 5.), 0, 1.), (_taiko(.9, f * 1.5, 5, 1.6, .1), 0, .4), (_bestia(.7, curva(.7, (0, 62), (1, 40)), PECHO, .8, .4) * _sube(.7, .05), .02, .3)), 1.2, .3, 900)

@sonido('sapo', 3, 1.)
def sapo_piedra():
    """la katana pica en la piedra: chilla el filo, salta la cascarilla y no entra"""
    f = al(1750, 2100)
    return sala(sumar((duro(modos(.5, [(f, 1, 16), (f * 1.47, .8, 21), (f * 2.33, .6, 30), (f * 3.7, .35, 46)]), 2.4), 0, .8), (_mazazo(120, 26, .25), 0, .8), (granos(.45, 60, 900, 4200, 220, lambda n: azar.beta(1.1, 3, n)), .01, .8), (_raspa(.12, 1500, 420) * cae(T(.12), 24), 0, .5)), .6, .2, 5200)

@sonido('gekko', 3, 1.)
def gekko_lengua():
    """avisa la lengua: gárgara honda y mojada que baja, se traga todo y se corta en seco"""
    d = al(.52, .56); f = al(62, 70); t = T(d); e = np.minimum(t / .04, 1) * (.55 + .45 * t / d) * np.minimum((d - t) / .012, 1)
    gluglu = .35 + .65 * np.abs(np.sin(np.pi * (9 * t + 9 * t ** 2))) ** 1.5
    return sala(sumar((_bestia(d, curva(d, (0, f), (1, f * .55)), FAUCES, .9, .8, .5, 4.5) * e * gluglu, 0, 1.), (_bestia(d, curva(d, (0, f * .5), (1, f * .3)), PECHO, 1., .4) * e, 0, .6), (granos(d, 70, 260, 1300, 110) [:len(t)] * e, 0, .75), (aire(d, 900, .9, lambda t: (t / d) ** 2) * np.minimum((d - t) / .012, 1), 0, .35)), .25, .12, 2600)

@sonido('gekko', 2, .8)
def gekko_camufla():
    """se borra contra la pared: las escamas se le dan vuelta una por una y suelta el aire"""
    d = 1.; t = T(d)
    return sala(sumar((granos(d, 150, 500, 2600, 260, lambda n: azar.beta(1.6, 2.6, n))[:len(t)], 0, .8), (_raspa(d, 520, lambda p: 38 - 26 * p) * _sube(d, .15, .5), 0, .35), (_bestia(d, curva(d, (0, 44), (1, 27)), PECHO, 1., .7) * _sube(d, .2, .5), 0, .5), (aire(d, 620, .9, lambda t: lomo(t, .4, .25)), 0, .3)), .8, .25, 2200)

@sonido('ambiente', 4, .45)
def gota():
    f = al(620, 1150); n = int(SR * .07); return sala(sumar((tono(np.linspace(f, f * 2.1, n)) * cae(T(.07)[:n], 32), 0, .8), (tono(np.linspace(f * 1.3, f * 2.3, n)) * cae(T(.07)[:n], 40), al(.09, .16), .35)), 1.2, .45, 5000)

@sonido('ambiente', 3, .45)
def bambu():
    """caña hueca que golpea la piedra, como en un jardín japonés"""
    f = al(410, 470); return sala(modos(.25, [(f, 1, 22), (f * 2.7, .45, 40), (f * 5.1, .2, 70)]) , 1.4, .5, 4000)

@sonido('ambiente', 3, .4)
def madera_cruje():
    d = al(.25, .5); return sala(granos(d, 24, 260, 900, 95, lambda n: np.sort(azar.beta(1.5, 1.5, n))), .5, .3, 2500)


# ---- Kiyohime, la serpiente

@sonido('serpiente', 3, .6)
def serpiente_sisea():
    """aire que sale entre los dientes, con un fondo de garganta grande"""
    d = al(.8, 1.0); t = T(d); f = al(.92, 1.08)
    e = _sube(d, .12, .5) * (1 + .25 * np.sin(2 * np.pi * al(17, 23) * t))
    return sala(sumar((banda(ruido(d), 2600 * f, 9000) * e, 0, .8), (banda(ruido(d), 180 * f, 520) * e, 0, .5)), .7, .25, 7000)

@sonido('serpiente', 3, .8)
def serpiente_muerde():
    """el envión y las mandíbulas que se cierran"""
    return sala(sumar((aire(.26, lambda t: 260 * 2 ** (t * 9), 1., lambda t: lomo(t, .12, .06)), 0, .8),
                      (_mazazo(al(74, 86), 24, .5), .15, .9), (_hueso(5, .06, .8), .15, .7)), .4, .15, 5000)

@sonido('serpiente', 3, .9)
def serpiente_campana():
    """campana de templo: grave, larga y apenas desafinada, que late"""
    f = al(96, 102)
    c = modos(3.4, [(f, 1., 1.1), (f * 1.007, .7, 1.1), (f * 2.02, .8, 1.6), (f * 2.74, .5, 2.4), (f * 3.93, .35, 3.4), (f * 5.4, .22, 6.), (f * 8.2, .12, 11.)], .002)
    return sala(sumar((c, .004, 1.), (_mazazo(62, 18, .5), 0, .7)), 2.2, .3, 3500)

@sonido('serpiente', 3, .45)
def serpiente_escamas():
    """el cuerpo pesado que se arrastra"""
    d = al(.7, .9); e = _sube(d, .15, .35)
    return sumar((granos(d, 150, 1400, 5200, 420)[:int(SR * d)] * e, 0, .7), (banda(ruido(d), 120, 900) * e, 0, .5))


# ---- Kuroyama, el escarabajo

@sonido('kuroyama', 1, .7, repite=True)
def zumbido():
    """las alas: gordo y parejo, que late con cada aleteo. Da la vuelta sin corte: todo entra justo en un segundo"""
    t = T(1.); f = 88; o = sum(np.sin(2 * np.pi * f * k * t + k * k * .7) / k ** 1.15 for k in range(1, 15))
    late = .72 + .28 * np.sin(2 * np.pi * 13 * t); aspero = .55 + .45 * np.sin(2 * np.pi * f / 2 * t + 1.)
    n = np.fft.rfft(azar.standard_normal(len(t))); fr = np.arange(len(n)); n *= np.exp(-(np.log2(np.maximum(fr, 20) / 900) / .8) ** 2); n = unir(np.fft.irfft(n, len(t)))
    return duro(o, 1.6) * late * (.7 + .3 * aspero) + .35 * n * aspero * late

@sonido('kuroyama', 2, .9)
def aletazo():
    """las tapas de la espalda que se abren de golpe y las alas que salen"""
    return sala(sumar((_hueso(9, .05, 1.6), 0, .6), (_mazazo(88, 16, .4), 0, .8), (aire(.7, lambda t: 300 + 900 * np.exp(-t * 6), .9, lambda t: cae(t, 6., .03)), .02, .8)), .7, .22, 3200)


# ---- guardar

def guardar(ruta, x, nivel, repite):
    x = np.atleast_2d(np.asarray(x, float))
    if not repite:
        x = signal.sosfilt(signal.butter(2, 28, 'high', fs=SR, output='sos'), x)
        fuerte = np.max(np.abs(x)); hasta = np.nonzero(np.max(np.abs(x), 0) > fuerte * .0025)[0][-1] + 1  # sin cola muda
        x = x[:, :hasta]; n = min(int(SR * .012), x.shape[1] // 4); x[:, -n:] *= np.linspace(1, 0, n)
    sr = SR
    if x.shape[0] == 2:  # los ambientes no tienen nada tan agudo: así pesan menos
        sr = 32000; x = signal.resample(x, int(x.shape[1] * sr / SR), axis=1)
    x = x * nivel * .92 / np.max(np.abs(x))
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with wave.open(ruta, 'wb') as w:
        w.setnchannels(x.shape[0]); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes((x.T * 32767).astype('<i2').tobytes())


if __name__ == '__main__':
    aca = os.path.dirname(os.path.abspath(__file__))
    for nombre in sys.argv[1:] or FAMILIAS:
        f, carpeta, cuantas, nivel, repite = FAMILIAS[nombre]
        for i in range(cuantas):
            azar = np.random.default_rng([zlib.crc32(nombre.encode()), i])  # rehacer uno no cambia los demás
            guardar(os.path.join(aca, carpeta, f'{nombre}_{i + 1}.wav'), f(), nivel, repite)
        print(nombre, cuantas)
