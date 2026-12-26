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

## Cómo se carga cada ataque (rehechas en la v0.47)
Cada carga tiene una silueta distinta, para saber cuál viene sin mirar el color. Cuando pega y hasta dónde llega no cambió.
- `aguijonazo`: la cola se aprieta, cae por un costado y se para al lado de la cabeza como una cobra, temblando; latigazo adelante, queda clavada, tironea dos veces y sale de un salto. Va de costado porque parada para arriba se sale de la pantalla.
- `pinzazo`: se para de manos con la pinza grande en alto y se deja caer. Es el único con una pinza en alto.
- `tenaza`: las dos pinzas abiertas en cruz.
- `coletazo`: se enrosca la cola alrededor del cuerpo como un resorte y la suelta para atrás.
- El brillo del arma y la arena que revienta los dibuja `juego/jefes/escorpion/fuerza_ataque.gd`.

## Pegarse a él (v1.17)
- Antes, caminando contra él de frente las armas le pasaban por encima a la araña, y pegada a la cola no lo dejaba girar y se trababa.
- Pinzas y cola cortan también lo que queda entre su cuerpo y el arma (`Filo.cuerpo`, altura `CUERPO`).
- Empujón: con la araña metida debajo de las pinzas, las cruza (0,5 s, brillo crema) y embiste. 8 de daño, se desvía; si entra la tira
  a unos 10 y sigue enseguida con un patrón. Como mucho cada 5 s.
- Sacudida: el mismo empujón para todos lados, girando de golpe hacia ella, si hace 0,5 s que no puede darse vuelta.
- Números `EMPUJA_*`, `TRABADO*` y `SACUDE_GIRO` en `ataques_escorpion.gd`. Prueba: `probar_pegada.gd`.

## Tercera fase: los látigos en combos (v1.27)
- Antes, la mitad de sus ataques eran látigos sueltos, 2 o 3 al azar, sin hueco claro. Ahora son un paso más de los patrones
  (`PATRONES[2]` en `ataques_escorpion.gd`) y siempre son 3 (`LATIGOS`).
- Combos: pinzazo, pinzazo, látigos; pinzazo, pinzazo, tenaza; látigos, tenaza; y látigos solos, poco.
- Al terminar un combo entero descansa 1,2 s (`descansa`; hasta la v1.27, 1,5). Si la araña se fue y lo cortó, descansa lo de siempre.
- Prueba: `probar_patrones.gd`.

## Cortarle la pinza y la cola a golpes (v1.27)
- En la primera fase, 90 de daño en la pinza derecha o su antebrazo se la cortan y pasa a la segunda. En la segunda, 80 en la cola
  se la cortan y pasa a la tercera (`PARTE_AGUANTA` y `PARTE_ZONAS` en `escorpion.gd`). A la mitad chorrea y cruje.
- Cortada así queda abierto 2,8 s (`PARTE_ABRE`), sin golpe en la espalda. Si no se apunta ahí, se le caen solas a los dos tercios y al
  tercio de vida, como antes, y no queda abierto.
- El filo le dice al golpe en qué zona entró (`Golpe.zona`).
- Medido con un bot: parada del lado de la pinza la corta en unos 9 s; de frente al medio, en unos 24. Prueba: `probar_partes.gd`.

## Más combos y crías más duras (v1.31)
Pedido de DrSaper después de ganarle en la v1.27: "muy muy fácil", "me usó siempre lo mismo".
- Golpes nuevos (`LISTA`):
  - `zurdazo`: el pinzazo en espejo, con la pinza izquierda. La animación la arma `_espejar` en `modelo_escorpion.gd`. Lo puede hacer aunque le
    falte la derecha.
  - `barrida`: se da vuelta de golpe y barre con la cola encogida (`cola_corta`). Es final de combo; sin lugar contra el vidrio, cierra con el aguijón.
    Queda de espaldas y no contesta enseguida.
  - `embestida` (`EMBISTE_*`): si la araña está a más de 12, cruza las pinzas 0,7 s y se le tira derecho. 16 de daño, se desvía, y con un dash al
    costado pasa de largo. Sigue con el combo. Como mucho cada 8 s.
