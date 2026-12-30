# Jefe: el sapo del tambor

Pedido por DrSaper: un sapo gordo, tipo tanque, de mitología japonesa, con tambor. Solemne, pero depredador: la araña del jugador es una tarántula, y los sapos comen tarántulas.

## Archivos
- `sapo.glb`: el mismo que usa el juego en `juego/jefes/sapo/sapo.glb`. Malla, textura, 43 huesos y sus animaciones. 78 mil triángulos.
- `sapo.blend`: para Blender, con las mismas animaciones (en el Action Editor).
- `sapo_vistas.jpg`: capturas en Godot con el estilo cómic del juego.
- `fuentes/`: el código que lo genera. `bash hacer.sh CARPETA` rehace todo. Para cambiar solo los movimientos: editar las poses en `movimientos.py` y correr `python3 reanimar.py CARPETA`, que no toca malla, textura ni huesos.

Escala: 1 unidad del archivo es 1 unidad del juego; mide unas 5,7 de alto. El origen está en el piso, en el centro del sapo; el centro del tambor queda 3,95 adelante. En Blender mira hacia -Y; en Godot, hacia +Z.

Mallas: `piel` (cuerpo y lengua), `ojos`, `tambor` y `adornos` (soga, papeles y borlas). Todas usan la misma textura, así que alcanza con `EstiloComic.pintura(textura)` y `agregar_tinta_animada`.

## Animaciones (30 cuadros por segundo)

Cuándo pega cada ataque lo decide `juego/jefes/sapo/sapo.gd`; las animaciones siguen esos tiempos. Si se cambia uno, cambiar el otro (`probar_modelo_sapo.gd` avisa si no coinciden).

| Animación | Dura | Qué hace |
|---|---|---|
| `reposo` | 6,00 s, en bucle | respira, pasa el peso de un lado al otro, croa bajito, tamborilea |
| `golpe_tambor` | 2,20 s | la mano sale al costado y sube en círculo (avisa hasta 0,87 s), pega a 1,00 s con `mano_L`, la de piedra; rebota, flota y apoya la palma |
| `golpe_tambor_R` | 2,20 s | el mismo golpe con la otra mano: el redoble las alterna |
| `golpe_doble` | 2,87 s | abre los brazos, los junta arriba y se estira (avisa hasta 1,27 s), pega a 1,40 s con las dos |
| `manotazo`, `manotazo_R` | 1,67 s | levanta la mano al costado (avisa hasta 0,57 s), se ladea y la baja abierta contra el piso, a 0,70 s; queda clavada un instante |
| `salto_carga`, `salto_vuelo`, `salto_cae` | 0,77 + 1,30 + 1,47 s | se agacha y abraza el tambor; lo sube sobre la cabeza; cae clavándolo |
| `lengua`, `lengua_tira` (bucle), `lengua_fin` | 0,87 + 0,67 + 0,87 s | infla la garganta y se lanza (la lengua sale a 0,70 s); tironea; traga |
| `postura_rota`, `mareado` (bucle) | 0,60 + 1,60 s | perdió la postura: cabezazo atrás, y queda bamboleándose con la lengua afuera |
| `traga`, `escupe` | 1,20 + 0,93 s | boca al cielo y traga (cierra a 0,40 s); la larga con una arcada y sigue `mareado` |
| `inflar`, `inflado` (bucle), `desinflar` | 0,57 + 1,20 + 1,40 s | traga aire, aguanta redondo, lo larga y queda cansado |
| `girar` | 0,87 s, en bucle | dos pasos: levanta el tambor con cada uno y lo apoya con la pata. Las patas las mueve el juego (ver "El giro") |
| `furia` | 1,60 s | se levanta con los brazos abiertos y ruge |
| `reverencia` | 2,00 s | palmas juntas y se inclina: al empezar de nuevo, y cuando vence a la araña |
| `saludo` | 6,80 s | la presentación: se yergue, junta las palmas, se inclina hondo y se queda abajo, y apoya las manos en el tambor (suena a los 6,00 s) |
| `vencido` | 3,20 s | tambalea, se sienta, junta las manos sobre el tambor y baja la cabeza; queda así |

En los dos golpes los pies no se mueven. La panza que tiembla, los papeles que se atrasan y la muñeca floja no se animan a mano: los calcula `carne()` en `movimientos.py`, en todo lo que no es bucle. Las poses clave se unen sin frenar en cada una (`_curva`). Los gestos chicos (parpadeo, mirarla, acomodarse) los suma `modelo_sapo.gd` encima.

## La pelea nueva (v1.40, más difícil en la v1.61)
Pelea con frases de cuatro golpes que caen parejos sobre un pulso (`FRASES` y `FRASES_LLUVIA` en `sapo.gd`). El pulso sale de la música, que va a 66: 1,36 s tranquilo y 0,91 s con lluvia. Con sonido, los golpes además caen a compás de la música (`_a_compas`, `_marcar_golpe`). Al terminar la frase descansa 1,8 s (1,26 enojado).

