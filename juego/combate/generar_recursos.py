"""Genera los sonidos y la textura de paja. Uso: python generar_recursos.py (desde juego/combate; necesita pillow)"""
import array, math, random, wave
from PIL import Image, ImageDraw
random.seed(2); SR = 44100; e = math.exp

def guardar(nombre, x):
    m = max(map(abs, x))
    with wave.open(nombre, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(array.array('h', [int(v/m*.85*32767) for v in x]).tobytes())

def banda(n, bajo, alto):
    """ruido entre dos frecuencias"""
    ka, kb = 1-e(-2*math.pi*alto/SR), 1-e(-2*math.pi*bajo/SR); a = a2 = b = 0; s = []
    for _ in range(n):
        a += ka*(random.uniform(-1, 1)-a); a2 += ka*(a-a2); b += kb*(a2-b); s.append(a2-b)
    m = max(map(abs, s)); return [v/m for v in s]

n = int(SR*.24); g, f = banda(n, 900, 4000), banda(n, 3000, 9000)      # corte en el aire
guardar('sonidos/corte.wav', [g[i]*e(-((i/SR-.07)/.035)**2) + .5*f[i]*e(-((i/SR-.09)/.03)**2) for i in range(n)])
n = int(SR*.32); g, f = banda(n, 400, 3000), banda(n, 2500, 9000)      # golpe seco en paja
guardar('sonidos/golpe.wav', [math.sin(2*math.pi*(70*i/SR+4*(1-e(-i/SR*40))))*e(-i/SR*17) + .8*g[i]*e(-i/SR*38) + .3*f[i]*e(-i/SR*20) for i in range(n)])

im = Image.new('RGB', (512, 512), '#cf9a45'); d = ImageDraw.Draw(im)
for _ in range(2600):
    x, y, l = random.randint(-10, 522), random.randint(-60, 512), random.uniform(40, 130)
    c = random.choices(['#b57c34', '#dcae58', '#ecc877', '#c48b3c', '#8f5a2c'], [25, 30, 20, 20, 5])[0]
    d.line([x, y, x+random.uniform(-9, 9), y+l], fill=c, width=random.randint(3, 6))
im.save('muneco/paja.png')
