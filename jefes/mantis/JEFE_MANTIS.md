# Jefe: la mantis ninja

Pedido por DrSaper: una mantis religiosa verde, ninja, que asuste. Kimono negro con crema, ajustado y con puntas rotas; capucha y máscara con solo los ojos a la vista, finitos y crema pálido; pose agachada y quieta. La **fase 1** no tiene nada violeta. La fase 2 está abajo.

Todavía no pelea ni está en ningún terrario: es solo el modelo.

## Archivos
- `mantis.glb`: el mismo que `juego/jefes/mantis/mantis.glb`. 106 mil triángulos, 50 huesos, dos texturas y la animación `reposo` (5 s, en bucle).
- `mantis.blend`: para Blender.
- `mantis_vistas.jpg`: capturas en Godot con el estilo cómic del juego.
- `fuentes/`: el código que lo genera. `python3 armar.py CARPETA` rehace todo en menos de un minuto (`pip install bpy numpy scipy scikit-image opencv-python-headless`). Las formas y proporciones están en `piezas.py`; los colores y dibujos, en `pintura.py`.

**Tamaño en el juego:** casi el de la araña, a pedido de DrSaper, para que sea un duelo mano a mano. El importador de Godot la achica a 0,38 (`nodes/root_scale` en `mantis.glb.import`): queda de unas 3 de alto y 3,7 de largo. Para cambiarlo alcanza con ese número y volver a importar. `capturar_tamano_mantis.gd` la muestra frente a la araña.

En el archivo, parada mide unas 8 unidades hasta la cabeza y 9,6 con las antenas; `reposo` la agacha 0,7 (`AGACHA` en `armar.py`). El origen está en el piso. En Blender mira hacia -Y; en Godot, hacia +Z.

## Mallas
- `ojos`: aparte, para ponerlos rojos en la fase 2.
- `cuerpo`: cabeza, colmillos, capucha y máscara, tórax, abdomen y las cuatro patas de andar.
- `patas`: las dos de adelante. Van aparte para poder soltarlas en el cambio de fase.
- `kimono`: falda cruzada con cola, torso, cuellos, mangas y bufanda.
- `faja`: faja, cordón y nudo con dos puntas.

## Fase 2 (imagen de prueba, `mantis_fase2.jpg`)
Según el dibujo de DrSaper: pierde los dos brazos, las mangas quedan vacías, los ojos se ponen rojos, crece un poco y de la espalda le salen dos hoces fantasma violetas, estilo Susanoo.
- `juego/jefes/mantis/hoces.glb`: la malla, hecha por `fuentes/hoces.py` (`python3 hoces.py CARPETA`). Se cuelga del hueso `pecho`. Tiene cuatro huesos por lado (`hoz1` a `hoz4`, `_L` y `_R`; el 1 y 2 son el brazo, el 3 y 4 la hoja) y la animación `flotar`.
- `hoz_fantasma.gdshader` (cuerpo, con el fuego en movimiento) y `hoz_halo.gdshader` (contorno y resplandor).
- `pruebas/capturar_fase2_mantis.gd` arma y captura la escena; ahí está el tamaño (en el juego es 1,5 veces la fase 1 desde la v1.08: DrSaper la pidió un poco más grande).
- `mantis_fases.blend`: las dos fases lado a lado, con colores, tinta, esqueletos y la animación de reposo de cada una. Lo hace `fuentes/fases.py` (`python3 fases.py mantis.blend CARPETA [render]`) y es solo para ver y editar: el juego usa los `.glb`.

## En el juego (v0.90; los ataques, abajo en "La pelea")
- Se entra por el círculo violeta del terrario de la casa: `juego/terrarios/pelea_mantis.tscn`. La arena es `arena_tatami.tscn`.
- Personalidad elegida por DrSaper: entre asesina callada y maestra con honor.
- `entrada_mantis.gd`: la presentación. Una neblina densa cubre casi toda la arena y ella aparece cerca, con los ojos encendidos; acecha, se va caminando hacia atrás y espera en guardia. Al empezar de nuevo solo inclina la cabeza.
- `mantis.gd`: la mide caminando en círculo, acecha agazapada, se le aparece al lado de golpe y vuelve a su distancia. Recibe golpes (460 de vida) y a media vida pasa a la fase 2, donde hace lo mismo más rápido.
- `cambio_mantis.gd`: el cambio de fase, 4,8 segundos (los tiempos y los empujones están arriba del archivo). Empuja a la araña sin sacarle vida, se le caen los brazos y queda vencida; la arena se oscurece, se le encienden los ojos en rojo, junta violeta y estallan las hoces con otro empujón; las cruza en el aire y sigue. Mientras dura no le baja la vida, ni con golpes ni con veneno, y de la fase 1 no se la puede matar de un golpe. Se filma con `filmar_mantis.gd -- CARPETA 6.5 cambio [costado]`.
- `modelo_mantis.gd`: el aspecto, la mirada, los pies que pisan y la transformación.
- Pruebas: `pruebas/probar_mantis.gd`, `pruebas/capturar_mantis.gd` y `pruebas/filmar_mantis.gd`.

