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
- `combo_largo`: dos, pausa, tres más y dos remates con las dos hoces.
- `medialunas`: dos tajos que sueltan una medialuna cada uno, y ella se tira atrás.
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

## La pelea (v0.99)

Pelea a 1,75 veces los tiempos que figuran en este archivo y en el código (`RAPIDEZ` en `mantis.gd`, pedido de DrSaper):
ataques, movimientos y descansos. No se apuran su presentación, el rato que está cubierta ni el que queda sin postura, y
los brillos de aviso se cuentan en segundos de verdad. El remate de cada combo entra aunque la araña esté en el respiro
del golpe anterior (`Golpe.remata`); los del medio la aturden solo 0,25 s, para que llegue a desviar el que sigue.

`mantis.gd` decide qué hace; `combate_mantis.gd` lleva el ataque que está haciendo; `ataques_mantis.gd` tiene los tiempos
y los daños; `efecto_hoz.gd`, las medialunas y las hoces del piso. Los números los eligió Claude: son para ajustar jugando.

- **Daño** (la araña tiene 100): combo 9, 9, 10, 10, 18. Contesta 22. Desenvaine 24. Tijera 9, 9 y la roja 26. Ráfaga
  8 cuatro veces y 12. Fase 2: contesta 26, combo largo 9, 9, 10, 10, 10, 16, 18, medialunas 12 cada una y 20 el remate,
  clavada 16 y 26 las del piso, gancho 10, 12 (la levanta) y 20 en el aire. Después de un golpe de lleno la araña no
  recibe otro por 0,6 s, así que un combo entero no entra completo.
- **Avisos**: la hoja brilla crema 0,35 s antes de cada golpe que se desvía, y roja 0,62 s antes de los que no.
- **Elige** por distancia y peso, sin repetir el último. Después de cada ataque descansa: ahí se le pega. En la fase 2 es
  más agresiva (v1.08): descansa la mitad, ataca tres veces antes de alejarse, arranca atacando y amaga más.
- **Para cortes** (v1.08): si le encadenan cortes con menos de 1,3 s entre uno y otro, el cuarto lo para el 80% de las
  veces y del quinto en adelante el 95% (`PARA`), corta el combo de la araña y contesta con un arrebato
  (`AtaquesMantis.ARREBATOS`): cinco golpes, todos se desvían. No para el cargado, ni por atrás, ni sin postura, ni
  justo cuando está pegando. Pegarle de a dos o tres y esperar es siempre seguro.
- **Se cubre** a veces al terminar un descanso con la araña cerca: desvía lo que venga de frente y contesta con un tajo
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
- **Postura**: aguanta 3. Desviarle un golpe fuerte gasta 1, uno de los chicos 0,3. Al perderla queda 3 s descubierta, y la araña le puede
  clavar la katana en la espalda (`juego/arana/remate.gd`): saca el 20% de la vida (92) y no mata.
- **Honor**: si le desvían el remate inclina la cabeza; si vence a la araña, la despide con una reverencia.

Pruebas: `probar_ataques_mantis.gd -- golpes|desvio|varia|cubre|caida|pegada|lejos|pelea` (se pueden correr a la vez) y `probar_mantis.gd`.
Video: `filmar_pelea_mantis.gd`.

## Cómo camina (v1.02)

No es una animación de Blender: lo calcula `_caminar` en `modelo_mantis.gd`, así sirve para cualquier rumbo y velocidad.
Hasta 8 m/s camina por turnos (`PATAS`: la de atrás y enseguida la de adelante del otro lado), con zancadas largas que
pisan adelante del cuerpo y terminan atrás. Más rápido es una embestida y da pasos sueltos de a dos. `_acompanar` mueve
cadera, pecho, abdomen, kimono y bufanda con el paso. Los pies apoyados no patinan: lo mide `probar_modelo_mantis.gd`.
Video: `filmar_caminar_mantis.gd`.
