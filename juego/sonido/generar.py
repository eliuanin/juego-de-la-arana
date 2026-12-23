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


# ---- escorpión

@sonido('escorpion', 6, .5)
def escorpion_paso():
    def una():
        b = al(.85, 1.15)
        return sumar((modos(.12, [(330 * b, 1, 50), (720 * b, .6, 75), (1350 * b, .35, 110)]), 0, .6), (aire(.2, 1900, .8, lambda t: cae(t, 24, .006)), 0, .2), (_trompada(60, 30, .15), 0, .5))
    return _patitas(una, .07)

def _cascabel(d, ritmo0, ritmo1):
    s = np.zeros(int(SR * (d + .1))); en = 0.
    while en < d:
        p = en / d; g = granos(.012, 5, 1700, 5200, 330) * (np.sin(np.pi * min(p * 1.15, 1)) ** .6 + .05) * al(.6, 1)
        i = int(en * SR); s[i:i + len(g)] += g[:len(s) - i]; en += 1 / (ritmo0 + (ritmo1 - ritmo0) * p) * al(.85, 1.15)
    return s

@sonido('escorpion', 4, .6)
def escorpion_amenaza():
    """frota las patas y sisea: va a atacar"""
    d = al(.42, .55)
    return sala(sumar((_cascabel(d, 34, 74), 0, .8), (aire(d, lambda t: 2400 + 3400 * t, .5, lambda t: np.sin(np.pi * np.minimum(t / d, 1)) ** 2), 0, .16)), .3, .15)

@sonido('escorpion', 3, .8)
def escorpion_pinza():
    b = al(.9, 1.1); chas = lambda k: modos(.18, [(900 * b * k, 1, 48), (1720 * b * k, .8, 60), (2900 * b * k, .5, 80)]) + .8 * np.pad(banda(ruido(.02), 2000) * cae(T(.02), 220, .0004), (0, int(SR * .18) - int(SR * .02)))
    return sala(sumar((aire(.25, lambda t: 500 + 1700 * lomo(t, .07, .04), .7, lambda t: lomo(t, .07, .045)), 0, .5), (chas(1.), .085, .6), (chas(.82), .102, .35), (_trompada(85, 26, .2), .085, .6)), .3, .15)

@sonido('escorpion', 2, .95)
def escorpion_tenaza():
    s = [(aire(.3, lambda t: 300 + 1500 * lomo(t, .08, .05), .8, lambda t: lomo(t, .08, .055)), 0, .6), (_trompada(58, 12), .09, .9)]
    for en, k in ((.09, .7), (.105, .8)): s.append((modos(.3, [(640 * k, 1, 26), (1230 * k, .8, 36), (2300 * k, .5, 60)]), en, .6))
    s.append((granos(.14, 34, 700, 4000, 260, lambda n: azar.beta(1, 3, n)), .09, .6)); return sala(sumar(*s), .4, .18)

@sonido('escorpion', 3, .85)
def escorpion_cola():
    p = .11
    return sala(sumar((aire(.55, lambda t: 170 + 1100 * np.exp(-((t - p) / .07) ** 2), .85, lambda t: lomo(t, p, .06) + .2 * lomo(t, p + .15, .1)), 0, .85),
                      (tono(curva(.5, (0, 50), (.25, 105), (1, 40))) * lomo(T(.5), p, .09), 0, .55), (_cascabel(.16, 60, 40), .03, .3)), .4, .15)

@sonido('escorpion', 3, .85)
def escorpion_latigo():
    p = .1
    return sala(sumar((aire(.2, lambda t: 500 * 2 ** (t * 24), .5, lambda t: (t / p).clip(0, 1) ** 2 * (t < p)), 0, .3), (banda(ruido(.05), 1100) * cae(T(.05), 95, .0003), p, 1.), (_trompada(120, 34, .15), p, .5)), .6, .3, 8000)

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

@sonido('escorpion', 2, .8)
def escorpion_escarba():
    """la cola se mete en la arena y avanza por abajo"""
    d = 1.05; t = T(d); rumor = banda(ruido(d), 35, 150, 3)
    return sumar((unir(rumor) * np.minimum(t / .25, 1) * (.6 + .4 * np.sin(2 * np.pi * al(10, 13) * t)) * np.minimum((d - t) / .08, 1), 0, .9),
                 (aire(d, lambda t: 1300 + 900 * t, .9, lambda t: (.25 + .75 * t / d) * np.minimum((d - t).clip(0) / .08, 1)), 0, .2), (granos(d * .95, 110, 300, 2400, 190, lambda n: azar.beta(2, 1.2, n)), 0, .5))

@sonido('escorpion', 2, 1.)
def escorpion_pua():
    """el aguijón revienta el piso"""
    return sala(sumar((_trompada(50, 7, .8), 0, 1.), (granos(.4, 110, 250, 3200, 130, lambda n: azar.beta(1, 3.2, n)), 0, .8), (aire(.9, lambda t: 2400 - 1700 * t.clip(0, 1), .9, lambda t: cae(t, 5, .01)), .01, .22),
                      (modos(.3, [(700, 1, 24), (1370, .6, 34)]), .01, .3)), .6, .2)

