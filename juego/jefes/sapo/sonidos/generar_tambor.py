"""Genera los golpes del tambor del sapo. Uso: python generar_tambor.py (desde juego/jefes/sapo/sonidos)"""
import array, math, random, wave
random.seed(3); SR = 44100; e = math.exp

def guardar(nombre, x):
    m = max(map(abs, x))
    with wave.open(nombre, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(array.array('h', [int(v/m*.9*32767) for v in x]).tobytes())

def taiko(largo, tono, cola):
    """cuero grande: el tono baja al soltarse, con un golpe seco de palma al principio"""
    fase, ruido, x = 0., 0., []
    for i in range(int(SR*largo)):
        t = i/SR; fase += 2*math.pi*tono*(1+.7*e(-t*28))/SR; ruido += .12*(random.uniform(-1, 1)-ruido)
        x.append(min(t/.002, 1)*(math.sin(fase)*e(-t*cola) + .45*math.sin(fase*1.59)*e(-t*cola*2.2) + .2*math.sin(fase*2.9)*e(-t*18) + 2.2*ruido*e(-t*55)))
    return x
guardar('tambor.wav', taiko(1.1, 74, 4.5))
guardar('tambor_doble.wav', taiko(1.6, 56, 3.2))
