# Jefe: Kiyohime, la serpiente

Quinto jefe. Una pitón blanca enorme, orgullosa, enroscada en la campana de cobre de un templo, que en realidad es la pantalla caída de su lámpara. Se entra a su pelea por su portal. Pelea en su terrario (`juego/terrarios/arena_serpiente.tscn`); para mirarla quieta está `ver_kiyohime.tscn`, en la pecera vacía. Su estatua (v1.96) está en la cueva de los portales: enroscada en la campana, con el obi en piedra más oscura; la campana brilla como los ojos. La rota perdió medio moño y un pedazo de la rosca. Ganarle se guarda como `serpiente`; deja su obi, que la araña usa de arma (`juego/trofeos/obi.gd`), y su campana colgada en el terrario.

Pedido por DrSaper: el obi y la campana; cara de serpiente y no de mujer, con la máscara enganchada al costado; la serpiente blanca, con la paleta jade y cobre.

## Archivos
- `kiyohime.glb`, `campana.glb` y `kiyohime.blend`. El juego usa copias en `juego/jefes/serpiente/`.
- `fuentes/`: `python3 armar_kiyohime.py CARPETA` rehace todo en unos segundos. Las formas están en `piezas_kiyohime.py` y los colores en `pintura_kiyohime.py`. Después hay que copiar los dos `.glb` al juego.
- Mallas: `cuerpo`, `cara`, `boca` (paladar, dientes y lengua), `ojos`, `antifaz` (la máscara), `cordon` (el que la ata), `obi` (la faja), `lazo` (el moño), `cordon_obi`, `capucha` y `puntas` (las dos de la fase 2). Ninguna se puede llamar igual que un hueso: Godot le cambia el nombre al hueso.

En el modelo está estirada: el hocico en el origen y la cola hacia atrás. Mide 80 de largo y unos 2,3 de grueso; enroscada, con el moño, unos 13 de alto.

La campana es de cobre pulido, con ventanas de triángulos como el obi. La luz de adentro es la malla `lumbre`, que brilla sola y late; `calor` en `campana.gd` la sube. Mide 2,1 de radio y 7 de alto, más el asa.

## Huesos
- `v00` a `v76`, una vértebra por metro, sueltas: no cuelgan una de otra, el juego pone cada una en su lugar.
- `cabeza`, `mandibula`, `lengua1` a `lengua3`, `mascara`.
- `nudo`, `ala1` y `ala2` (los lazos del moño), `_L/R`.
- Las tiras de tela (`TIRAS` en `piezas_kiyohime.py`) llevan tres hileras de huesos sueltos, el medio y las dos orillas (`_La`, `_Lb`): `cinta00` a `cinta08` con `borde`, las del moño; `punta00` a `punta19` con `orilla`, las largas del obi desatado.

## Cómo se mueve
No hay animaciones de Blender. `cuerpo_serpiente.gd` calcula el cuerpo:
- La guía avanza por el piso con `avanzar` o `enroscar` y deja una huella. Cada vértebra pasa por donde pasó la de adelante, así que se desliza y no patina.
- Donde el cuerpo se cruza, se apoya encima. La pila de la rosca se arma y se desarma sola con eso.
- Los primeros 15 metros van en el aire y son una vara elástica (`_levantar`): arranca de cómo estaba en el cuadro anterior, mide siempre lo mismo y reparte la curva, con un tope de doblez en cada vértebra (`DOBLA`). Si no llega, no llega la cabeza, pero el cuello no se quiebra. Con `rapidez_cuello` alta (un mordisco) dobla más y llega justo. Una mordida es mover `cabeza_en` y subir `rapidez_cuello`.
- El cuello rodea la campana o le pasa por arriba (`tesoro`).
- La cabeza choca con el piso (`_apoya`): `APOYOS` son sus puntos más bajos, con la mandíbula abierta y la máscara. Si cambia la forma de la cabeza, corregirlos. Al errar un mordisco baja hasta clavar los dientes.
- No se mete en sí misma: `DURO` es lo más que se aplasta al cruzarse, y `_correr_de_si_misma` apoya el cuello y la cabeza sobre el cuerpo. Para atrás anda de a poco (`_recular`): de a puntos de la huella iba a los tirones, y la ropa con ella.
- La tela choca adentro de las mismas vueltas en que se arma (`_fuera_de_todo`), y al tocar pierde el rebote (`_al_rozar`): si no, tiembla.
- La araña choca con todo el cuerpo (`_chocar` en `kiyohime.gd`) y, si le cae encima, resbala para un costado (`resbala_para`); trabada entre dos vueltas, se la sacude (`saca_para`). No chocan el tramo que viene a los latigazos (`LATIGO`) ni, para el que está en el piso, el anillo del abrazo. Atacando, el dash le pasa por abajo.
- Sin rosca (`suelta`, fase 2) acelera con `acelera`, frena resbalando y se apura en cada curva de la onda.

