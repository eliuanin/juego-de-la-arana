# Jefe: Kuroyama, el que Nunca Cayó

El escarabajo, sexto en modelarse. Un escarabajo rinoceronte japonés luchador de sumo: enorme, tranquilo y noble. Pedido por DrSaper: que sea un sumo, con el abanico del árbitro y el cordón, y azul. El resto del aspecto lo propuso Claude en el boceto que le gustó.

Pelea en sus dos fases (la segunda, desde la v2.42): `juego/terrarios/pelea_kuroyama.tscn`, por su portal de la cueva. Para mirar solo el modelo, `ver_kuroyama.tscn` con F6 (1, el pisotón; 2, le pone o le saca el delantal). Falta: el final de los tres empujones, la muerte, el premio y conectar la estatua rota (`jefe` y `rota` en el portal).

## Archivos
- `kuroyama.blend`: para Blender, con `reposo` y `pisoton` (los movimientos de la pelea están en el `.glb`). Las alas de la fase 2 vienen escondidas. Tiene el borde de tinta, luz y cámara. El delantal viene escondido: mostrarlo y esconder `flecos` para verlo de gala.
- `kuroyama.glb`: el mismo que `juego/jefes/kuroyama/kuroyama.glb`. 112 mil triángulos (eran 226 mil hasta la v2.43 y se trababa: cuánto queda de cada malla está en `LIVIANO`, en `armar_kuroyama.py`; huesos y tela se calculan a 60 por segundo), 89 huesos, dos texturas y las animaciones: `reposo`, `pisoton` y las de la pelea.
- `fuentes/`: `python3 armar_kuroyama.py CARPETA` rehace todo en unos 20 segundos (`pip install bpy numpy scipy scikit-image opencv-python-headless`). Las formas están en `piezas_kuroyama.py`, los colores en `pintura_kuroyama.py` y los movimientos en `movimientos_kuroyama.py`. Usa `formas.py` de la mantis. Después hay que copiar el `.glb` al juego.
- `fuentes/capturar_kuroyama.gd`: fotos con el estilo del juego.

En Blender mira hacia -Y; en Godot, hacia +Z. El origen está en el piso. Mide unas 10 de alto con el cuerno. El tamaño es `ESCALA`, en `piezas_kuroyama.py`.

## Mallas
- `cuerpo` (coraza, cabeza, cuernos y patas), `vientre`, `ojos`, `pelos` (bigote, flequillo del cuello y antenas).
- `elitros`: las dos tapas de la espalda. Cada una tiene su hueso y se puede abrir. Abajo están las `alas` con sus `venas`, y la `estela`, que es lo que se ve cuando aletean rápido. En la fase 1 están escondidas.
- `faja`, `soga` (el cordón con su moño), `papeles` (los rayos de papel) y `gunbai` (el abanico).
- `flecos`, para pelear, o `delantal`, para la entrada: nunca los dos juntos. Con el delantal los papeles se achican. Lo cambia `de_gala` en `modelo_kuroyama.gd`.

## Huesos
- `raiz`, `cadera`, `panza` (la barriga, para que tiemble), `lomo`, `pecho`, `cabeza`, `mandibula`, `bigote1` y `bigote2`, `antena`, `elitro` (`_L/R`)
- Piernas: `muslo`, `canilla`, `pie`, `garra`. Brazos del medio: `brazo2`, `antebrazo2`, `mano2`, `garra2`. Brazos de adelante: `brazo`, `antebrazo`, `mano`, `garra1`. Todos con `_L/R`; `L` es la izquierda de él (+X).
- Alas: `ala1`, `ala2`, `estela1`, `estela2` (`_L/R`). `zumbido` no mueve nada: guarda en su lugar cuánto están desplegadas (X) y cuánto zumban, y `_batir` en `modelo_kuroyama.gd` las aletea.
- `abanico` (cuelga de `mano_R`), `borla1`, `borla2`
- Tela: `fleco1` a `fleco11`, `papel1a` y `papel1b` hasta el 5, `pano11` a `pano33` (fila y columna), `lazo1`, `lazo2`, `punta1` y `punta2` (`_L/R`)

En las animaciones los pies quedan clavados y las manos del medio siguen a las rodillas (`clave`, en `movimientos_kuroyama.py`).

## La pelea (fase 1)

