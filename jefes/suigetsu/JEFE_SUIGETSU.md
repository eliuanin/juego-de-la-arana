# Jefe: Suigetsu, los dos peces betta

El séptimo en modelarse. Un solo jefe, una sola barra de vida y dos peces, uno por fase: sui es agua y getsu es luna. La idea de los dos peces, uno blanco y uno negro, es de DrSaper.
- **Getsu**, el blanco, fase 1: velos largos, halo dorado, lágrima de tinta. Lento y elegante.
- **Sui**, el negro, fase 2: la cola es un abanico con la luna pintada, corona de emperador. Más agresivo.

El agua los separa: uno arriba y el otro abajo, como si fuera su reflejo. No se tocan ni giran en círculo. Cada uno lleva en la frente una gota del color del otro.

Están el modelo, la pecera y cómo nada; todavía no pelea. Para mirarlo: su portal de la cueva, o `juego/jefes/suigetsu/ver_suigetsu.tscn` con F6 (1 agallas, 2 una vuelta, 3 el abanico, 4 hundirse, saltar o salir, 5 cambian de lado). Falta: la pelea, la entrada, la muerte y el premio.

## La pecera
Pedido de DrSaper: que sea una pecera, que pelee en el agua, que entre y salga para atacar, que en las paredes se vea el reflejo del pez contrario, y que la araña camine por plataformas y no por el agua.
- Mide 68 x 54, con 22 de aire y 20 de agua. El agua está en y = 0. La araña puede trepar los vidrios y colgarse de la tapa.
- **Plataformas** (`PLATAFORMAS`, en `arena_suigetsu.gd`): nueve hojas de loto gigantes: la del medio, de 24 x 20, y una chica y una grande hacia cada esquina. En el medio no va una piedra redonda: DrSaper la vio igual al ring de Kuroyama. Se pasa de una a otra saltando. Lo demás que flota o está hundido no choca.
- **Si cae al agua** se hunde, salpica y vuelve colgada de su hilo a la plataforma más cercana. Por ahora no pierde vida. Avisa con `al_agua`. La telaraña no se engancha en el agua.
- **El agua avisa**: cuanto más hondo está el pez, más azul se ve, y cuando el lomo llega cerca de la superficie se abren anillos.
- **El reflejo avisa** (`reflejo_pecera.gd`): con él abajo, la figura del **otro** pez va a su lado por el vidrio que tiene más cerca, a la altura de los ojos, y se aclara cuando se acerca. Cuando flota, el contrario está cabeza abajo en el agua y no en los vidrios. En el medio de la pecera no hay reflejo.
- `nado_suigetsu.gd` lo mueve: `hundirse()`, `saltar(punto)` y `subir()`. Da la vuelta alrededor de la hoja del medio, sale solo por los cuatro claros de agua sin hojas (`CLAROS`) y flota atrás de ella. Antes de saltar asoma el halo o la corona durante un segundo (`TARDA_AVISAR`). Avisa con `salio_del_agua` y `entro_al_agua`.
- Atrás y a los costados hay una lámina de tinta con la luna; abajo del agua está pintado el reflejo, con la luna negra. Adelante se ve el cuarto a oscuras, con una ventana de papel.
- Las piezas: `python3 terrario/fuentes/suigetsu/pecera.py juego/terrarios/suigetsu`. Prueba: `juego/pruebas/probar_arena_suigetsu.gd`.

## Ataques desde el agua (propuesta, falta aprobar)
DrSaper pidió tener en cuenta a dos jefes de Zelda: Gyorg (*Majora's Mask*), que da vueltas alrededor de la plataforma, la embiste y salta por encima, y Morpha (*Ocarina of Time*), que saca tentáculos de agua que agarran, y se le pega sacando el núcleo de adentro. Todo se desvía menos lo rojo.
1. **Salto por encima** (Gyorg): da una vuelta abajo, asoma el halo, y salta. Se desvía cuando pasa; si lo desviás, cae mal y queda flotando de costado, abierto.
2. **Embestida de abajo** (Gyorg): el reflejo desaparece de las paredes, porque está justo abajo tuyo. Se abren anillos, la hoja tiembla y sube derecho. Se esquiva, o se desvía al salir.
3. **Aleta**: nada con el lomo afuera, cortando el agua, y pasa dos o tres veces pegando con los velos o el abanico.
4. **Brazo de agua** (Morpha): desde abajo levanta una columna de agua con su silueta adentro. Pega dos barridos que se desvían; al tercer golpe, si le pegás a la silueta, lo sacás del agua.
5. **Agarre** (Morpha, ROJO): las agallas se abren en rojo y el brazo agarra. No se desvía: se salta o se esquiva.
6. **Fase 2**: el blanco ya está vencido, pero sigue en las paredes: con poca vida de Sui, repite su golpe desde ahí un instante después.

## La estatua
Pedido de DrSaper: los dos uno al lado del otro, como un yin y yang, sin nada en el medio. Van de perfil, uno en piedra clara y el otro en oscura, persiguiéndose en redondo: los velos de Getsu pasan por abajo de Sui y el abanico de Sui por arriba de Getsu. El cuerpo se curva por un espiral (`espiral`), y la luz que les pega de costado es `de_costado`, en `portal_jefe.gd`. La arma `dos_peces`, en `terrario/fuentes/cueva/estatuas.py` (`python3 estatuas.py juego suigetsu`). Ese comando hace también la rota, que no está en el juego: al hacer la pelea, sumarla en `cueva.tscn` con `jefe` y `rota`, y a Suigetsu en `Progreso.ORDEN`.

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