`modelo_kiyohime.gd` le suma la respiración, la lengua, la boca (`boca`, de 0 a 1), la mirada (`mirar_a`), el moño, las cintas y la máscara. `quietud` en 1 la deja inmóvil: es para la calma de antes de atacar.

Para la fase 2:
- `capucha`, de 0 a 1, la abre. Es una malla pegada al cuello con una forma `abierta`. Mientras está abierta, lo que el cuello se tuerce pasa más abajo, y la cabeza puede ir a escuadra.
- `soltar("mascara")` y `soltar("obi")` sacan las piezas; al soltar el obi aparecen las puntas. `pedazo("antifaz")` da una máscara suelta para tirarla al piso.
- Las cuatro tiras las mueve `tela_kiyohime.gd`: caen con peso, el aire las frena de plano, flamean si van rápido y las orillas llegan tarde. Las constantes están arriba. En un golpe, `puntas[k]` es una función que dice dónde va cada parte, de 0 a 1; al sacarla vuelven a colgar. `puntas_en[k]` es dónde quedó y `nace_punta(k)` de dónde sale.
- Por adentro es cobre y no roja: el rojo avisa lo que no se desvía.
- Las alas tienen huesos propios (`capa00` a `capa09`, `_L/R`). Si el cuello dobla mucho o está contra el piso, `_plegar_capucha` cierra la capucha entera y pareja (`_abierta`), no costilla por costilla, y se vuelve a abrir sola. Las costillas angostas de abajo se pliegan aparte. Mientras se ve la capucha, el cuerpo va sin la piel que ella tapa (`TAPA`), para que no asome.
- Para mirarla: `ver_kiyohime.tscn`, tecla 4.

Los largos y grosores están dos veces, en `piezas_kiyohime.py` (`medidas`, `VERTEBRA`, `LARGO`) y en `cuerpo_serpiente.gd` (`radio` y las constantes): si cambia uno, cambiar el otro.

## La pelea, fase 1
No deja la campana. 1000 de vida; aguanta seis desvíos. Los combos son fijos y salen según dónde está la araña:

| Combo | Cuándo | Golpes |
|---|---|---|
| desprecio | media distancia, o colgada | mordida, pausa, mordida larga |
| bicho | a un costado | coletazo, coletazo de vuelta, mordida |
| tesoro | pegada a la campana | campanazo, campanazo, mordida corta |
| leyenda | media distancia, desde el 88 % de la vida | mordida, coletazo, abrazo rojo |
| fuera | lejos, o colgada | piedra, piedra, mordida larguísima |
| paciencia | le sacaron 130, desde el 80 % | tres mordidas rápidas, pausa, mordida fuerte; las cuatro llegan hasta donde esté (pedido de DrSaper) |

Bajo el 65 % a veces encadena dos. Al terminar, la cabeza queda en el piso solo si le desviaron algún golpe del combo o le contestaron el abrazo con un dash (más tiempo en la leyenda, y ahí no encadena). Si no, vuelve enseguida a la campana (pedido de DrSaper). Las piedras devueltas no cuentan.

Cómo llega: `salir()` desenrolla el cuerpo atrás de la cabeza y `volver()` lo guarda por la misma huella. `lleva` y `lleva_mira` (del modelo) ponen la cabeza; `estira` alarga el cuello, sobre todo para el techo. La cola va por `cola` y `cola_peso`. El abrazo es el cuerpo de verdad dando la vuelta con `rodear()`; `correr()` hace que el anillo la siga y `aprieta` lo cierra.

Si la cabeza queda a menos de 7 de donde se levanta el cuello, el cuello se quiebra: por eso `CUELLO_JUNTO` y `CERCA` en `combate_kiyohime.gd`.

## La pelea, fase 2
A media vida se le cae la máscara, se le desata el obi y abre la capucha. Deja la campana y le da vueltas a la araña, alzada, hasta que ataca. De los combos que sirven a esa distancia hace el que lleva más sin usar.

| Combo | Cuándo | Golpes |
|---|---|---|
| cobra | cerca, o colgada | picada, picada, pausa, picada fuerte |
| cintas | cerca o a media distancia, o colgada | una punta del obi, la otra, picada |
| persecucion | media distancia o lejos | embestida, y el cuerpo que le pasó al lado le pega de costado (se salta) |
| caida | lejos | embestida, caída roja a lo largo (dash al costado) |
| abrazo | con menos de un cuarto de la vida | cinta, cinta, cabeza a ras, abrazo rojo |