Cada golpe avisa medio pulso antes, con un sonido y un color que son siempre los mismos:

| Golpe | Suena | Se ve | Qué hace | Se contesta |
|---|---|---|---|---|
| `seco` | un toque de madera (`sapo_seco`) | celeste | manotazo de cerca, ola derecha de lejos | F. No se salta (v1.61) |
| `grave` | un golpe hondo (`sapo_grave`) | ámbar | onda redonda chica, 12 | F, o saltar |
| `doble` | dos golpes hondos | ámbar, onda más alta y roja | onda redonda grande, 18 | F, o saltar |
| `lengua` | croa y se calla | rosa en la boca | la lengua | F (queda bobo), o dash al costado |
| `silencio` | nada | levanta la mano y no la baja | no pega | nada: el que se apura, falla |

- **Todo se desvía con F**, también la caída del salto. Pierde la postura SOLO con seis desvíos seguidos (v1.61, pedido de DrSaper): saltar, esquivar o salir de abajo no suma ni lo deja bobo. Seguidos quiere decir que si le entra un golpe del sapo, o lo frena a medias, la cuenta vuelve a cero (`_le_entro`); el tiempo no la baja. Con cinco le tiembla la panza (`al_borde`). Cada golpe del redoble cuenta uno.
- **La ola celeste** (`onda_recta.gd`, v1.61): 3,6 de alto (el salto sube 2,4) y se abre de 6,8 a 13 de ancho a medida que avanza. El arranque del dash no salva de ella (`Golpe.pasa_el_dash`). Lo otro que sirve es quedar atrás de una piedra o un farol, o irse lejos con la telaraña. El manotazo, que también es celeste, llega a la misma altura; de ese se sale con el dash para atrás.
- **Al escupirla** (v1.61): la tira hasta a 25 (antes, 11), no queda mareado, y a los 0,6 s se agacha para saltarle encima (`ESCUPE_*`, `_donde_escupirla`). En la segunda fase espera 1,8 s (v2.45).
- **En la segunda fase le erra** (v2.45, pedido de DrSaper): la mitad de los saltos cae a 9 a 13 de la araña en vez de encima (`ERRA_*`, `_errarle`); la sombra marca dónde. La lluvia la frena menos (`Arana.MOJADA`, 0,85; antes 0,7).
- **Con lluvia** el tercer golpe de la frase es siempre el silencio. El redoble y los dos saltos van aparte, con su ritmo.
- Cada golpe se decide al empezarlo (`_resolver`): el seco es manotazo u ola según la distancia, y si la araña se fue al costado pasa a grave, que es redondo. La lengua que no llega pasa a seco.
- **Costado de piedra:** el corte entra a la mitad, suena a piedra (`sapo_piedra`), saltan esquirlas grises, el sapo ni se mueve y la araña sale para atrás. Del lado de carne, en cambio, destella entero.
- **Inflado:** se pone colorado, lo rodea una burbuja roja que late (`burbuja.gdshader`) y se va aclarando cuando está por desinflarse.
- **Lengua desviada con F** (v1.45, pedido de DrSaper): en las dos fases queda bobo 2 s, mareado y con la lengua tirada sobre el tambor (`BOBO`, `_quedar_bobo`). Se le puede pegar, pero no clavarle la katana. Corta la frase. Cuenta como un desvío más: si es el sexto, pierde la postura entera.
- **Sin carteles** (v1.45, pedido de DrSaper: se tiene que entender viendo el juego). Adentro de la panza, la llaga late fuerte y se oye como un corazón.
- Prueba: `pruebas/probar_frases_sapo.gd`.

Otras reglas:
- Nunca repite la misma frase tres veces. Inflarse queda aparte: contra quien le pega mucho de cerca.
- Inflado, los cortes comunes rebotan. Un golpe de fuerza 2 o más (el cargado, el aguijón, el coletazo, la ráfaga o una caída de alto) lo pincha: sale para atrás y queda 2,6 s abierto, sin remate en el lomo (`PINCHA_DESDE` y `PINCHADO`).
- Tiene 920 de vida y 6 de postura. Sin postura queda 3,6 s descubierto, y la araña le puede clavar la katana en el lomo desde atrás, de costado o llegando con una telaraña (con lluvia no hay telarañas) (`juego/arana/remate.gd`): saca el 5% de la vida (46) y no mata.
- La frase se corta si pierde la postura, si se la traga o cuando ruge al enojarse.
- El manotazo hace 14 y se desvía (gasta postura); pega a los 0,70 s, a menos de 11 del centro, del lado de la mano. Por atrás no llega.
- Enojado hace todo un 25% más rápido, también el salto y la lengua. Con la lluvia, del salto se sale con un dash: corriendo mojada no alcanza.

