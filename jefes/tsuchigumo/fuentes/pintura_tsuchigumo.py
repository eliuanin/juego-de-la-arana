"""La textura de la tsuchigumo, una sola imagen: arriba los colores lisos, abajo la hoja de la katana y la trenza del mango."""
import numpy as np
from PIL import Image, ImageDraw
import piezas_tsuchigumo as Z

TAM = 1024
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def textura(ruta):
    im = Image.new('RGB', (TAM, TAM), rgb(Z.COLORES['piel'])); d = ImageDraw.Draw(im); a, b = TAM // 8, TAM // 16
    for i, n in enumerate(Z.NOMBRES): d.rectangle((i % 8 * a, i // 8 * b, (i % 8 + 1) * a - 1, (i // 8 + 1) * b - 1), fill=rgb(Z.COLORES[n]))
    # la hoja: v 0..0.5 desde abajo. Filo claro, línea de temple irregular, plano, arista y lomo
    x = np.linspace(0, 1, TAM); t = Z.PUNTA_T + x * (5.72 - Z.PUNTA_T)
    temple = .30 + .045 * np.sin(t * 7.3) + .028 * np.sin(t * 17.0 + 1) + .012 * np.sin(t * 41)
    H = TAM // 2; k = np.clip((np.linspace(1, 0, H) * .5 - .02) / .46, 0, 1)[:, None] * np.ones(TAM)      # fila de arriba = v .5 = lomo
    hoja = np.zeros((H, TAM, 3))
    def pon(m, h): hoja[m] = rgb(h)
    pon(k >= 0, '8c97a8'); pon(k < temple, 'e4ecf7'); pon(k < temple - .06, 'eef4fc'); pon(k < .06, 'a9e6f5')
    pon(k > .62, '77839a'); pon((k > .66) & (k < .70), 'e4ecf7'); pon(k >= .70, '3d4454'); pon(k > .96, '2a303c')
    im.paste(Image.fromarray(hoja.astype(np.uint8)), (0, TAM - H))
    # la trenza: v 0.52..0.75, rombos de piel de raya entre las cintas negras
    y0, y1 = int(TAM * (1 - .75)), int(TAM * (1 - .52)); h = y1 - y0 + 8
    u = np.linspace(0, 1, TAM)[None, :] * np.ones((h, 1)); a_ = (np.linspace(1 + 4 / h, -4 / h, h)[:, None] * np.ones(TAM)) * 2 * np.pi
    xx = np.abs(np.cos(a_)); v = u * 2.97 / .37; rombo = np.abs((v % 1) - .5) * 2 + xx * 1.25
    cinta = (rombo > .82) | (np.abs(np.sin(a_)) < .45)
    m = np.zeros((h, TAM, 3)); m[:] = rgb('635e5a'); m[((u * 300).astype(int) + (a_ * 20).astype(int)) % 3 == 0] = rgb('7a746f')
    m[cinta] = rgb('121016'); m[cinta & (((v * 6 + xx * 5).astype(int)) % 2 == 1)] = rgb('24212b')
    im.paste(Image.fromarray(m.astype(np.uint8)), (0, y0 - 4))
    im.save(ruta); return ruta
