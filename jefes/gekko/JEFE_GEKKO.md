# Jefe: Yamori, el Último Centinela

Cuarto jefe, elegido por DrSaper: un gekko soldado que sigue de guardia porque nadie le avisó que la guerra terminó. Lleva el casco de su general y, en la punta de la cola, el farol con el que pelea.

Está en el juego desde la v1.52 (`juego/jefes/gekko/`, `juego/terrarios/pelea_gekko.tscn`), con su portal en la cueva y su estatua (v1.66): camina por el piso, las paredes y el techo.

## Archivos
- `gekko.glb`: el modelo. 115 mil triángulos, 32 huesos, dos texturas y las animaciones: `reposo` (6 s, en bucle), dos poses quietas para mirar la fase 2, `acecho` y `cola_suelta`, y los movimientos del juego (`fuentes/movimientos_gekko.py`).
- `gekko.blend`: para Blender.
- `gekko_vistas.jpg` y `gekko_fase2.jpg`: capturas en Godot con el estilo cómic del juego.
- `fuentes/`: el código que lo genera. `python3 armar_gekko.py CARPETA` rehace todo en medio minuto. Las formas están en `piezas_gekko.py`, los colores en `pintura_gekko.py`. Usa `formas.py` de la mantis.
- `fuentes/capturar_gekko.gd` y `capturar_fase2_gekko.gd`: las fotos. Leen el `.glb` directo, sin importarlo al juego.

En Blender mira hacia -Y; en Godot, hacia +Z. El origen está en el piso. Está hecho en la medida del juego, con escala 1. El tronco se alarga al final (`LARGO` en `piezas_gekko.py`).

Pedido por DrSaper: mirada enojada y no triste (el párpado baja del lado del hocico), más distancia entre las patas de adelante y las de atrás, y los dedos de atrás apuntando para adelante. La bolita de la punta de la cola (`R_BOLA`) es idea suya: hace de tope para que el farol no se salga.

## Mallas
- `cuerpo` (termina en el muñón) y `ojos`, aparte para encenderlos.
- `cola` y `soga_cola` (el anillo donde se corta), `farol` y `papel` (lo que se enciende). Son lo que queda peleando solo en la fase 2.
- `armadura` (lomo y hombreras) y `casco`, que se le caen.

## La cadena (v1.58, pedida por DrSaper)
El farol está enganchado a una argolla de hierro en la punta de la cola con una cadena. En el juego la hace `juego/jefes/gekko/cadena_gekko.gd`: va sola de la argolla (hueso `soga`) al farol, cuelga, se tensa y suelta más eslabones si el farol se aleja. Para una animación nueva se mueven la cola (`cola1` a `cola7`) y el farol (`farol.llevar(punto)`), y la cadena los sigue. La malla `cadena` del modelo es para verla en Blender y en el juego se esconde. El largo colgando es `LARGO_SOGA`, en `piezas_gekko.py`.

Desde la v1.60 los eslabones son más grandes, y la cadena mide siempre lo mismo (`TOTAL`): la que no está afuera va enroscada en la punta de la cola. Al tirar el farol se desenrosca, y al volver se enrosca sola.

## Las animaciones (v1.60, pedidas por DrSaper)
Los gestos salen de `fuentes/movimientos_gekko.py`. Para cambiarlos se toca ahí y se rehace el modelo.
- Un ataque es una lista de poses con su segundo y su modo de llegar: `g` de golpe, `f` frenando, `o` se pasa y vuelve, `s` suave, `l` parejo. Los segundos de los golpes son los de `ataques_gekko.gd`.
- `claves` suma el resto: la cadera sale primero, la cabeza después y la cola al final (`ATRASO`); tras un golpe todo tiembla y se acomoda (`REBOTE`); la pata que cambia de lugar da el paso por el aire.
- El cuerpo no se mete en el piso: `clave`, en `armar_gekko.py`, lo endereza. Al armar imprime cuánto se metía cada gesto.

