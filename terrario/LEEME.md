# Terrario base (vacío)

- `terrario.glb`: para Godot. `terrario.blend`: para editar en Blender, con las texturas adentro.
- Misma escala que `modelo3d/arana.glb`: no hay que reescalar nada.
- Centrado en el origen. El piso plano está en altura 0 (hasta 0,03 por debajo). El frente, con las puertas, mira a +Z en Godot.

## Medidas internas (en unidades de Godot)
| | Desde | Hasta |
|---|---|---|
| Ancho (X) | -26 | 26 |
| Fondo (Z) | -17 | 17 |
| Alto (Y) | 0 | 11,2 (choque del techo) |

La zona plana llega hasta X ±23,4 y Z ±14,8. De ahí a los vidrios el suelo sube en lomitas de hasta 0,56.

## Piezas
| Objeto | Qué es |
|---|---|
| `marco` | Madera y esquineros de latón |
| `vidrio_fondo`, `vidrio_izquierda`, `vidrio_derecha`, `vidrio_frente_bajo` | Vidrios sueltos, se pueden ocultar según la cámara |
| `puerta_izquierda`, `puerta_derecha` | Puertas del frente. El origen está en la bisagra: se abren girando en Y (izquierda en negativo, derecha en positivo) |
| `tapa` | Tapa de malla, se saca entera |
| `suelo` | Tierra, con las capas a la vista por el costado |
| `choque_*` | Colisiones invisibles. Godot las crea solo al importar, como StaticBody3D |

Unos 55.000 triángulos visibles. Los bordes de tinta y las sombras planas no van en el archivo: se hacen con shader en Godot. El visor (`fuentes/visor/index.html`) tiene un ejemplo de los dos.

Para regenerarlo: `python pintura.py CARPETA` y después `python terrario.py CARPETA` (necesita `bpy`, `numpy` y `pillow`).
