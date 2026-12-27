# Juego de la araña

**Jugar en el navegador:** https://eliuanin.github.io/juego-de-la-arana/
**Bajar para Windows, sin Godot:** https://github.com/eliuanin/juego-de-la-arana/releases/download/ultima/juego-de-la-arana-windows.zip
El de Windows se actualiza solo con cada cambio en la rama principal (`main`). El del navegador se publica solo a mano y puede estar atrasado.

Hecho en Godot 4.8. Para jugar: en Godot, **Import**, elegir `project.godot` de esta carpeta y apretar **F5**.

| Acción | Teclado y mouse | Joystick (Xbox) |
|---|---|---|
| Moverse | WASD o flechas | Palanca izquierda |
| Cámara | Mouse, rueda para acercar | Palanca derecha |
| Dash para el lado al que vas (quieta, salta para atrás) | Toque de Shift | B |
| Correr (gasta estamina) | Mantener Shift | Mantener B, o apretar la palanca izquierda |
| Desviar golpes (parry) | F | LB |
| Telaraña | E | RB o RT |
| Fijar al enemigo | Q o clic del medio | Apretar la palanca derecha |
| Comer una mosca envuelta en seda: cura 40, hay tres por pelea. También trepada a la pared o al techo | G | Y |
| Ponerte o dejar lo que ganaste, en tu terrario: el sombrero del escorpión, el tambor del sapo, las garras fantasma de la mantis o el farol del gekko (aparecen al vencerlos; se lleva uno por vez) | T | Cruceta para abajo |
| Saltar | Espacio | A |
| Katana: combo de 4 cortes con toques seguidos | Clic izquierdo | X |
| Colgada de una pared o del techo: dos cortes, parry y dash sin soltarse. Si le entra un golpe, se cae | Los mismos de siempre | Los mismos |
| Soltarse de la pared o del techo, y caer pegando | Espacio, y clic izquierdo en el aire | A, y X en el aire |
| Ataque cargado (en el piso) | Mantener clic izquierdo y soltar | Mantener X y soltar |
| Aguijón venenoso, con el sombrero del escorpión puesto | Seguir apretando un poco más después de que se llena, y soltar | Igual, con X |
| Coletazo con tres olas hacia donde mira la cámara (o al enemigo fijado), aunque camines de costado, con el tambor del sapo atado a la cola | Seguir apretando un poco más después de que se llena, y soltar | Igual, con X |
| Ráfaga de cuatro cortes, con las garras fantasma de la mantis en la espalda | Seguir apretando un poco más después de que se llena, y soltar | Igual, con X |
| Farolazo: el farol da la vuelta entera al ras del piso y deja fuego por donde pasa, con el farol del gekko encadenado al lomo | Seguir apretando un poco más después de que se llena, y soltar | Igual, con X |
| Ver el terrario de lejos | C | Select |
| Empezar de nuevo | Ctrl + Shift + R; con la pelea terminada, Enter | con la pelea terminada, A si te venció y Vista si ganaste |
| Pausa y ajustes | Esc | Start |

Los cuatro cargados especiales (aguijón, coletazo, ráfaga y farolazo) le cortan el ataque al jefe si le entran, también los rojos: queda `CORTA_DURA` segundos sin hacer nada (`combate/golpe.gd`). Cada jefe lo resuelve en su `_cortar_ataque()`. El cargado común no corta. Prueba: `pruebas/probar_cortar_ataque.gd`.

En la pausa, Opciones > Cámara cambia la vista desde la normal hasta la misma que queda al fijar a un enemigo, y se ve en el momento. Prueba: `pruebas/probar_vista_libre.gd`.

Para probar el juego, Opciones > Inmortal (desarrollador): los golpes se sienten, pero la araña no pierde vida. Queda guardado, y mientras está prendido se lee INMORTAL abajo a la derecha. Prueba: `pruebas/probar_inmortal.gd`.

Los controles que se cambian en el menú se guardan solos en esa computadora.