@sonido('escorpion', 2, .95)
def escorpion_chillido():
    d = 1.; t = T(d); f = curva(d, (0, al(500, 580)), (.18, al(900, 1040)), (.5, al(760, 850)), (1, 330))
    voz = garganta(d, f, [(1500, 420, 1), (2900, 700, .9), (5200, 1400, .6)], .08, .7); grave = garganta(d, f / 4, [(420, 160, 1), (900, 300, .6)], .06, .2)
    return sala(sumar((unir(voz) * cae(t, 2.2, .03), 0, .6), (unir(grave) * cae(t, 2.6, .02), 0, .6), (_cascabel(d * .9, 60, 28), 0, .45)), .9, .3)

@sonido('escorpion', 2, .95)
def escorpion_quiebra():
    """se le corta una parte"""
    return sala(sumar((modos(.3, [(480, 1, 24), (910, .9, 32), (1660, .7, 45), (2700, .5, 60)]), 0, .7), (granos(.32, 90, 500, 5000, 210, lambda n: azar.beta(1, 2.2, n)), 0, .9), (_trompada(62, 13), 0, .8),
                      (aire(.4, lambda t: 1500 * np.exp(-t * 3), .8, lambda t: cae(t, 9)), .05, .25), (_trompada(75, 22, .3), .52, .5)), .5, .2)

@sonido('escorpion', 1, 1.)
def escorpion_muerte():
    d = 1.9; t = T(d); f = curva(d, (0, 700), (.1, 880), (.55, 400), (1, 110))
    voz = garganta(d, f, [(1200, 400, 1), (2500, 700, .8), (4300, 1300, .4)], .12, .8)
    return sala(sumar((unir(voz) * cae(t, 1.7, .02), 0, .7), (_cascabel(2., 60, 8), .1, .6), (_trompada(44, 6, .9), 1.55, 1.), (aire(1., 1500, 1., lambda t: cae(t, 4, .02)), 1.55, .2), (granos(.5, 50, 300, 2400, 150, lambda n: azar.beta(1, 2.5, n)), 1.55, .7)), 1.1, .3)

@sonido('escorpion', 4, .45)
def cria():
    s = []; en = 0
    for _ in range(azar.integers(2, 5)):
        d = al(.035, .06); f = al(2300, 3300); n = int(SR * d); s.append((tono(np.linspace(f, f * al(1.2, 1.5), n)) * np.hanning(n) * signal.square(2 * np.pi * 140 * T(d)[:n], .6), en, .6)); en += d + al(.015, .04)
    return sumar(*s, (granos(en, 14, 2500, 6000, 420), 0, .3))

@sonido('escorpion', 3, .6)
def cria_muere():
    d = .16; n = int(SR * d); return sumar((tono(np.linspace(al(2700, 3200), 900, n)) * cae(T(d)[:n], 15), 0, .4), (granos(.09, 30, 1200, 5200, 330, lambda n: azar.beta(1, 2.5, n)), .02, .9), (_trompada(130, 40, .12), .02, .5))


# ---- sapo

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

@sonido('sapo', 4, .75)
def sapo_croa():
    d = al(.55, .8); return sala(sumar((_croar(d, al(66, 76), al(88, 100), al(20, 26)), 0, 1.), (tono(np.full(int(SR * d), 75.)) * np.sin(np.pi * T(d) / d), 0, .14)), .9, .25, 3000)

@sonido('sapo', 1, 1.)
def sapo_furia():
    return sala(sumar((_croar(1.5, 58, 120, 17, 1.25), 0, 1.), (_croar(1.5, 87, 176, 17, 1.5), 0, .4), (_taiko(1.8, 50, 2.6), .02, .8), (aire(1.5, 700, 1., lambda t: np.sin(np.pi * (t / 1.5).clip(0, 1)) ** 2), 0, .12)), 1.4, .3, 4000)

@sonido('sapo', 3, .8)
def sapo_lengua():
    f0 = al(.9, 1.1)
    return sumar((tono(f0 * curva(.22, (0, 140), (.35, 620), (1, 380))) * cae(T(.22), 13, .006), 0, .5), (aire(.36, lambda t: f0 * (700 + 2300 * lomo(t, .1, .06)), .7, lambda t: lomo(t, .09, .055)), 0, .55),
                 (granos(.12, 16, 500, 2000, 130), 0, .6), (banda(ruido(.02), 800, 5000) * cae(T(.02), 200), 0, .5))

@sonido('sapo', 2, .85)
def sapo_agarra():
    return sumar((_trompada(90, 22, .25), 0, .6), (aire(.35, lambda t: 500 + 1500 * np.exp(-t * 16), .7, lambda t: cae(t, 12)), 0, .5), (granos(.28, 34, 350, 1700, 110), 0, .7), (tono(curva(.3, (0, 420), (1, 160))) * cae(T(.3), 10, .02), .04, .25))