- `kuroyama.gd`: qué hace y cuándo, el terreno, las caídas, qué contesta si ella está trepada. Los números están arriba de todo.
- `combate_kuroyama.gd`: cada combo por dentro. `ataques_kuroyama.gd`: momentos, daños, alcances y cuándo elige cada uno. `tiro_kuroyama.gd`: la sal y la onda de viento.
- `fuentes/golpes_kuroyama.py`: los movimientos, como listas de poses con su segundo. Si se mueve el momento de un golpe, moverlo también en `ataques_kuroyama.gd`.
- Entre pose y pose no se frena (`pista`, en `golpes_kuroyama.py`): pasa con velocidad, sigue de largo después de pegar y las manos van en arco. Lo que toca el piso sí para en seco. Todo va a 60 cuadros por segundo, también en `kuroyama.glb.import`.
- Codos y rodillas doblan siempre para el mismo lado y nunca saltan (`ik`, en `movimientos_kuroyama.py`).
- Camina con tres vueltas que empiezan con el mismo pie: `camina`, `costado` y `pivota` (gira en el lugar). Si cambia el largo del paso, cambiar `ANDA` en `modelo_kuroyama.gd` o los pies patinan.
- Afuera del ring tampoco está a salvo (`_mirar_abajo`, `ESPERA_ABAJO`): primero la sal, que va por arriba del borde, y después `chupa`, el viento al revés que la mete adelante de él (`viento_chupa.gd`). Con F o un dash no se la lleva.
- Los golpes no miden el arma: cada uno llega hasta una distancia y un ángulo, así nunca pasan sin tocar.
- La entrada larga (v2.41, unos 10 s) está en `entrada_kuroyama.gd`: entra caminando de gala, da los dos pisotones, saluda hondo y se arranca el delantal, con cuatro tomas de cámara. El movimiento es `presenta`; si se mueve un momento, mover también `PISA`, `ARRANCA` y `CORTES`. El canal `dela` abre el delantal para adelante, para que no se hunda al agacharse. Al empezar de nuevo va solo la reverencia (`venia`). Prueba: `pruebas/probar_entrada_kuroyama.gd`.
- Prueba: `res://pruebas/probar_kuroyama.gd` (`-- golpes`, `terreno`, `techo`, `abajo`, `levante`, `caida`, `pelea`; de la fase 2 `cambio`, `golpes2`, `palanca`, `caza`, `viento`, `pelea2`, por separado y a la vez).

## La fase 2

A media vida (`CAMBIA_A`) se cae de verdad, se da vuelta solo, se mira la mano, se ríe, revolea el abanico al borde (`abanico_clavado.gd`) y saca las alas. Mientras tanto no le entra nada y la música se calla. Después pelea en seis patas.
- Combos (`CUANDO_2` y `COMBOS`, en `ataques_kuroyama.gd`): `arado`, `volteada`, `tren1` a `tren3` (cruza el ring tres veces), `ventarron` (aleteo que la arrastra y embestida), `peso_muerto` (vuela y se le tira encima siguiéndola con la sombra; al caer sale `ola_piso.gd`, que se salta) y `todo`, con menos de un cuarto de vida. Si está atrás suyo, o le tira un segundo hilo, `revuelo`.
- El rojo es la `palanca`: cuerno al piso y para arriba. Se salta, y queda con el cuerno clavado y el lomo servido para el remate. Si le da, la tira por el aire.
- Colgada del techo, de una pared o afuera del ring, la va a buscar volando (`caza`). Con F se lo frena.
- Mientras las alas zumban, no se le puede enganchar un hilo.
- El terreno sigue igual: cada parry lo corre y en el borde cae panza arriba.
- Movimientos: `fuentes/golpes_fase2_kuroyama.py`. Los nombres con 6 son los mismos de la fase 1, en seis patas. `SOLO=arado,tren1 python3 armar_kuroyama.py CARPETA` hace solo esos.
- Para probarla: `a_la_fase_2()` en `kuroyama.gd`.

## El ring
`juego/terrarios/arena_kuroyama.tscn`, con `juego/terrarios/kuroyama/`. Las piezas salen de `terrario/fuentes/kuroyama`: `python3 pintura.py juego/terrarios/kuroyama` y `python3 ring.py juego/terrarios/kuroyama [pieza ...]`.
- De verdad es la pecera de un escarabajo de pelea, en una galería de verano: la armó el chico que lo cuida, con palitos de helado y tapitas de gaseosa. En la planilla del vidrio hay quince círculos blancos, sus quince victorias.
- La arcilla está en y = 0 y el fondo de la pecera en y = -4 (`PISO`). `RING` (15) es hasta la paja, y `TRONCO` (18,5) hasta el filo. `hasta_la_paja()` y `en_el_ring()` son para la pelea. La paja no tiene choque.
- No hay techito sobre el ring: se sacó en la v2.36 porque molestaba. La araña se cuelga de la tapa, y si cae del ring vuelve trepando el tronco. Para trepar: dos ramas, tres rincones de troncos y hongos repisa.
- El tronco lleva el dato `grande`: se aclara solo cuando de verdad tapa a la araña.
- Fotos: `juego/pruebas/capturar_arena_kuroyama.gd`. Prueba: `juego/pruebas/probar_arena_kuroyama.gd`.

## Prueba
`godot --headless --path juego --script res://jefes/kuroyama/pruebas/probar_modelo_kuroyama.gd`
