# Juego de la araña: prueba de controles

**Jugar en el navegador:** https://eliuanin.github.io/juego-de-la-arana/
**Bajar para Windows, sin Godot:** https://github.com/eliuanin/juego-de-la-arana/releases/download/ultima/juego-de-la-arana-windows.zip
El de Windows se actualiza solo con cada cambio en la rama principal (`main`). El del navegador se publica solo a mano y puede estar atrasado.

Hecho en Godot 4.8. Para jugar: en Godot, **Import**, elegir `project.godot` de esta carpeta y apretar **F5**.

| Acción | Teclado y mouse | Joystick (Xbox) |
|---|---|---|
| Moverse | WASD o flechas | Palanca izquierda |
| Cámara | Mouse, rueda para acercar | Palanca derecha |
| Correr (gasta estamina) | Shift | Apretar la palanca izquierda |
| Comer una mosca envuelta en seda: cura 40, hay tres por pelea | G | Y |
| Ponerte o dejar lo que ganaste, en tu terrario: el sombrero del escorpión o el tambor del sapo (aparecen al vencerlos; se lleva uno por vez) | T | Cruceta para abajo |
| Saltar | Espacio | A |
| Katana: combo de 4 cortes con toques seguidos | Clic izquierdo | X |
| Ataque cargado | Mantener clic izquierdo y soltar | Mantener X y soltar |
| Aguijón venenoso, con el sombrero del escorpión puesto | Seguir apretando un poco más después de que se llena, y soltar | Igual, con X |
| Coletazo con onda para todos lados, con el tambor del sapo atado a la cola | Seguir apretando un poco más después de que se llena, y soltar | Igual, con X |
| Esquivar (quieta, salta para atrás) | Clic derecho | B |
| Ajustar controles | Tab | Start |
| Volver al centro | R | Select |
| Soltar el mouse | Esc | |

Los valores que se mueven con Tab se guardan solos en esa computadora. Los originales están en `scripts/arana.gd` y `scripts/camara.gd`.

## Dónde está cada cosa
- `sonido/sonidos.gd`: todos los sonidos salen de acá, con el volumen de cada uno. `sonido/ambiente.gd`: el fondo de cada terrario. Los `.wav` los hace desde cero `sonido/generar.py`; no hay grabaciones de terceros.
- `terrarios/casa.tscn`: el terrario de la araña, de 52 x 34 x 11 (el modelo sale de `../terrario/fuentes/terrario.py`). Cada jefe tiene su columna: el círculo adelante y su trofeo al fondo. La del medio es la de la mantis.
- `terrarios/arena_tatami.tscn`: la pecera de la mantis, de noche, de 48 x 38 x 15. Todo liso y sin plataformas: el tatami, el río y el musgo van pintados en `terrarios/mantis/piso_tatami.gdshader`, y las paredes las arma `pared_bambu.gd`. Las estrellas que refleja el río salen de `../terrario/fuentes/mantis/pintura.py`. Prueba: `pruebas/probar_arena_mantis.gd`; fotos: `pruebas/capturar_arena_mantis.gd`.
- `trofeos/percha.gd`: atrás de cada prenda cuelga una parte del jefe vencido (la cola del escorpión, la lengua del sapo). Todo jefe nuevo deja las dos cosas: la parte del animal atrás y la prenda adelante. Los modelos salen de `../terrario/fuentes/trofeos/percha.py`.
- `trofeos/soporte.gd`: los muebles donde quedan los trofeos. Para sumar otro, copiar `pedestal.gd`. El tambor y su pedestal salen de `../terrario/fuentes/trofeos/tambor.py`; la onda es `combate/onda_tambor.gd`, y las olas, la salpicadura y el sello se modelan en `../terrario/fuentes/trofeos/ola.py`.
- `jefes/escorpion/entrada_escorpion.gd`: cómo sale el escorpión de la cueva al empezar la pelea; los tiempos y lugares están arriba. Una prueba que arma la escena suelta no la ve: el escorpión ya está afuera.
- `escenas/principal.tscn`: junta el terrario, la araña, la cámara y los textos.
- `scripts/arana.gd`: controles. `scripts/katana.gd`: posturas y tiempos de cada corte.
- `scripts/cuerpo_arana.gd`: animación por código. Las patas buscan el suelo solas y los brazos siguen a la katana, así que no hay animaciones de Blender.
- `scripts/terrario.gd`: esconde el vidrio que tapa a la araña y abre un hueco en la madera.
- `scripts/estilo.gd` y `shaders/`: sombras planas y bordes de tinta. Sirven para cualquier modelo nuevo.
- `modelos/arana.glb`: la tarántula con esqueleto. Se regenera con `../modelo3d/fuentes/esqueleto.py`.
- `modelos/terrario.glb`: copia de `../terrario/terrario.glb`. Si el terrario cambia, reemplazarla.

Los cortes todavía no lastiman a nadie: falta el muñeco. `Katana.cortando()` dice cuándo el corte pega.
