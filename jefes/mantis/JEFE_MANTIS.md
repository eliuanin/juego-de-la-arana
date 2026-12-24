# Jefe: la mantis del kimono

Pedido por DrSaper: una mantis religiosa verde con un buen kimono, blanco y rosa. Este es el modelo de la **fase 1**, sin nada violeta. En la fase 2 se le caen las dos patas de adelante y le salen dos hoces espirituales violetas (sin hacer).

Todavía no pelea ni está en ningún terrario: es solo el modelo.

## Archivos
- `mantis.glb`: el mismo que `juego/jefes/mantis/mantis.glb`. 97 mil triángulos, 49 huesos, dos texturas y la animación `reposo` (5 s, en bucle).
- `mantis.blend`: para Blender.
- `mantis_vistas.jpg`: capturas en Godot con el estilo cómic del juego.
- `fuentes/`: el código que lo genera. `python3 armar.py CARPETA` rehace todo en menos de un minuto (`pip install bpy numpy scipy scikit-image opencv-python-headless`). Las formas y proporciones están en `piezas.py`; los colores y las flores, en `pintura.py`.

Mide unas 8 unidades hasta la cabeza y 9,8 con las antenas. El origen está en el piso. En Blender mira hacia -Y; en Godot, hacia +Z.

## Mallas
- `cuerpo`: cabeza, ojos, tórax, abdomen y las cuatro patas de andar.
- `patas`: las dos de adelante. Van aparte para poder soltarlas en el cambio de fase.
- `kimono`: falda cruzada con cola, torso, cuellos y mangas largas.
- `faja`: faja, cordón y moño.

## Huesos
- `raiz`, `cadera`, `pecho`, `cuello`, `cabeza`, `mandibula_L/R`, `antena1..3_L/R`, `abdomen_1..3`
- Patas de adelante: `coxa_L/R`, `femur_L/R`, `hoja_L/R`
- Patas de andar: `musloM`, `canillaM`, `pieM` (las del medio) y `musloT`, `canillaT`, `pieT` (las de atrás), `_L/R`
- Tela: `falda1`, `falda2`, `cola1..3`, `manga1_L/R`, `manga2_L/R`, `mono_L/R`, `punta1_L/R`, `punta2_L/R`

`L` es la izquierda de la mantis (+X).

## Prueba
`godot --headless --path juego --script res://jefes/mantis/pruebas/probar_modelo_mantis.gd`

## Propuesto, sin confirmar
La mirada severa, las flores, el moño, la mancha de ojo rosa en el lado de adentro de las patas de adelante (las mantis de verdad la muestran para asustar) y el tamaño.
