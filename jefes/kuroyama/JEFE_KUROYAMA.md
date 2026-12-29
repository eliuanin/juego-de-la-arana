# Jefe: Kuroyama, el que Nunca Cayó

El escarabajo, sexto en modelarse. Un escarabajo rinoceronte japonés luchador de sumo: enorme, tranquilo y noble. Pedido por DrSaper: que sea un sumo, con el abanico del árbitro y el cordón, y azul. El resto del aspecto lo propuso Claude en el boceto que le gustó.

Por ahora es solo el modelo: no pelea. Tiene estatua y portal en la cueva, que lleva a `juego/jefes/kuroyama/ver_kuroyama.tscn`, en su ring (1, el pisotón; 2, le pone o le saca el delantal). Al programar la pelea, el portal pasa a apuntar a ella y se le suman `jefe` y `rota` (`estatua_kuroyama_rota.glb`, ya hecha).

## Archivos
- `kuroyama.blend`: para Blender. Tiene el borde de tinta, luz y cámara. El delantal viene escondido: mostrarlo y esconder `flecos` para verlo de gala.
- `kuroyama.glb`: el mismo que `juego/jefes/kuroyama/kuroyama.glb`. 207 mil triángulos (casi el doble que los otros jefes; todavía no se midió en la pelea), 80 huesos, dos texturas y las animaciones `reposo` (6 s, en bucle) y `pisoton` (3,3 s).
- `fuentes/`: `python3 armar_kuroyama.py CARPETA` rehace todo en unos 20 segundos (`pip install bpy numpy scipy scikit-image opencv-python-headless`). Las formas están en `piezas_kuroyama.py`, los colores en `pintura_kuroyama.py` y los movimientos en `movimientos_kuroyama.py`. Usa `formas.py` de la mantis. Después hay que copiar el `.glb` al juego.
- `fuentes/capturar_kuroyama.gd`: fotos con el estilo del juego.

En Blender mira hacia -Y; en Godot, hacia +Z. El origen está en el piso. Mide unas 10 de alto con el cuerno. El tamaño es `ESCALA`, en `piezas_kuroyama.py`.

## Mallas
- `cuerpo` (coraza, cabeza, cuernos y patas), `vientre`, `ojos`, `pelos` (bigote, flequillo del cuello y antenas).
- `elitros`: las dos tapas de la espalda. Cada una tiene su hueso y se puede abrir. Abajo no hay alas todavía.
- `faja`, `soga` (el cordón con su moño), `papeles` (los rayos de papel) y `gunbai` (el abanico).
- `flecos`, para pelear, o `delantal`, para la entrada: nunca los dos juntos. Con el delantal los papeles se achican. Lo cambia `de_gala` en `modelo_kuroyama.gd`.

## Huesos
- `raiz`, `cadera`, `panza` (la barriga, para que tiemble), `lomo`, `pecho`, `cabeza`, `mandibula`, `bigote1` y `bigote2`, `antena`, `elitro` (`_L/R`)
- Piernas: `muslo`, `canilla`, `pie`, `garra`. Brazos del medio: `brazo2`, `antebrazo2`, `mano2`, `garra2`. Brazos de adelante: `brazo`, `antebrazo`, `mano`, `garra1`. Todos con `_L/R`; `L` es la izquierda de él (+X).
- `abanico` (cuelga de `mano_R`), `borla1`, `borla2`
- Tela: `fleco1` a `fleco11`, `papel1a` y `papel1b` hasta el 5, `pano11` a `pano33` (fila y columna), `lazo1`, `lazo2`, `punta1` y `punta2` (`_L/R`)

En las animaciones los pies quedan clavados y las manos del medio siguen a las rodillas (`clave`, en `movimientos_kuroyama.py`).

## El ring
`juego/terrarios/arena_kuroyama.tscn`, con `juego/terrarios/kuroyama/`. Las piezas salen de `terrario/fuentes/kuroyama`: `python3 pintura.py juego/terrarios/kuroyama` y `python3 ring.py juego/terrarios/kuroyama [pieza ...]`.
- De verdad es la pecera de un escarabajo de pelea, en una galería de verano: la armó el chico que lo cuida, con palitos de helado y tapitas de gaseosa. En la planilla del vidrio hay quince círculos blancos, sus quince victorias.
- La arcilla está en y = 0 y el fondo de la pecera en y = -4 (`PISO`). `RING` (15) es hasta la paja, y `TRONCO` (18,5) hasta el filo. `hasta_la_paja()` y `en_el_ring()` son para la pelea. La paja no tiene choque.
- La araña se cuelga del techito y de las cuatro borlas, y si cae del ring vuelve trepando el tronco. Para trepar: dos ramas, tres rincones de troncos y hongos repisa.
- El tronco lleva el dato `grande`: se aclara solo cuando de verdad tapa a la araña.
- Fotos: `juego/pruebas/capturar_arena_kuroyama.gd`. Prueba: `juego/pruebas/probar_arena_kuroyama.gd`.

## Prueba
`godot --headless --path juego --script res://jefes/kuroyama/pruebas/probar_modelo_kuroyama.gd`
