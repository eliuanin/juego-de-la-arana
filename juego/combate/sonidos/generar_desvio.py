"""Genera los sonidos del desvío, la guardia y la carga completa. Uso: python generar_desvio.py (desde juego/combate/sonidos)"""
import array, math, random, wave
random.seed(7); SR = 44100; e = math.exp

def guardar(nombre, x):
    m = max(map(abs, x))
    with wave.open(nombre, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(array.array('h', [int(v/m*.85*32767) for v in x]).tobytes())

def metal(i, tonos, apagado):
    """varios tonos que no combinan entre sí, como una hoja de acero; los agudos se apagan antes"""
    t = i/SR
    return sum(a*math.sin(2*math.pi*f*t)*e(-t*apagado*(1+f/6000)) for f, a in tonos)

n = int(SR*.70)   # desvío: agudo, limpio y largo
guardar('desvio.wav', [metal(i, [(2130, 1), (2154, .7), (3470, .8), (5210, .6), (7380, .4)], 5) + 1.6*random.uniform(-1, 1)*e(-i/SR*220) for i in range(n)])
n = int(SR*.22)   # guardia: sordo y corto
guardar('guardia.wav', [metal(i, [(210, 1.2), (480, .8), (890, .4)], 26) + .7*random.uniform(-1, 1)*e(-i/SR*120) for i in range(n)])
n = int(SR*.45)   # carga completa: dos notas limpias que suben, sin el golpe del desvío
guardar('cargada.wav', [min(i/SR/.02, 1)*(metal(i, [(880, 1), (1760, .4)], 9) + (metal(i - int(SR*.07), [(1320, 1), (2640, .4)], 8) if i > SR*.07 else 0)) for i in range(n)])