## Ataques de la fase 1
Las poses están en `fuentes/ataques.py` (`python3 ataques.py CARPETA`, unos segundos; después copiar `mantis.blend` y `mantis.glb`). Si se rehace el modelo con `armar.py`, hay que correrlo después. Los tiempos de cada golpe y cuánto avanza están en `juego/jefes/mantis/ataques_mantis.gd`; si cambia una pose, revisar los dos.
- `combo`: dos tajos, pausa con las dos hojas arriba, dos cruzados y un remate con las dos.
- `guardia` y `contesta`: espera con las hojas cruzadas, desvía, y contesta con un golpe fuerte.
- `desenvaine`: agazapada y quieta, cruza la arena de un tajo y queda de espaldas plegando la hoja.
- `tijera`: dos golpes, abre las dos hojas y las cierra. Es la roja: no se desvía.
- `rafaga`: frena un segundo con los brazos abiertos y mete cinco seguidos avanzando; al final queda vencida un rato.

Se filman con `pruebas/filmar_ataques_mantis.gd`. 

## Ataques de la fase 2
Las hace `fuentes/ataques_hoces.py` (`python3 ataques_hoces.py CARPETA`, siempre después de `ataques.py`): el cuerpo va a `mantis.glb` y las hoces a `hoces.glb`, con los mismos nombres. `hoces.blend` es el de las hoces. `hoces.py` solo da la malla: el `hoces.glb` del juego sale de `ataques_hoces.py`.
- `guardia_2` y `contesta_2`: el parry, con las hoces cruzadas adelante.
- `segada`: el combo largo desde la v1.42. Dos cortes, se agacha y barre el piso con una hoz, y remata con las dos.
- `combo_largo`: el de antes, con siete golpes. Ahora solo lo usa el arrebato.
- `medialunas`: dos tajos que sueltan una medialuna cada uno (la segunda, agachada y al ras), y ella se tira atrás.
- `cruce`: guarda las hoces a los costados, agachada, y un solo tajo que cruza la arena.
- `clavada`: la roja. Clava las hoces, se marca el piso donde está la araña y salen de abajo: hay que irse o saltar. Tarda en arrancarlas.
- `gancho`: un tajo, el gancho que la tira para arriba y un segundo golpe en el aire.

`efecto_hoz.gd` dibuja la medialuna y las hoces del piso (`efectos_hoces.glb`).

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

## La pelea nueva (v1.42): un duelo por turnos

Pedido y aprobado por DrSaper (2026-12-26). La idea: hay que atacar en el momento justo, y esperar no alcanza para ganar. No se le
subió la vida ni se tocaron los tiempos del parry. Siguen iguales los anuncios, las fintas y que esquive el ataque en caída. Los números
los eligió Claude; están arriba de `mantis.gd`, `ataques_mantis.gd` y `cruce_mantis.gd`.

**El turno de la araña.** Después de cada ataque descansa, y son tres cortes: mientras se los dan no interrumpe (`ESPERA_CORTE`). El
cuarto lo para siempre y contesta con el arrebato. Si justo está pegando, o en el arrebato, los cortes le rebotan y sigue con lo
suyo. La cuenta vuelve a cero cuando la araña deja de cortar 1,3 s. No para el cargado ni por atrás, y descubierta le entran todos.

**La postura.** Desviarle golpes la deja al borde: todo el cuerpo le tiembla. Romperla, solo con la llave de cada fase. Si la llave
sale bien y todavía no estaba al borde, queda abierta un rato pero no se le puede clavar la katana.

- **Llave de la fase 1, el contragolpe.** Si le dieron los tres y pararon, a los 0,5 s tira un solo tajo (20 de daño). Se desvía
  con F. Si no la atacan no viene nunca.
