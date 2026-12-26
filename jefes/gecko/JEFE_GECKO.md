# Jefe: Yamori, el Último Centinela

Cuarto jefe, elegido por DrSaper: un gecko soldado que sigue de guardia porque nadie le avisó que la guerra terminó. Lleva el casco de su general y, en la punta de la cola, el farol con el que pelea.

Está en el juego desde la v1.52 (`juego/jefes/gecko/`, `juego/terrarios/pelea_gecko.tscn`), con su portal en la cueva y todavía sin estatua: camina por el piso, las paredes y el techo.

## Archivos
- `gecko.glb`: el modelo. 115 mil triángulos, 32 huesos, dos texturas y las animaciones: `reposo` (6 s, en bucle), dos poses quietas para mirar la fase 2, `acecho` y `cola_suelta`, y los movimientos del juego (`fuentes/movimientos_gecko.py`).
- `gecko.blend`: para Blender.
- `gecko_vistas.jpg` y `gecko_fase2.jpg`: capturas en Godot con el estilo cómic del juego.
- `fuentes/`: el código que lo genera. `python3 armar_gecko.py CARPETA` rehace todo en medio minuto. Las formas están en `piezas_gecko.py`, los colores en `pintura_gecko.py`. Usa `formas.py` de la mantis.
- `fuentes/capturar_gecko.gd` y `capturar_fase2_gecko.gd`: las fotos. Leen el `.glb` directo, sin importarlo al juego.

En Blender mira hacia -Y; en Godot, hacia +Z. El origen está en el piso. Está hecho en la medida del juego, con escala 1. El tronco se alarga al final (`LARGO` en `piezas_gecko.py`).

Pedido por DrSaper: mirada enojada y no triste (el párpado baja del lado del hocico), más distancia entre las patas de adelante y las de atrás, y los dedos de atrás apuntando para adelante. La bolita de la punta de la cola (`R_BOLA`) es idea suya: hace de tope para que el farol no se salga.

## Mallas
- `cuerpo` (termina en el muñón) y `ojos`, aparte para encenderlos.
- `cola` y `soga_cola` (el anillo donde se corta), `farol` y `papel` (lo que se enciende). Son lo que queda peleando solo en la fase 2.
- `armadura` (lomo y hombreras) y `casco`, que se le caen.

## Huesos
- `raiz`, `cadera`, `lomo`, `pecho`, `cuello`, `cabeza`, `mandibula`, `yelmo` (el casco)
- `cola0` (el muñón), `cola1` a `cola7`, `soga` y `cuelga` (el farol)
- `brazo`, `antebrazo`, `mano`, `muslo`, `canilla`, `pie` y `hombrera`, `_L/R`

`L` es la izquierda del gecko (+X).

## Elegido por Claude, sin confirmar
El kanji del farol (守, guardar), los remiendos, la media luna quebrada, el cordón del lomo, las rayitas que cuentan las noches de guardia, el tamaño y las bandas del cuerpo.
