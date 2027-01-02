# Jefe: Suigetsu, los dos peces betta

El séptimo en modelarse. Un solo jefe, una sola barra de vida y dos peces, uno por fase: sui es agua y getsu es luna. La idea de los dos peces, uno blanco y uno negro, es de DrSaper.
- **Getsu**, el blanco, fase 1: velos largos, halo dorado, lágrima de tinta. Lento y elegante.
- **Sui**, el negro, fase 2: la cola es un abanico con la luna pintada, corona de emperador. Más agresivo.

El agua los separa: uno arriba y el otro abajo, como si fuera su reflejo. No se tocan ni giran en círculo. Cada uno lleva en la frente una gota del color del otro.

Por ahora está solo el modelo. Para mirarlo: su portal de la cueva, o `juego/jefes/suigetsu/ver_suigetsu.tscn` con F6 (1 agallas, 2 una vuelta, 3 el abanico, 4 nadan o flotan, 5 cambian de lado). Falta: la pelea, el terrario, la entrada, la muerte y el premio.

## La estatua
Getsu sobre un disco de agua de piedra y, del otro lado, Sui cabeza abajo, parado sobre su corona; uno en piedra clara y el otro en oscura. La arma `dos_peces`, en `terrario/fuentes/cueva/estatuas.py` (`python3 estatuas.py juego suigetsu`). Ese comando hace también la rota, que no está en el juego: al hacer la pelea, sumarla en `cueva.tscn` con `jefe` y `rota`, y a Suigetsu en `Progreso.ORDEN`; antes conviene correr el corte del halo (`ROTURAS`), que se lleva parte de la cara.

## Archivos
- `suigetsu.blend`: los dos, con tinta, luces y agua. Los movimientos están en el editor de acciones (`getsu_...` y `sui_...`).
- `getsu.glb` y `sui.glb`: los mismos que en `juego/jefes/suigetsu/`. 47 mil y 35 mil triángulos: se ven los dos a la vez, así que cuenta la suma.
- `fuentes/`: `python3 armar_suigetsu.py CARPETA` rehace todo en unos 20 segundos (`pip install bpy numpy scipy scikit-image pillow`); después hay que copiar los `.glb` al juego. Las formas están en `piezas_suigetsu.py`, los colores en `pintura_suigetsu.py` y los movimientos en `movimientos_suigetsu.py`. Usa `formas.py` de la mantis.
- `fuentes/capturar_suigetsu.gd`: fotos con el estilo del juego, sin importar.

En Blender miran hacia -Y; en Godot, hacia +Z. El agua es la altura 0 y flotan sobre ella. Getsu mide unas 15 de alto con el halo y 20 de largo con los velos; Sui, 13 de alto y 13 de ancho con el abanico. El tamaño es `ESCALA`, en `piezas_suigetsu.py`.

## Mallas
`cuerpo`, `ojos`, `agallas` (las tapas), `branquias` (lo rojo de adentro), `aletas`, `adorno` (halo o corona) y, en Sui, `abanico`.

Lo único rojo son las agallas abiertas, que quieren decir "no se desvía". `modelo_suigetsu.gd` tiñe las tapas solo, según cuánto abrió el hueso; con la agalla cerrada las branquias se achican para no asomar.

## Huesos
- `raiz`, `centro` (el medio del cuerpo), `cabeza`, `mandibula`, `cola1` a `cola4`, `agalla` y `branquia` (`_L/R`).
- Las aletas son telas con varias cadenas: el número es la cadena y la letra, la junta, de la raíz a la punta. `dorsal1a` a `dorsal5c`, `falda`, `cola1a` a `cola6c` (la cola de Getsu), `manga` y `cinta` (`_L/R`). La segunda capa de velos de Getsu usa los huesos de la primera.
- `halo`, `hilo1` e `hilo2` (`_L/R`); `corona`, `cuentas1`, `cuentas2`.
- `abanico`, y `vara1a` a `vara13b`: las trece varas del disco, desde abajo y dando toda la vuelta. El disco está cortado abajo para que se pueda cerrar.

## Movimientos
`reposo` y `nada` en bucle, `agallas`, `giro` y, en Sui, `abanico` (lo cierra como un palo y lo abre de un latigazo). Cada cuadro es una lista de números (`BASE`) y de ahí salen los giros de todos los huesos, así que un movimiento nuevo es una función corta que los cambia en el tiempo.

El halo y el abanico miran de frente, y las dos capas de velos se abren en V (`ABRE_VELOS`): en los bocetos estaban de costado, pero él pelea de frente y se veían como una línea.

## Prueba
`godot --headless --path juego --script res://jefes/suigetsu/pruebas/probar_modelo_suigetsu.gd`
