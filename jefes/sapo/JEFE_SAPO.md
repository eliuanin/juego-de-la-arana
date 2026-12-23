# Jefe: el sapo del tambor

Pedido por DrSaper: un sapo gordo, tipo tanque, de mitología japonesa, con tambor. Solemne, pero depredador: la araña del jugador es una tarántula, y los sapos comen tarántulas.

## Archivos
- `sapo.glb`: el mismo que usa el juego en `juego/jefes/sapo/sapo.glb`. Malla, textura, 43 huesos y 3 animaciones. 78 mil triángulos.
- `sapo.blend`: para Blender, con las mismas animaciones (en el Action Editor).
- `sapo_vistas.jpg`: capturas en Godot con el estilo cómic del juego.
- `fuentes/`: el código que lo genera. `bash hacer.sh CARPETA`.

Escala: 1 unidad del archivo es 1 unidad del juego; mide unas 5,7 de alto. El origen está en el piso, en el centro del sapo; el centro del tambor queda 3,95 adelante. En Blender mira hacia -Y; en Godot, hacia +Z.

Mallas: `piel` (cuerpo y lengua), `ojos`, `tambor` y `adornos` (soga, papeles y borlas). Todas usan la misma textura, así que alcanza con `EstiloComic.pintura(textura)` y `agregar_tinta_animada`.

## Animaciones (30 cuadros por segundo)

| Animación | Dura | Aviso | Golpe | Manos que pegan |
|---|---|---|---|---|
| `reposo` | 3,00 s, en bucle (el bucle se prende en Godot) | | | |
| `golpe_tambor` | 2,20 s | 0 a 0,87 s | 1,00 s | `mano_L`, la del costado de piedra |
| `golpe_doble` | 2,87 s | 0 a 1,27 s | 1,40 s | `mano_L` y `mano_R` |

Los dos golpes arrancan y terminan en la pose de reposo. La onda que sale del tambor no está en el modelo.

## Huesos
- `raiz`, `cadera`, `pecho`, `cabeza`, `mandibula`, `lengua`, `ojo_L/R`
- `brazo_L/R`, `antebrazo_L/R`, `mano_L/R`, `muslo_L/R`, `pantorrilla_L/R`, `pie_L/R`
- `tambor`, `papel_00` a `papel_16`, `borla_0` a `borla_4`

`L` es el costado izquierdo del sapo, el de piedra. La lengua ya tiene su hueso, pero sin ataque todavía.

## Prueba
`godot --headless --path juego --script res://jefes/sapo/pruebas/probar_modelo_sapo.gd`

## Propuesto, sin confirmar
- Que la piedra le tome el lomo y un costado entero, para distinguirlo de la araña.
- Los tiempos de los golpes: son un punto de partida para probar.
