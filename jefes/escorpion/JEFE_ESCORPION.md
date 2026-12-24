# Primer jefe: el escorpión

Elegido por DrSaper: el escorpión va primero porque es más fácil. La mantis queda para más adelante, como jefe muy difícil. Las telarañas son una habilidad de base: no las da este jefe.

Visor con las animaciones: https://claude.ai/artifact/67QLqWRDXddndBzu5TgXRs

## Archivos
- `escorpion.glb`: para Godot. Malla, textura, esqueleto y 10 animaciones. 88 mil triángulos.
- `escorpion.blend`: para Blender. Mismas animaciones (en el Action Editor), con sombra de cómic y borde de tinta. Las patas se mueven con los huesos `ik_...`.
- `fuentes/`: el código que lo genera. `python escorpion_export.py SALIDA` (necesita `pip install bpy`).
  Para cambiar solo animaciones: editar las poses en `escorpion_anim.py` y correr `python escorpion_reanimar.py aguijonazo ...`; no toca malla ni textura. Después copiar `escorpion.glb` a `juego/jefes/escorpion/`.

Escala: la misma que `modelo3d/arana.glb`. En Blender mira hacia -Y; en Godot, hacia +Z. El .glb trae la textura sin bordes de tinta ni sombra plana: en Godot se le aplica el estilo cómic que ya está en el proyecto `juego`.

## Animaciones (30 cuadros por segundo)
Los cuadros de daño y las distancias son una propuesta para empezar a probar. La distancia va desde el centro del escorpión, en unidades del modelo.

| Animación | Cuadros | Aviso | Hace daño | Hueso que pega | Llega hasta | Hueco para pegarle |
|---|---|---|---|---|---|---|
| `reposo` | 60, en bucle | | | | | |
| `caminar` | 24, en bucle | | | | | |
| `pinzazo` | 52 | 0 a 20 | 21 a 26 | `pinza_R`, `dedo_R` | 4,5 adelante | 27 a 40 |
| `tenaza` | 54 | 0 a 17 | 19 a 24 | las dos `pinza_` y `dedo_` | 4,4 adelante | 25 a 42 |
| `aguijonazo` | 82 | 0 a 24 | 26 a 31 | `aguijon` | 3,4 adelante | 32 a 58, el más largo |
| `coletazo` | 52 | 0 a 18 | 19 a 30 | `cola2` a `cola5`, `aguijon` | 7 atrás, y los costados | 31 a 48 |
| `escupir` | 40 | 0 a 21, y ahí se queda apuntando | | | | |
| `amenaza` | 66 | | | | | Entrada o segunda fase |
| `golpe_recibido` | 20 | | | | | |
| `muerte` | 72, no repetir | | | | | |

`caminar` no avanza sola: moverlo a unas 2 unidades por segundo para que las patas no patinen.

## Propuesto, sin confirmar
- La katana rota clavada en el lomo: otra araña ya lo intentó.
- Los colores: azul petróleo y ocre, con el aguijón verde veneno para que se vea venir.
- La pinza derecha es más grande y pega más fuerte.

## Cómo se carga cada ataque (rehechas en la v0.46)
Cada carga tiene una silueta distinta, para saber cuál viene sin mirar el color. Cuando pega y hasta dónde llega no cambió.
- `aguijonazo`: la cola se aprieta, cae por un costado y se para al lado de la cabeza como una cobra, temblando; latigazo adelante, queda clavada, tironea dos veces y sale de un salto. Va de costado porque parada para arriba se sale de la pantalla.
- `pinzazo`: se para de manos con la pinza grande en alto y se deja caer. Es el único con una pinza en alto.
- `tenaza`: las dos pinzas abiertas en cruz.
- `coletazo`: se enrosca la cola alrededor del cuerpo como un resorte y la suelta para atrás.
- El brillo del arma y la arena que revienta los dibuja `juego/jefes/escorpion/fuerza_ataque.gd`.