Cada tres combos (`DESCANSA_CADA`) vuelve a la campana, se le enrosca con más de dos vueltas (`VUELTA_CUANTO`) y descansa dos segundos con la cabeza en el piso, jadeando: ahí se le pega gratis (pedido de DrSaper, en lugar de la campana arrojada). Un campanazo grave avisa que se echó. Después de un combo queda en el piso solo si le hicieron parry, como en la fase 1; si no, vuelve a dar vueltas.

La cola le queda muy lejos de la cabeza cuando está desenrollada: por eso acá no hay coletazos. `latigo_en` y `latigo_va` (en `cuerpo_serpiente.gd`) son el cuerpo que pega de costado; `retroceder()` la echa para atrás por su huella; `limite` es el vidrio.

## Cómo entra y cómo muere
Los tiempos están arriba de cada archivo, y las tomas de la cámara abajo de todo.
- `entrada_kiyohime.gd` (unos 11 s): a oscuras cruza por delante de la araña; se prende la lámpara y ya la rodeó; se enrosca en la campana; se alza, se queda quieta y sisea. En cada corte `tendida()` la pone de golpe a lo largo de un camino.
- `muerte_kiyohime.gd` (unos 20 s, más la vista desde afuera): se arrastra hacia la campana, apoya la frente, la voltea y mira adentro: no hay nadie. Se enrosca igual, apoya la cabeza arriba, y se apagan la campana y la lámpara. En el corte la campana se adelanta un paso (`LUGAR`), para que la rosca no toque las piedras del fondo. Si la saltean antes, se apaga donde cayó.
- `destapar()` en `campana.gd` abre la boca de la campana, que parada tiene una tapa de luz.

## La música
`juego/sonido/generar_musica.py`, `serpiente()`: `python3 generar_musica.py serpiente` rehace `sonido/musica/serpiente_*.ogg`. Es la obra Dōjōji del teatro Nō, la de la leyenda de Kiyohime y la campana.
- La tónica es sol, la nota del campanazo que avisa (unos 98 Hz). La flauta del Nō (nōkan) da vueltas alrededor de ese sol, como ella alrededor de la campana, y termina siempre en la bemol, medio tono arriba, sin posarse. El que lo toca es su campanazo. En la fase 2 la flauta por fin cae en el sol. Escala in: G Ab C D Eb.
- `fondo`: la campana que zumba sola y respira, un bordón de sol, y en el koto la canción de cuando estaba enamorada, que termina en re, esperando.
- `pulso`: el ranbyōshi. El tambor de hombro (kotsuzumi) solo, los gritos de los músicos (yoo, ho, iya) y silencios largos: ella quieta antes de atacar. Cada ciclo dura 8 segundos.
- `furia`, para la fase 2: el baile rápido (kyū-no-mai) con el tambor de palillos, la flauta que chilla y cae en el sol, el fuego que ruge abajo y la campana que se derrite. Va con `pulso_hasta = 2` en el nodo Musica: el ranbyōshi se va.
- Para no confundir con sus avisos: ningún golpe de campana, nada de siseos largos, nada grave y seco como la mordida, y ningún crujido como el de las escamas.
- En `terrarios/pelea_serpiente.tscn` el nodo `Musica` lleva `tema = "serpiente"` y `pulso_hasta = 2`.

## v2.17: teletransporte y cámara fija en la fase 2
- Frenando yendo para atrás, la velocidad del cuerpo se disparaba y saltaba media pecera (`acomodar`, `absf(_va)`).
- Suelta, el nodo de Kiyohime sigue en la campana. Para caminar, mirar, apuntar y correr obstáculos se usa `donde_esta()`; la araña lo pide con `donde_esta_el_fijado()`. Los jefes que no la tienen usan su nodo.
- Pruebas: `probar_pelea_serpiente.gd -- saltos fijada`.

## v2.20: cerca de las paredes
- Suelta entra hasta x ±36 en el medio de los costados, donde no hay columnas (`ArenaSerpiente.encajar`). Contra el borde resbala en vez de empujar.
- Ni el cuello ni el coletazo atraviesan el vidrio (`CuerpoSerpiente.vidrio`). Prueba: `probar_pelea_serpiente.gd -- paredes`.

## v2.31: menos lag
- Huesos y tela (`ModeloKiyohime._dibujar`) van a 60 por segundo; el cuerpo y los golpes siguen a 120. Por paso de física bajó de unos 2,3 ms a 1,8.
- Para todo el juego: suavizado de bordes MSAA 2x (antes 4x) y sombra del sol de 4096 (antes 8192).
- Falta medirlo en la PC de DrSaper.

## v2.38: la sombra del sol vuelve a 8192
- DrSaper vio feas las sombras con 4096. Los huesos y la tela a 60 por segundo y el MSAA 2x quedan.