Encima de los gestos, `modelo_gekko.gd` agrega movimiento por código. No cambia por dónde pasan los golpes:
- `_serpentear`: la cola ondula siempre, pega un latigazo cada tanto, y el pecho respira. Se apaga en los golpes.
- `_arrastrar`: la cola llega tarde al girar y sigue de largo al frenar.
- `_contrapesar`: colgado del techo, el cuerpo hace contrapeso con la cola.

### Las patas (v1.63)
Las patas las lleva siempre `patas_gekko.gd`, menos en los gestos que no están en `PISA` (`modelo_gekko.gd`): cada una queda pegada donde pisó, también en para dónde apunta, y da un paso cuando el cuerpo se le va lejos o queda tirante. Las dos diagonales se alternan parejas (`ALTERNA`). No hay animación de caminar.

Articulaciones (v1.68): el lomo, el pecho y el cuello tienen dos vértebras cada uno (`lomo` y `lomo2`). Las poses y `torcer` dan un solo número y se reparte entre las dos. `hombro_L` y `anca_L` se adelantan con su pata, y cada dedo tiene su hueso (`dedo1_mano_L`): se despegan desde la punta al levantar la pata y se abren al apoyar, también en los ataques. Los hombros y los dedos van solo por código.

El peso (v1.68) está en `cuerpo_gekko.gd`: el cuerpo cuelga de resortes sobre las patas clavadas. Se sienta al arrancar, sigue de largo al frenar, se tumba al doblar, corre más bajo y se hunde con cada pisada. Al girar va primero la cabeza y la cadera llega tarde. En los ataques no actúa: manda la animación.

### La cola manda, el farol la sigue (v1.62)
Regla de DrSaper: "tiene que ser esta la que elija para donde ataca el faro no la cadena". En cada golpe con el farol, el ataque pone `modelo.cola_a` (a dónde apunta la cola) antes de mover el farol, y `_apuntar` arquea la cola entera hasta ahí.
- Farolazo: la cola se para en línea con la araña, pega el chicotazo, y el farol sale después (`SUELTA`) con `farol.chicotear`.
- Barrida: la cola gira adelantada (`ADELANTA`) y el farol viene atrás (`ATRASA`).
- Péndulo y pesca (v1.69): la cola es un látigo. En vez de `cola_a`, el ataque pone `modelo.latigo`, una función que dice para dónde va cada tramo; la punta va `LATIGO_ATRASA` más tarde que la base, así la fuerza viaja por la cola y pasa a la cadena. Toma envión para el lado contrario, cruza de un tirón antes que el farol y el cuerpo hace contrapeso (`CONTRAPESO_LATIGO`).

Para un golpe nuevo con el farol: primero `cola_a`, después `llevar` o `chicotear`. El momento y el lugar donde pega no dependen de la cola.

## Huesos
- `raiz`, `cadera`, `lomo`, `pecho`, `cuello`, `cabeza`, `mandibula`, `yelmo` (el casco)
- `cola0` (el muñón), `cola1` a `cola7`, `soga` y `cuelga` (el farol)
- `brazo`, `antebrazo`, `mano`, `muslo`, `canilla`, `pie` y `hombrera`, `_L/R`

`L` es la izquierda del gekko (+X).

## La pelea, fase 1 (v1.54)
Los números están en `ataques_gekko.gd`; cómo pega cada uno, en `combate_gekko.gd`; qué hace y cuándo, en `gekko.gd`. Brillo claro: se desvía. Brillo rojo: no. La llama del farol crece antes de cada golpe del farol.

