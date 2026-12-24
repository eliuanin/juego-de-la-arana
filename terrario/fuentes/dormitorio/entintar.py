"""Junta lo horneado y lo pasa a comic oscuro: la luz queda en pocos escalones de borde duro, con su color.
Uso: python entintar.py CARPETA_CRUDO CARPETA_SALIDA (lo crudo lo deja dormitorio.py)"""
import sys, numpy as np
from PIL import Image
crudo, sal = sys.argv[1:3]
EXPO = 1.9                                              # cuanto se aclara todo; el cuarto tiene que quedar mas oscuro que la pecera
CORTES = np.array([.045, .11, .25, .60])                # entre un tono de luz y el siguiente
TONOS = np.array([.035, .085, .19, .40, .72])
BORDE = .10                                             # ancho del paso entre tonos (0 = filo)


def suave(a, k):
    for eje in (0, 1):
        n = np.zeros_like(a); p = np.exp(-.5*(np.arange(-4, 5)/k)**2); p /= p.sum()
        for i, w in zip(range(-4, 5), p): n += w*np.roll(a, i, eje)
        a = n
    return a


for nombre in ('Caja', 'Cosas'):
    C, E, L = (np.load(f'{crudo}/{nombre}_{k}.npy').astype('f4') for k in ('color', 'brillo', 'luz'))
    L = suave(suave(L, 1.6), 1.6) if nombre == 'Caja' else suave(L, 1.4); q = len(C)//len(L)
    L = np.stack([np.asarray(Image.fromarray(L[..., i]).resize(C.shape[1::-1], Image.BICUBIC)) for i in range(3)], -1).clip(1e-5)*EXPO
    lum = L@np.array([.3, .5, .2], 'f4'); x = np.log(lum)
    t = np.full_like(lum, TONOS[0])
    for c, a, b in zip(np.log(CORTES), TONOS, TONOS[1:]): t += (b-a)*np.clip((x-c)/BORDE+.5, 0, 1)
    tinte = L/lum[..., None]; tinte = 1+(tinte-1)*.85    # apenas menos color que en la luz real
    r = C*tinte.clip(0)*t[..., None]
    r += np.array([.0022, .0030, .0055])*(1-t[..., None])       # lo mas negro tira a azul
    e = E.max(-1) > .02; r[e] = np.maximum(C[e]*.80, r[e])       # lo que alumbra va plano
    s = np.where(r <= .0031308, r*12.92, 1.055*np.maximum(r, 1e-6)**(1/2.4)-.055)
    Image.fromarray((s.clip(0, 1)*255+.5).astype('uint8')[::-1]).save(f'{sal}/{nombre.lower()}.png')
    print(nombre, 'luz (percentiles)', np.percentile(lum[::4, ::4], [10, 30, 50, 70, 90, 98]).round(3))