## Dónde está cada cosa
- `arana/arana.gd`, `_moverse_colgada` y `mirar_colgada`: pelear agarrada de la pared o del techo. El combo son dos cortes (`COMBO_COLGADA` en `arana/katana.gd`) y no se carga. Si el enemigo fijado también está en el techo, la cámara los mira desde abajo (`ALTURA_TECHO` en `camara_arana.gd`). Prueba: `pruebas/probar_colgada.gd`.
- `sonido/sonidos.gd`: todos los sonidos salen de acá, con el volumen de cada uno. `sonido/ambiente.gd`: el fondo de cada terrario. Los `.wav` los hace desde cero `sonido/generar.py`; no hay grabaciones de terceros.
- `sonido/musica.gd`: la música de cada pelea, en capas que entran según la fase del jefe. Los temas (`sonido/musica/*.ogg`) los hace desde cero `sonido/generar_musica.py`.
- `terrarios/casa.tscn`: el terrario de la araña, de 52 x 34 x 11 (el modelo sale de `../terrario/fuentes/terrario.py`). Al fondo están los trofeos: sapo, mantis, escorpión y gekko, cada 12,8; la fila del fondo quedó completa. Adelante, `terrarios/madriguera.gd`: la cuevita que lleva a los portales. No tiene círculo: `terrarios/boca.gd` hace que la araña se agache, tantee y se meta corriendo, y del otro lado la muestra saliendo; la salida de la sala usa lo mismo. Tiempos y cámaras arriba en ese archivo; fotos: `pruebas/capturar_entrada.gd`.
- `terrarios/cueva.tscn`: la sala de los portales, redonda, de 44 de ancho y 11 de alto. Cada jefe es un `PortalJefe` (`terrarios/portal_jefe.gd`): el círculo a su pelea y su estatua. `terrarios/cueva.gd` los reparte solo contra la pared; entran 11. Para sumar un jefe: su línea en `../terrario/fuentes/cueva/estatuas.py`, que hace la estatua con el modelo de la pelea, y otro `PortalJefe` en la escena, con `jefe` igual al `trofeo` de su pelea. El mismo script hace la estatua rota (`estatua_<jefe>_rota.glb`, va en `rota`), que aparece con los ojos apagados cuando ya se le ganó; por dónde se rompe está en `ROTURAS`. Yamori se apoya en un pedazo de muralla (`almena`) y su farol brilla como los ojos. La sala y la madriguera salen de `../terrario/fuentes/cueva/cueva.py`. Pruebas: `pruebas/probar_cueva.gd` y `pruebas/probar_circulo.gd`; fotos: `pruebas/capturar_cueva.gd` (con `estatuas`, solo las estatuas, enteras y rotas).
- `terrarios/arena_vacia.tscn`: una pecera sin nada, para mirar y probar a un jefe nuevo antes de hacerle su terrario. Se pone como `Terrario` en la escena del jefe y se arma sola del tamaño de `interior` (64 x 52 x 20 si no se cambia). Ejemplo: `jefes/serpiente/ver_kiyohime.tscn`.
- `terrarios/arena_tatami.tscn`: la pecera de la mantis, de noche, de 48 x 38 x 15. Todo liso y sin plataformas: el tatami, el río y el musgo van pintados en `terrarios/mantis/piso_tatami.gdshader`, y las paredes las arma `pared_bambu.gd`. Las estrellas que refleja el río salen de `../terrario/fuentes/mantis/pintura.py`. Prueba: `pruebas/probar_arena_mantis.gd`; fotos: `pruebas/capturar_arena_mantis.gd`.
- `terrarios/arena_guardia.tscn`: el puesto de guardia de Yamori, de noche, de 58 x 46 x 13, con `terrarios/gekko/arena_guardia.gd`. Él camina por el piso, las paredes y el techo como si fueran lisos: los dibujos de las paredes van para atrás del choque, y lo que ocupa lugar está solo en tres rincones. La luna entra por la ventana redonda y deja un charco de luz; `noche` (de 0 a 1) apaga el resto, para cuando se queda sin farol. Afuera está la entrada de la casa, con la puerta que él mira. Las piezas y texturas salen de `../terrario/fuentes/gekko/` (`pintura.py`, `puesto.py`, `entrada.py`); no editar a mano los `.glb`. Prueba: `pruebas/probar_arena_gekko.gd`; fotos: `pruebas/capturar_arena_gekko.gd`.
- `trofeos/percha.gd`: atrás de cada prenda cuelga una parte del jefe vencido (la cola del escorpión, la lengua del sapo, los brazos de la mantis, la armadura y el casco del gekko). Todo jefe nuevo deja las dos cosas: la parte del animal atrás y la prenda adelante. Los modelos salen de `../terrario/fuentes/trofeos/percha.py`, los de la mantis, de `mantis.py`, y los del gekko, de `gekko.py`.
- `trofeos/farol.gd`: el farol del gekko, cómo se arrastra atrás de la araña, cómo cuelga si trepa y cómo vuela en el farolazo (solo dibujo). La cadena, enroscada en el abdomen, es `trofeos/cadena_lomo.gd`: la misma del gekko, más chica. Los tiempos y por dónde pasa (`farol_en`) son `FAROLAZO` y `FAROL_*` en `arana/katana.gd`; a quién le pega y cuánto quema, `combate/farolazo.gd` y `combate/fuego_farol.gd`. Cómo se ve el fuego del piso, el de la araña y el del gekko: `combate/llamas.gd` y sus dos shaders. Prueba: `pruebas/probar_farol.gd`; fotos: `pruebas/capturar_farol.gd`.
- `trofeos/garras.gd`: las garras fantasma de la mantis en la espalda de la araña: tamaños (`CHICAS`, `CARGADAS`, `GRANDES`) y cómo acompañan a la katana. Los cuatro cortes de la ráfaga son `RAFAGA` en `arana/katana.gd`. Prueba: `pruebas/probar_rafaga.gd`; fotos y video: `pruebas/capturar_rafaga.gd`.
- `trofeos/soporte.gd`: los muebles donde quedan los trofeos. Para sumar otro, copiar `pedestal.gd`. El tambor y su pedestal salen de `../terrario/fuentes/trofeos/tambor.py`; la onda es `combate/onda_tambor.gd`, y las olas, la salpicadura y el sello se modelan en `../terrario/fuentes/trofeos/ola.py`.
- `jefes/escorpion/entrada_escorpion.gd`: cómo sale el escorpión de la cueva al empezar la pelea; los tiempos y lugares están arriba. Una prueba que arma la escena suelta no la ve: el escorpión ya está afuera.
- `terrarios/terrario.gd`: esconde el vidrio que tapa a la araña y abre un hueco en la madera. `terrarios/arena.gd`: lo mismo para las peceras de los jefes, con todo lo que se mete entre la cámara y la pelea. `terrarios/pelea.gd`: empieza y termina cada pelea.
- `arana/arana.gd`: cómo se mueve la araña. `arana/katana.gd`: posturas, tiempos y daño de cada corte. `arana/camara_arana.gd`: la cámara y el fijado.
- `combate/respuesta.gd`: cómo se le contesta a un golpe rojo. A último momento, la tenaza se pasa con un dash para adelante, la tijera se salta, y de la cola enterrada y las hoces del piso se sale con un dash. Vale como un desvío (gasta postura y devuelve estamina) y el jefe queda abierto 1,7 s. El sapo no usa esto: solo cuentan los desvíos. Video: `pruebas/capturar_rojos.gd`.
- `arana/desvio.gd`: el parry. Vale venga de donde venga el golpe: si le pegan de costado o de atrás, la araña se da vuelta sola hacia el que le pegó. Los tiempos están arriba del archivo. Prueba: `pruebas/probar_desvio.gd`.
- `arana/estamina.gd`: lo que cuesta cada cosa. Frenar a destiempo gasta 1,5 por punto de daño (mínimo 14) y sin estamina la guardia se rompe; apretar el desvío sin parar gasta 8 por toque de más. El desvío justo es gratis. Prueba de las dos cosas: `pruebas/probar_defensa.gd`.
- `arana/remate.gd`: el golpe fuerte contra un jefe sin postura. Atacando cerca, desde atrás o de costado (de frente, solo si llega con una telaraña), la araña le salta al lomo, le clava la katana un segundo largo, la arranca y sale con una voltereta: saca el 20% de la vida máxima, nunca mata, no gasta estamina y va uno por descuido. Un jefe nuevo necesita las cinco funciones que dice arriba del archivo. Prueba: `pruebas/probar_remate.gd`; video: `pruebas/capturar_remate.gd`.
- `arana/muerte.gd`: cómo muere la araña: el último golpe la tira y la da vuelta en el aire (sin golpe se da vuelta sola), suelta la katana y lo que lleve puesto, queda panza arriba, las patas se le cierran de a una y se pone pálida. Los tiempos están arriba del archivo; el color es `palidez` en `estilo/comic.gdshaderinc`. Prueba: `pruebas/probar_muerte.gd`; fotos y video: `pruebas/capturar_muerte.gd`.
- `terrarios/despedida.gd`: la escena de cuando cae un jefe, solo jugando: la cámara lo muestra morir, sale a mirar el terrario desde la pieza (el lugar está en `afuera_desde` y `afuera_mira` de cada `pelea_*.tscn`), ahí aparece el cartel, y vuelve con la araña. Enter o Vista la saltean. Cómo muere cada uno está en su carpeta, con los tiempos arriba: `jefes/sapo/muerte_sapo.gd` (se vuelve piedra, y la estatua es sólida: se trepa como una roca), `jefes/mantis/muerte_mantis.gd` (se dobla, no se puede levantar, saluda, entrega la hoz y se desploma; las poses están en `POSES`; las estrellas de la pieza son `terrarios/estrellas_techo.gd`) y `jefes/escorpion/muerte_escorpion.gd` (se arrastra a la cueva; termina distinto si queda alguna cría) y `jefes/gekko/muerte_gekko.gd` (trepa a su ventana, pasa lista, se le apaga el farol y queda pegado; maneja la cámara por tomas, con `toma()`). Un jefe nuevo necesita `con_despedida`, `adios` y su archivo; sin eso el cartel sale en el momento. Prueba: `pruebas/probar_despedida.gd`; fotos y video: `pruebas/capturar_despedida.gd`.
- `arana/patas.gd`: animación por código. Las patas buscan el suelo solas y los brazos siguen a la katana, así que no hay animaciones de Blender. La cuenta para doblar una pata es `combate/pierna.gd`, la misma del escorpión.
- `arana/modelos/arana.glb`: la tarántula con esqueleto. Se regenera con `../modelo3d/fuentes/esqueleto.py`.
- `combate/`: lo que comparten la araña, el muñeco y los jefes: golpes, vida, postura, filos e impactos.
- `combate/piso_roto.gd`: la marca, los cascotes y el polvo de los golpes que "rompen" el piso. Es solo dibujo y sirve para cualquier jefe: `PisoRoto.golpear(get_parent(), donde, radio)`. Los colores de cada suelo están en `SUELOS`; de qué es el piso lo dice `suelo_en()` de cada terrario. Prueba: `pruebas/probar_piso_roto.gd`; fotos: `pruebas/capturar_piso_roto.gd`.
- `jefes/`: una carpeta por jefe, con su comportamiento, su modelo y sus pruebas.
- `jefes/serpiente/`: Kiyohime, el quinto jefe. Pelea en `terrarios/pelea_serpiente.tscn` (su portal está en la cueva, todavía sin estatua). `kiyohime.gd` elige qué combo hace según dónde está la araña y lleva la vida, la postura y los choques; `combate_kiyohime.gd` mueve cada golpe, y `furia_kiyohime.gd` los de la fase 2; los números están en `ataques_kiyohime.gd`; `zonas_kiyohime.gd` es dónde entran los cortes (la cabeza) y dónde rebotan (el cuerpo). Por dónde pasa el cuerpo es `cuerpo_serpiente.gd`; lo que se ve, `modelo_kiyohime.gd`. Para mirarla sin pelear, `ver_kiyohime.tscn`. Detalle en `../jefes/serpiente/JEFE_SERPIENTE.md`. Pruebas: `pruebas/probar_kiyohime.gd` y `pruebas/probar_pelea_serpiente.gd` (partes combos, techo, abrazo, turnos, larga, cambio, furia, furia_techo y furia_larga).
- `estilo/`: sombras planas y bordes de tinta. Sirven para cualquier modelo nuevo.
- `interfaz/trazo.gd`: cómo se dibujan las barras de la pantalla. La forma de una barra se mide una sola vez (`Trazo.Tira`), así redibujarla cuesta poco.
- `pruebas/`: cada `probar_*.gd` dice arriba cómo se corre. No van en el juego exportado.
