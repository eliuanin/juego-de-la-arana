"""Genera los sonidos de la telaraña. Uso: python generar.py (desde juego/arana/sonidos)"""
import array, math, random, wave
random.seed(5); SR = 44100; e = math.exp
def guardar(nombre, x):
    m = max(map(abs, x))
    with wave.open(nombre, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(array.array('h', [int(v/m*.8*32767) for v in x]).tobytes())
def silbido(n, f0, f1, q):
    """ruido que pasa por un filtro que barre de f0 a f1"""
    a = b = 0; s = []
    for i in range(n):
        f = 2*math.sin(math.pi*f0*(f1/f0)**(i/n)/SR); a += f*b; b += f*(random.uniform(-1, 1)-a-q*b); s.append(b)
    m = max(map(abs, s)); return [v/m for v in s]
n = int(SR*.20); g = silbido(n, 900, 6500, .35)
guardar('tirar.wav', [g[i]*min(i/SR/.012, 1)*e(-i/SR*15) for i in range(n)])
n = int(SR*.16); g = silbido(n, 2600, 500, .6)
guardar('pegar.wav', [(g[i]*.8+math.sin(2*math.pi*(130*i/SR+2*(1-e(-i/SR*60)))))*e(-i/SR*32) for i in range(n)])