En el piso hace dos o tres ataques, se trepa y sigue desde arriba:
- `ronda`: mordida, mordida y farolazo, que deja fuego, salvo que se lo desvíen. Si siempre se esquiva antes de tiempo, el farolazo tarda.
- `barrida`: el farol al ras (F o saltar), dos veces. A veces la segunda viene a media altura (solo F): antes levanta la cola y el farol. La segunda deja un anillo de fuego por donde pasa el farol; si se la desvían, se apaga (`_sembrar_fuego`).
- Los combos largos (v2.12, `TANDAS` en `ataques_gekko.gd`), armados con pedazos de los de arriba: `vaiven` (una vuelta, una mordida y el farol por arriba) y `caceria` (mordida, mordida y la embestida roja).
- `embestida`: roja, dash al costado. Agazapado va a media velocidad (`lento`), para que se vea venir.
- Dónde le entran los cortes (v1.74): `zonas_gekko.gd`, una cápsula por parte del cuerpo pegada a sus huesos (antes eran dos fijas y dejaban afuera casi toda la piel: patas, cola, casco). Si cambia el modelo, correr `probar_zonas_gekko.gd`.
- Regla de DrSaper (v1.71): "poder hacer parry a todo menos a los ataques rojos". Rojos son solo `embestida`, `chasquidos` y `caida`: el farol, la luz que tira y los ojos se ponen rojos (`_peligro`), y en la caída también la sombra. Nada que se desvíe usa rojo.
- `pendulo` (techo): el farol cruza tres veces, cada vez más rápido.
- `pesca` (techo): el farol la sigue y cae dos veces. Desviarlo lo despega.
- Los dos del techo llegan hasta `PENDULO_LLEGA` y `PESCA_LLEGA` desde abajo de él (v1.70; antes el farol cruzaba toda la arena). Primero se le pone encima (`TECHO_CERCA`) y mientras pega la sigue despacio: alejándose se zafa.
- `salto` (pared): se le tira encima. Desviarlo lo deja abierto.
- `chasquidos` (pared), la llave: una telaraña antes del tercero lo baja. Es lo único que le rompe la postura, si ya estaba al borde (tiembla).

En el piso aguanta tres cortes seguidos y con el cuarto se va a la pared. Arriba, dos cortes lo despegan. Si la araña se queda colgada, la va a buscar. Cuantos más ataques pasan sin que haga uno, más le toca (`_ganas`).

## La fase 2 (v1.56)
Gastados 270 de sus 670 de vida (v2.11: la segunda parte son 400) se le caen el casco y la armadura, y suelta la cola. Arranca siempre con la misma vida, por fuerte que sea el golpe. Si está trepado, primero se cae. `oscuras_gekko.gd` lleva los ataques de él y `cola_gekko.gd` es la cola.
- La cola (v1.69) cae y queda tirada con el farol prendido: no pelea ni se le pega, y se apaga cuando muere él. Antes peleaba sola a los saltos y a DrSaper no le gustó.
- Él, desde la pared o el techo, con un chasquido antes: `picotazo` (se tira y muerde; a veces sigue con `mordida`), `rebote` (salta de la pared, cae al piso mordiendo y desde el piso salta a la pared de enfrente, dos veces, y una mordida final), `lengua` (dos lengüetazos derechos; en vez del chasquido, antes de cada uno la saca, le cuelga latigueando y le suena la garganta, `gekko_lengua`; la guarda de golpe y ahí sale). Todo se desvía. Lo bajan solo la última mordida del rebote y el segundo lengüetazo, y queda abierto 1,1 s (`ABRE_FASE2`).
- Las tandas (v2.11, `ENCADENA`): no descansa entre rebote y lengua, ni entre lengua, picotazo y mordidas.
- Aguanta tres desvíos fijos antes de quedar al borde (`desvios` en `gekko.tscn`), no según la vida.
- La `cazada` (v2.12): si ella lleva `CAZA_TARDA` trepada, salta hasta donde está, en la pared o el techo, y la muerde. Se desvía; si entra, se cae.
- La llave es la `caida`: la sigue por el techo con tres chasquidos y una sombra en el piso, y se deja caer. Al tercer chasquido deja de seguirla, la sombra se pone roja fuerte y del tamaño justo del golpe, y gruñe: desde ahí hay 0,67 s para salir. No se desvía. Con un dash en cualquier momento de esos queda panza arriba, y al borde pierde la postura.
- El camuflaje (v1.82, `_camuflarse` en `gekko.gd`): cada dos a cuatro ataques se borra contra la pared, camina sin ruido unos tres segundos (`CAMUFLA_DURA`) y ataca desde otro lado; solo se le ven los ojos, y la piel vuelve apenas arranca el ataque, así los avisos se ven igual. Una telaraña o un solo corte mientras está así lo tiran abierto. La cámara fijada con la Q se suelta sola, y no lo puede fijar hasta que se lo vea de nuevo (`se_esconde`). `modelo.camufla` va de 0 a 1: las escamas dejan de dibujarse una por una y `camuflaje.gdshader` repite lo que tiene atrás, un poco ondulado si camina.