@sonido('sapo', 2, .85)
def sapo_salta():
    return sumar((_croar(.35, 95, 130, 30), 0, .45), (aire(.9, lambda t: 220 + 900 * lomo(t, .28, .16), .9, lambda t: lomo(t, .25, .14)), .05, .7), (_trompada(55, 13), .1, .9), (granos(.25, 40, 200, 1500, 120, lambda n: azar.beta(1, 2.5, n)), .1, .5))

@sonido('sapo', 2, 1.)
def sapo_cae():
    """toda la mole contra la tierra"""
    t = T(1.8)
    return sala(sumar((duro(tono(38 + 95 * np.exp(-t * 9)) * cae(t, 3.4, .003), 4), 0, 1.), (_taiko(1.6, 47, 3), 0, .55), (granos(.7, 130, 150, 2200, 95, lambda n: azar.beta(1, 3.5, n)), .01, .8),
                      (aire(1.5, lambda t: 1500 * np.exp(-t * 1.6) + 200, 1., lambda t: cae(t, 3.6, .02)), .01, .28)), 1.3, .28, 3000)

@sonido('sapo', 2, .8)
def sapo_infla():
    d = .7; t = T(d)
    return sumar((aire(d, lambda t: 350 + 900 * t / d, .6, lambda t: np.sin(np.pi * (t / d).clip(0, 1)) ** .8), 0, .4), (tono(curva(d, (0, 62), (1, 165)) * (1 + .02 * np.sin(2 * np.pi * 26 * t))) * np.sin(np.pi * t / d) ** .6, 0, .6),
                 (granos(d * .9, 36, 350, 1100, 90, lambda n: azar.beta(2, 1.3, n)), 0, .45))

@sonido('sapo', 2, .7)
def sapo_desinfla():
    d = .9; t = T(d)
    return sumar((aire(d, lambda t: 1500 * np.exp(-t * 1.8), .6, lambda t: cae(t, 3.2, .03) * (.7 + .3 * np.sin(2 * np.pi * 27 * t))), 0, .5), (unir(garganta(d, curva(d, (0, 150), (1, 48)), [(330, 120, 1), (800, 260, .5)], .07, .4)) * cae(t, 3., .02), 0, .5))

@sonido('sapo', 3, .95)
def sapo_rebota():
    """el corte rebota en la panza inflada"""
    t = T(.7); f = al(92, 104)
    return sala(sumar((tono(f * (1 + .55 * np.exp(-t * 14) + .06 * np.sin(2 * np.pi * 13 * t) * np.exp(-t * 4))) * cae(t, 5.5), 0, .9), (tono(2.1 * f * (1 + .5 * np.exp(-t * 14))) * cae(t, 9), 0, .35), (banda(ruido(.06), 300, 2500) * cae(T(.06), 70), 0, .5)), .6, .2)

@sonido('sapo', 1, .95)
def sapo_traga():
    g = lambda d, a, b: tono(curva(d, (0, a), (.5, b), (1, a * .6))) * np.sin(np.pi * T(d) / d)
    return sala(sumar((g(.2, 170, 90), 0, .7), (g(.32, 95, 230), .2, .9), (granos(.5, 40, 250, 1200, 90), .02, .6), (aire(.6, 480, .7, lambda t: lomo(t, .28, .16)), 0, .35), (_trompada(48, 9, .6), .45, .8)), .7, .3, 1600)

@sonido('sapo', 1, 1.)
def sapo_escupe():
    return sala(sumar((_croar(.6, 80, 145, 13, 1.3), 0, .7), (aire(.7, lambda t: 500 + 1800 * lomo(t, .16, .1), .8, lambda t: lomo(t, .15, .1)), 0, .6), (granos(.45, 60, 350, 1900, 110, lambda n: azar.beta(1.3, 2, n)), .05, .7), (_trompada(55, 10, .6), .1, .9)), .7, .2)

@sonido('sapo', 1, 1.)
def sapo_muerte():
    return sala(sumar((_croar(1.7, 105, 40, 15, 1.1), 0, .9), (_taiko(1.8, 60, 3), 1.25, .5), (_taiko(1.8, 54, 3), 1.6, .65), (_taiko(2.6, 52, 2.), 2.1, 1.), (granos(.7, 80, 150, 1600, 95, lambda n: azar.beta(1, 3, n)), 2.1, .6)), 1.8, .3, 3000)

@sonido('sapo', 1, .55, repite=True)
def estomago():
    """adentro de la panza: el corazón, los jugos y todo apagado"""
    d = 6.; s = [(np.zeros(int(SR * d)), 0, 1.)]
    for i in range(6):
        for en, v in ((0, 1.), (.24, .7)): s.append((_trompada(42, 13, .35), i + en, v))
    for _ in range(46):
        k = al(.05, .16); f = al(110, 420); n = int(SR * k); s.append((tono(np.linspace(f, f * al(1.3, 2.4), n)) * np.hanning(n), al(0, d - .2), al(.08, .35)))
    return sumar(*s)[:int(SR * d)] + _vuelta(aire(d + .5, 190, .8, .09), .5)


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