- **Llave de la fase 2, la clavada.** Dejar la marca con un dash a último momento: las hoces le quedan enterradas, forcejea y no las
  puede sacar. Al borde la hace más seguido. Desde lejos solo hay que cuidarse de la marca; de cerca, también de las hoces.

**Fase 2, dos respuestas por combo.** Lo que brilla crema va con F y lo rojo pide otra cosa. Contestarlo justo vale como un desvío.

| Ataque | F | Lo rojo |
| --- | --- | --- |
| Combo largo | los dos cortes y el remate | la medialuna baja: saltarla |
| Medialunas (y el salto) | la primera medialuna y el remate | la segunda, baja: saltarla |
| Gancho | el primero y el último | el gancho: dash al costado |
| Clavada | | dejar la marca |

**Roba el turno.** Cada 3 o 4 ataques de la fase 2, en vez de descansar cruza las hoces (0,6 s) y ataca de nuevo. Pegarle ahí es darle
a las hoces, y contesta con un tajo.

**El último cruce** (`cruce_mantis.gd`). Con 1 de vida no cae. Aguanta de pie, se aleja, guarda las hoces y se agacha; baja la luz y se
tapa la música. Espera quieta un rato que cambia cada vez (entre 1 y 3,2 s) y cruza la arena de un solo tajo, con el brillo de
aviso de siempre. Desviarlo con F termina la pelea y arranca su muerte. Si no, saca 26 y lo repite. Mientras tanto nada más le
hace daño, y si la araña está trepada espera a que baje.

**Sin carteles** (v1.45, pedido de DrSaper: se tiene que entender viendo el juego). Lo rojo se explica en el piso: antes de la medialuna
baja sale una hilera de brasas al ras, del ancho que va a barrer; antes del gancho se dibuja una franja angosta por donde va a pasar; la clavada ya
tenía su marca (`_senalar` en `combate_mantis.gd`). Al tercer corte le brillan las hoces: el que sigue lo para. Al robar el turno,
las hoces chocan con un chispazo.

Medido con una araña automática, contando el daño que recibe (tiene 100 de vida, más las moscas): cortando sin parar, entre 350 y
570; respetando los turnos y contestando bien 3 de cada 4, entre 210 y 340; contestando todo, entre 50 y 140. Tarda entre uno y dos
minutos. Desviando sin atacar no le saca nada.

Prueba: `probar_duelo_mantis.gd -- turnos|contragolpe|baja|gancho|robo|clavada|cruce|solo_f`.

## La pelea (v0.99)

Pelea a 1,75 veces los tiempos que figuran en este archivo y en el código (`RAPIDEZ` en `mantis.gd`, pedido de DrSaper):
ataques, movimientos y descansos. No se apuran su presentación, el rato que está cubierta ni el que queda sin postura, y
los brillos de aviso se cuentan en segundos de verdad. El remate de cada combo entra aunque la araña esté en el respiro
del golpe anterior (`Golpe.remata`); los del medio la aturden solo 0,25 s, para que llegue a desviar el que sigue.

`mantis.gd` decide qué hace; `combate_mantis.gd` lleva el ataque que está haciendo; `ataques_mantis.gd` tiene los tiempos
y los daños; `efecto_hoz.gd`, las medialunas y las hoces del piso. Los números los eligió Claude: son para ajustar jugando.

- **Daño** (la araña tiene 100): combo 9, 9, 10, 10, 18. Contesta 22. Desenvaine 24. Tijera 9, 9 y la roja 26. Ráfaga
  8 cuatro veces y 12. Fase 2: contesta 26, combo largo 9, 9, la medialuna baja 14 y 20,
  medialunas 12 cada una y 20 el remate, clavada 16 y 26 las del piso, gancho 10, 12 (la levanta) y 20 en el aire. El
  último cruce, 40. Eso es lo que dice la tabla: en la fase 2 y en el cruce saca el 65% (`FASE2_DANO`, v1.49, pedido de DrSaper
  porque mataba al tercer error). Después de un golpe de lleno la araña no
  recibe otro por 0,6 s, así que un combo entero no entra completo.
- **Avisos**: la hoja brilla crema 0,35 s antes de cada golpe que se desvía, y roja 0,62 s antes de los que no.
- **Elige** por distancia y peso, sin repetir el último. Después de cada ataque descansa: ahí se le pega. En la fase 2 es
  más agresiva (v1.08): descansa la mitad, ataca tres veces antes de alejarse, arranca atacando y amaga más.
