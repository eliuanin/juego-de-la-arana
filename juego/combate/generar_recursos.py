"""Genera la textura de paja. Uso: python generar_recursos.py (desde juego/combate; necesita pillow)"""
import random
from PIL import Image, ImageDraw
random.seed(2)

im = Image.new('RGB', (512, 512), '#cf9a45'); d = ImageDraw.Draw(im)
for _ in range(2600):
    x, y, l = random.randint(-10, 522), random.randint(-60, 512), random.uniform(40, 130)
    c = random.choices(['#b57c34', '#dcae58', '#ecc877', '#c48b3c', '#8f5a2c'], [25, 30, 20, 20, 5])[0]
    d.line([x, y, x+random.uniform(-9, 9), y+l], fill=c, width=random.randint(3, 6))
im.save('muneco/paja.png')
