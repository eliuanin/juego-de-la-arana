# Jefe: Kiyohime, la serpiente

Quinto jefe. Una pitón blanca enorme, orgullosa, enroscada en la campana de cobre de un templo, que en realidad es la pantalla caída de su lámpara. Está hecho el modelo de la fase 1 y cómo se mueve el cuerpo. Se la visita por su portal, en la pecera vacía (`terrarios/arena_vacia.tscn`). Faltan los ataques, los choques, su terrario y su estatua. La fase 2 no se hace hasta que DrSaper la pida.

Pedido por DrSaper: el obi y la campana; cara de serpiente y no de mujer, con la máscara enganchada al costado; la serpiente blanca, con la paleta jade y cobre.

## Archivos
- `kiyohime.glb`, `campana.glb` y `kiyohime.blend`. El juego usa copias en `juego/jefes/serpiente/`.
- `fuentes/`: `python3 armar_kiyohime.py CARPETA` rehace todo en unos segundos. Las formas están en `piezas_kiyohime.py` y los colores en `pintura_kiyohime.py`. Después hay que copiar los dos `.glb` al juego.
- Mallas: `cuerpo`, `cara`, `boca` (paladar, dientes y lengua), `ojos`, `antifaz` (la máscara), `cordon` y `obi`. Ninguna se puede llamar igual que un hueso: Godot le cambia el nombre al hueso.

En el modelo está estirada: el hocico en el origen y la cola hacia atrás. Mide 80 de largo y unos 2,3 de grueso; enroscada, con el moño, unos 13 de alto.

La campana es de cobre pulido, con ventanas de triángulos como el obi. La luz de adentro es la malla `lumbre`, que brilla sola y late; `calor` en `campana.gd` la sube. Mide 2,1 de radio y 7 de alto, más el asa.

## Huesos
- `v00` a `v76`, una vértebra por metro, sueltas: no cuelgan una de otra, el juego pone cada una en su lugar.
- `cabeza`, `mandibula`, `lengua1` a `lengua3`, `mascara`.
- `nudo`, `ala1` y `ala2` (los lazos del moño) y `cinta1` a `cinta3` (las puntas), `_L/R`.

## Cómo se mueve
No hay animaciones de Blender. `cuerpo_serpiente.gd` calcula el cuerpo:
- La guía avanza por el piso con `avanzar` o `enroscar` y deja una huella. Cada vértebra pasa por donde pasó la de adelante, así que se desliza y no patina.
- Donde el cuerpo se cruza, se apoya encima. La pila de la rosca se arma y se desarma sola con eso.
- Los primeros 15 metros van en el aire y son una vara elástica (`_levantar`): arranca de cómo estaba en el cuadro anterior, mide siempre lo mismo y reparte la curva, con un tope de doblez en cada vértebra (`DOBLA`). Si no llega, no llega la cabeza, pero el cuello no se quiebra. Con `rapidez_cuello` alta (un mordisco) dobla más y llega justo. Una mordida es mover `cabeza_en` y subir `rapidez_cuello`.
- El cuello rodea la campana o le pasa por arriba (`tesoro`).

`modelo_kiyohime.gd` le suma la respiración, la lengua, la boca (`boca`, de 0 a 1), la mirada (`mirar_a`), el moño, las cintas y la máscara. `quietud` en 1 la deja inmóvil: es para la calma de antes de atacar.

Los largos y grosores están dos veces, en `piezas_kiyohime.py` (`medidas`, `VERTEBRA`, `LARGO`) y en `cuerpo_serpiente.gd` (`radio` y las constantes): si cambia uno, cambiar el otro.