- **Para cortes**: tres entran, el cuarto lo para siempre (ver "La pelea nueva").
- **Se cubre** a veces, en la fase 1, al terminar un descanso con la araña cerca: desvía lo que venga de frente y contesta con un tajo
  fuerte. Por atrás le entra, y el ataque cargado le rompe la guardia.
- **Esquiva el ataque en caída** siempre (pedido de DrSaper): cuando la araña le cae atacando a menos de 6, se corre de un
  dash y ataca. Vale en cualquier momento, también atacando o sin postura (después sigue descubierta lo que le faltaba).
  Si igual la hoja la alcanza, no le hace nada. Cuenta cualquier corte empezado en el aire.
- **Pegada a ella** en la fase 2 (pedido de DrSaper: antes las hoces pasaban por detrás de la que estaba a menos de 2,5 y no
  le hacían nada). Tres cosas: las hoces cortan también lo que queda entre su cuerpo y la hoja (`Filo.cuerpo`); a menos de
  `PEGADA` suele hacer el `empujon` (8 de daño, se desvía; si entra la tira para atrás y sigue con otra cadena); o el
  `salto`, que se aleja 5,5 mientras prepara las medialunas (contra la pared no lo hace). El empujón no depende de por
  dónde pasen las hojas: alcanza a la que esté a menos de `EMPUJA_CERCA` y de frente.
- **Lejos** (v1.17): si la araña se va a más de `RONDA_LEJOS` (11), le da 1,2 s más y se le tira igual; en la fase 1, con el
  desenvaine, que cruza hasta 20.
- **Anuncios** (`ANUNCIOS`, pedido de DrSaper: no se distinguía un combo de otro): antes de cada cadena se clava unos 0,4 s en
  una pose que es solo de esa, con su sonido. Combo: las dos hojas al cielo. Tijera: agachada, las dos apuntando adelante.
  Ráfaga: brazos abiertos. Desenvaine: agachada, plegadas en la cintura. Combo largo: las hoces en V atrás. Gancho: una
  arrastrando el piso. Medialunas: las dos abiertas y bajas. Clavada: las dos derecho arriba. En la fase 1 las puntas se
  encienden, porque son finas y oscuras. Si cambia de cadena a mitad de camino, antes hace la pose de la nueva. Las que
  contesta (tajo y arrebato) y las de cerca (empujón y salto) salen sin anuncio. Poses: `pose_*` en `ataques.py` y
  `ataques_hoces.py`.
- **Fintas** (`FINTAS`): el 30% de los ataques (40% en la fase 2) frena un golpe con las hojas arriba, brilla un instante,
  espera 0,5 s y recién pega, con su aviso de siempre. Mientras amaga la sigue girando.
- **Finales** (`FINALES`): el 20% de las cadenas (30% en la fase 2) sigue con otra a mitad de camino. Las dos primeras
  veces que hace cada ataque va limpio: sin finta ni cambio.
- **Postura**: aguanta 3, pero desviarle golpes solo la deja al borde (ver "La pelea nueva"). Al perderla queda 3 s
  descubierta, y la araña le puede clavar la katana en la espalda (`juego/arana/remate.gd`): saca el 20% de la vida (92)
  y no mata.
- **Honor**: si le desvían el remate inclina la cabeza; si vence a la araña, la despide con una reverencia.

Pruebas: `probar_ataques_mantis.gd -- golpes|desvio|varia|cubre|caida|pegada|lejos|pelea` (se pueden correr a la vez) y `probar_mantis.gd`.
Video: `filmar_pelea_mantis.gd`.

## Cómo camina (v1.02)

No es una animación de Blender: lo calcula `_caminar` en `modelo_mantis.gd`, así sirve para cualquier rumbo y velocidad.
Hasta 8 m/s camina por turnos (`PATAS`: la de atrás y enseguida la de adelante del otro lado), con zancadas largas que
pisan adelante del cuerpo y terminan atrás. Más rápido es una embestida y da pasos sueltos de a dos. `_acompanar` mueve
cadera, pecho, abdomen, kimono y bufanda con el paso. Los pies apoyados no patinan: lo mide `probar_modelo_mantis.gd`.
Video: `filmar_caminar_mantis.gd`.