## El giro
- Gira a 0,7 radianes por segundo (40 grados; `GIRO` en `sapo.gd`), siempre dando pasos, también mientras apunta. Corriendo alrededor, o con un dash o una telaraña, se le gana el costado; caminando no.
- Las patas quedan clavadas en el piso mientras gira el cuerpo y se levantan de a una (`_pisar` y `_poner_patas` en `modelo_sapo.gd`). Si se cambia `GIRO`, `PASO_ADELANTA` tiene que ser la mitad de lo que gira en un paso (`GIRO * PASO / 2`).
- Las ondas y la lengua salen para adelante, torcidas a lo sumo 40 grados (`TUERCE`): parada de costado no le llegan. El manotazo sí, si está del lado de la mano.
- Si en 2 s no la puede poner de frente (`PACIENCIA`), salta, y se da vuelta en el aire.
- Prueba: `pruebas/probar_giro_sapo.gd`. Video: `pruebas/capturar_giro_sapo.gd`.

## El agua de los golpes
Rehecha en la v1.41, porque DrSaper la veía "muy 2d": antes era color plano con vetas de tinta, sin luz ni sombra. Ahora recibe la luz del terrario, tiene reflejos y hace sombra. Es solo dibujo. Celeste en los golpes secos, ámbar en los graves y el salto, rosa en la lengua.
- `juego/trofeos/agua.gdshaderinc`: el agua, compartida por todo lo demás (colores por profundidad y ondas chicas). La luz va en escalones, como el resto del juego.
- `aura_sapo.gd` y `bola_agua.gdshader`: lo que junta antes de pegar, una bola de agua en la mano (o en la boca) con luz propia y gotas que se le meten. Se enciende justo antes del golpe.
- `salpicadura.gd`: la copa de agua que revienta alrededor del tambor o del cuerpo, y la ola que se deshace. La copa y la ola se modelan en `terrario/fuentes/trofeos/ola.py`.
- `juego/trofeos/charco.gdshader`: el agua del piso, el charco del tambor y el rastro de la ola.
- `onda_redonda.gd`: el aro de agua (`onda_cresta.gdshader`), la espuma que lleva (`onda_espuma.gdshader`) y lo mojado en el piso y las paredes (`onda_pared.gdshader`). La forma está en `onda_forma.gdshaderinc`.
- El coletazo de la araña usa las mismas piezas, así que cambia igual.

## La lengua y la panza por dentro
Rehechas en la v1.43, con la misma regla que el agua: volumen, luz y reflejos en vez de dibujo plano. Es solo dibujo: daños, tiempos y la distancia a la llaga son los de antes.
- **Lengua:** la forma y el recorrido no cambian. `lengua.gdshader` le da relieve (`relieve`: pliegues, canal del medio y botones que sobresalen), luz en escalones y el brillo de la baba. La usa también la que cuelga en la casa.
- **Panza** (`estomago_sapo.gd`): la carne es una sola malla que `panza.gdshaderinc` llena de pliegues, cruzan el techo ondulando y por las paredes bajan hasta el ácido (sin agujero ni pliegues que se junten en un punto: a DrSaper le pareció un ano), y una onda los empuja como al tragar. `carne.gdshader` la pinta, `acido.gdshader` es el charco y `llaga.gdshader` la ampolla, que con cada corte abre un tajo (`herida`).
- La luz es propia y baja, a pedido de DrSaper: al entrar se apaga el sol y al salir vuelve.
- **La cámara no sale de la panza** (`_camara_adentro`, que le pasa a `CamaraArana.encierro`): DrSaper pidió que no se vea lo de afuera al moverla. Para que tenga lugar, la panza es más ancha para atrás (`RADIO`, `APARECE`). Si los pliegues salen más de 1,2, subir también `AIRE_CAMARA`.
- Fotos y video: `pruebas/capturar_lengua_estomago.gd`. Prueba: `probar_ataques_sapo.gd -- tragar`.

## Huesos
- `raiz`, `cadera`, `pecho`, `cabeza`, `mandibula`, `lengua`, `ojo_L/R`
- `brazo_L/R`, `antebrazo_L/R`, `mano_L/R`, `muslo_L/R`, `pantorrilla_L/R`, `pie_L/R`
- `tambor`, `papel_00` a `papel_16`, `borla_0` a `borla_4`

`L` es el costado izquierdo del sapo, el de piedra. El hueso `lengua` es la lengua que cuelga de la boca; la que ataca es `juego/jefes/sapo/lengua.glb` (mallas `tallo` y `punta`) y la mueve `lengua.gd`. Las dos se modelan en `fuentes/lengua.py`. `tambor` cuelga de `raiz`: las manos lo agarran por cuentas, no por peso.

## Prueba
`godot --headless --path juego --script res://jefes/sapo/pruebas/probar_modelo_sapo.gd`

Para filmar todos los movimientos: `juego/jefes/sapo/pruebas/capturar_animaciones_sapo.gd`.

## Propuesto, sin confirmar
- Que la piedra le tome el lomo y un costado entero, para distinguirlo de la araña.
- Los tiempos de los golpes: son un punto de partida para probar.
