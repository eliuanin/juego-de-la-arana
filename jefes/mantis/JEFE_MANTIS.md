# Jefe: la mantis ninja

Pedido por DrSaper: una mantis religiosa verde, ninja, que asuste. Kimono negro con crema, ajustado y con puntas rotas; capucha y máscara con solo los ojos a la vista, finitos y crema pálido; pose agachada y quieta. Este es el modelo de la **fase 1**, sin nada violeta. En la fase 2 se le caen las dos patas de adelante y le salen dos hoces espirituales violetas (sin hacer).

Todavía no pelea ni está en ningún terrario: es solo el modelo.

## Archivos
- `mantis.glb`: el mismo que `juego/jefes/mantis/mantis.glb`. 106 mil triángulos, 50 huesos, dos texturas y la animación `reposo` (5 s, en bucle).
- `mantis.blend`: para Blender.
- `mantis_vistas.jpg`: capturas en Godot con el estilo cómic del juego.
- `fuentes/`: el código que lo genera. `python3 armar.py CARPETA` rehace todo en menos de un minuto (`pip install bpy numpy scipy scikit-image opencv-python-headless`). Las formas y proporciones están en `piezas.py`; los colores y dibujos, en `pintura.py`.

**Tamaño en el juego:** casi el de la araña, a pedido de DrSaper, para que sea un duelo mano a mano. El importador de Godot la achica a 0,38 (`nodes/root_scale` en `mantis.glb.import`): queda de unas 3 de alto y 3,7 de largo. Para cambiarlo alcanza con ese número y volver a importar. `capturar_tamano_mantis.gd` la muestra frente a la araña.

En el archivo, parada mide unas 8 unidades hasta la cabeza y 9,6 con las antenas; `reposo` la agacha 0,7 (`AGACHA` en `armar.py`). El origen está en el piso. En Blender mira hacia -Y; en Godot, hacia +Z.

## Mallas
- `cuerpo`: cabeza, ojos, colmillos, capucha y máscara, tórax, abdomen y las cuatro patas de andar.
- `patas`: las dos de adelante. Van aparte para poder soltarlas en el cambio de fase.
- `kimono`: falda cruzada con cola, torso, cuellos, mangas y bufanda.
- `faja`: faja, cordón y nudo con dos puntas.

## Huesos
- `raiz`, `cadera`, `pecho`, `cuello`, `cabeza`, `mandibula_L/R`, `antena1..3_L/R`, `abdomen_1..3`
- Patas de adelante: `coxa_L/R`, `femur_L/R`, `hoja_L/R`
- Patas de andar: `musloM`, `canillaM`, `pieM` (las del medio) y `musloT`, `canillaT`, `pieT` (las de atrás), `_L/R`
- Tela: `falda1`, `falda2`, `cola1..3`, `manga1_L/R`, `manga2_L/R`, `bufanda1..3`, `punta1_L/R`, `punta2_L/R`

`L` es la izquierda de la mantis (+X).

## Prueba
`godot --headless --path juego --script res://jefes/mantis/pruebas/probar_modelo_mantis.gd`

## Propuesto, sin confirmar
Los cuernos del ceño, los colmillos por debajo de la máscara, la bufanda, las escamas del ruedo, el escudo de dos hoces en la espalda y la faja ocre.