Pruebas: `juego/jefes/gekko/pruebas/` (cada ataque con su respuesta, a 30, 60 y 120 cuadros, y una pelea entera con semilla) y `juego/pruebas/probar_gekko.gd`. Fotos: `juego/pruebas/capturar_ataques_gekko.gd` y `capturar_fase2_gekko.gd`.

Los ojos en la oscuridad (v1.64): `ojos_gekko.gd` les pone un halo que de lejos se agranda, una luz ámbar que le alumbra la cara y la pared, y una estela en los saltos. Brillan a `OJOS`; al morir se apagan. La arena se oscurece con `NOCHE`, en `gekko.gd` (0,9 desde la v1.84, para que el camuflaje sirva: queda la luna, el farol caído y poco más).

## La música (v1.59)
`juego/sonido/generar_musica.py` (`gekko`) la arma desde cero: una marcha para un ejército de uno. Va en cinco por compás, como contaba las noches (el quinto golpe es la raya que cruza), en escala ritsu (D E G A B).
- Fondo: el shō (órgano de boca de la corte) es la luna, el viento entra por los agujeros del papel y lejos una caracola de guerra llama a una tropa que no está.
- Fase 1: el tambor grande con mazo blando marca el paso, la armadura suena con cada paso, la flauta fue lleva el tema y abajo la chirimía. Después pasa lista: llama tres veces y no contesta nadie; contesta la caracola, que es él.
- Fase 2: la marcha se desarma (`pulso_hasta = 2` en el nodo Musica): el tambor pierde la cuenta, el kokyū llora el tema en hirajōshi (D E F A Bb), la caracola se queda sin aire y una nota fina que tiembla es la llama del farol.
Ningún chasquido en la música: los suyos avisan sus ataques.

Falta: seguir puliendo cómo se mueve (pedido de DrSaper).

## La muerte: la última guardia (v1.73, elegida por DrSaper)
Está en `juego/jefes/gekko/muerte_gekko.gd`, con los tiempos arriba, y solo corre jugando. Va rengo hasta la ventana, trepa, se le suelta una mano y resbala, llega, chasquea tres veces cada vez más bajo, el farol tirado parpadea y se apaga, se le apagan los ojos y queda pegado. Después su tablita se da vuelta en el tablero (`dar_vuelta_la_suya`, en `arena_guardia.gd`) y la cámara sale por el lado de la puerta de la casa.
- Todo va por código: no usa animaciones nuevas. `modelo.rendido` suma la pose antes de apoyar las patas; en `patas_gekko.gd`, `sueltas` deja una pata colgando, `arrastrar` las hace resbalar y `apoya` las reparte entre el piso y la pared.
- El primer corte de cámara ahorra el camino hasta la pared. Si la saltean, lo camina entero.
- En la pared nada puede pasar el vidrio de la ventana (v1.80): la panza baja como mucho `PEGADO` y la cabeza no se agacha. La prueba lo mide.
- Prueba: `pruebas/probar_despedida.gd -- gekko` y `-- gekko_salteada`; fotos: `pruebas/capturar_despedida.gd -- gekko fotos=CARPETA:1,2,3`.

## Elegido por Claude, sin confirmar
Los números de la pelea.
El kanji del farol (守, guardar), los remiendos, la media luna quebrada, el cordón del lomo, las rayitas que cuentan las noches de guardia, el tamaño y las bandas del cuerpo.
