# La tsuchigumo, el último jefe

Una tarántula gigante con media máscara de demonio, placas en la panza, un rosario de monje y la Kumokiri
clavada en el lomo. En la leyenda, Minamoto no Raikō hiere a la tsuchigumo con su espada; acá sobrevivió sin poder sacársela.
El diseño es el boceto que aprobó DrSaper. **Todavía no pelea ni hace daño**, y el final del juego no está programado.

## Mirarlo
Abrir `juego/jefes/tsuchigumo/ver_tsuchigumo.tscn` y apretar F6 (pecera vacía).
1 camina o se queda quieta, 2 la katana sale del lomo y la agarra, 3 tajo, 4 vuelve a la fase 1.

## Fases y movimientos
- Fase 1: máscara blanca, katana clavada, patas de adelante en alto. `reposo`, `camina`.
- `arranca`: el lomo escupe la katana a tres tirones, da una vuelta en el aire, la agarra a dos patas y la máscara queda negra.
- Fase 2: máscara negra y oro, katana a dos patas en guardia baja. `guardia`, `camina2`, `tajo` (sube la katana y baja cruzando).

## La katana clavada
De la punta hasta `ENTRA_T` está adentro del cuerpo. En `herida()` (piezas) el lomo se hunde, las placas se rompen
y la carne hinchada sube y se cierra contra la hoja, con sangre por el acero. Queda igual en la fase 2, con el hueco vacío.

## Rehacerlo
`pip install bpy numpy pillow`, y `python3 fuentes/armar_tsuchigumo.py CARPETA` deja `tsuchigumo.glb` y `tsuchigumo.blend`.
Copiar el `.glb` a `juego/jefes/tsuchigumo/`.
- `fuentes/piezas_tsuchigumo.py`: formas, colores y huesos (el hueso de la katana se llama `sable`).
- `fuentes/pintura_tsuchigumo.py`: la textura (colores lisos, hoja y trenza del mango).
- `fuentes/movimientos_tsuchigumo.py`: las animaciones.

Prueba: `godot --headless --path juego --script res://jefes/tsuchigumo/pruebas/probar_modelo_tsuchigumo.gd`

## Estatua
En la sala de los portales (`terrario/fuentes/cueva/estatuas.py juego tsuchigumo`): fase 1, con la katana clavada y sin pelos.
Su portal lleva a `ver_tsuchigumo.tscn`. La rota se genera con el mismo script, pero no se guarda hasta que haya pelea
(entonces: sumar `jefe` y `rota` en `cueva.tscn`, y el jefe a `Progreso.ORDEN`).