- Patrones: de 3 o 4 por fase a 7 u 8, y no repite ninguno de los últimos dos si tiene otro que llegue (`RECUERDA`).
- Descansos: 0,75 / 0,55 / 0,45 s, y 1,2 al terminar un combo de la tercera (antes 1,0 / 0,65 / 0,45 y 1,5).
- Postura: aguanta lo mismo, pero desviarle pinzazo, zurdazo o látigo gasta medio (`POSTURA_CHICO`): con combos más largos quedaría siempre abierto.
- Crías: aguantan dos golpes, sea cual sea la fuerza (`AGUANTA` en `cria_escorpion.gd`). Con el primero salen despedidas.

## Atrás y al costado (v1.37)
Pedido de DrSaper: atrás tiraba hasta cuatro coletazos seguidos, y al costado se quedaba trabado.
- Atrás (`cola`, a más de `COLA_ATRAS` = 110° de su frente): el primer coletazo, si entra, la tira lejos (`COLA_TIRA`). Con el segundo (`vuelta`) gira
  de una y queda de frente, le pegue o no. Los dos se desvían.
- Al costado (`giro`, a más de `COSTADO` = 45° y pegada): hace la `vuelta` directamente. Toma envión para el otro
  lado (`ENVION`) y gira por el lado corto barriéndola; para el otro costado usa la animación en espejo. Antes mira que la cola no cruce el
  vidrio (`VUELTA_COLA`).
- Por qué se trababa: el choque de las pinzas daba contra la araña y no lo dejaba girar, y entre 45° y 75° la contaba como si estuviera de frente. El
  tamaño del choque está bien; el arreglo es que gire atacando, sin mirar a la araña.
- Sin lugar para la cola (vidrio o una roca), sin aguijón (tercera fase), o si ya usó la cola recién: se sacude con las pinzas
  (`_empezar_sacudida`) y también queda de frente.
- No repite la cola hasta hacer otra cosa, ni la usa después de una `barrida`: ahí quedó de espaldas a propósito, para que le peguen.
- Prueba: `probar_pegada.gd`.

## La pelea nueva (v1.38)
Pedido de DrSaper: replantear la pelea para que sea más difícil. No tiene más vida ni cambian los tiempos del parry. Los números los eligió Claude y
están en `ataques_escorpion.gd`. Reemplaza lo de arriba sobre la postura y las crías.
- Por qué: con F en todo y el golpe en la espalda, sin un solo corte, se le ganaba en uno o dos minutos.
- Golpe llave (`LLAVE`): desviar le gasta la postura hasta dejarlo al borde (tiembla), pero no se la rompe. Eso lo hace solo un golpe por fase,
  contestado como pide:
  - Fase 1: el aguijonazo, con un dash al costado. La cola queda clavada y se le rompe la postura.
  - Fase 2: la tenaza, con un dash hacia él, por entre las pinzas. Si estaba al borde se le rompe; si no, queda abierto 1,7 s.
  - Fase 3: el tercer látigo, que viene al ras del piso, rojo, y se salta. Igual que la tenaza.
- Si en la fase 1 se le desvían 6 golpes seguidos sin contestar otra cosa (`REPITE_F`), el combo termina en la tenaza, que no se desvía.
- Costado: apuntaba solo al empezar cada golpe, y acompañándolo caminando los combos pasaban por al lado. Ahora, si la araña se le va al
  costado, corta el combo y contesta con el giro o con un codazo (`codazo_L`, `codazo_R`), uno y uno. Si la vuelve a tener adelante, sigue con la llave.
- Pinza tierna (fase 2): late en amarillo. Cortarla duele la mitad más, le gasta la postura, y con 110 de daño se le quiebra y queda abierto 2,8 s; después le
  vuelve a brotar. La cuida parándose de costado y contesta con una barrida (`TIERNA_*`).
- Desde la fase 2, a veces frena el segundo coletazo medio segundo (`AMAGA_*`). Las dos primeras veces no.
- Fase 3: las dos colas son más cortas (`LARGO` en `colas_latigo.gd`, de 6 a 4,6), para que se vean en cámara.
- Crías: salen de a tres. Mientras quede una viva, él pega más lento y descansa más (`CRIAS_*`). Al morir la tercera se enfurece: una cadena larga
  más rápida (`FURIA_*`) y, si se la aguanta, queda cansado y abierto. Las crías nuevas salen 25 s después.
- Prueba: `probar_llaves.gd` (`-- llaves`, `costado`, `tierna` o `crias`).
