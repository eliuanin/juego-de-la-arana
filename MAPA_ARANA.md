# Juego de la araña: mapa para programar

Versión visual: https://claude.ai/artifact/2AmS3QeUbXWB1cdxjQ9oh9
Nombre del juego: sin definir. Es un proyecto aparte de Momo.

## Definido por DrSaper
- Una araña vive en un terrario: le das de comer, la tenés tranquila y le decorás la casa.
- La sacás a pelear en 3D, con una katana, contra jefes estilo Dark Souls.
- Se va jefe por jefe, sin enemigos chicos en el medio. A la larga, muchos jefes. Para empezar, uno solo.
- El primer jefe es un escorpión. Más adelante, una mantis como jefe muy difícil.
- La araña tiene las telarañas de base, para tirar a las paredes. No se ganan venciendo a un jefe.
- Las arenas de pelea parecen terrarios de distintos biomas.
- Ganar da monedas, y las monedas embellecen el terrario.
- El muñeco para practicar va adentro del terrario base, el mismo donde vive la araña y que se decora. No hay un terrario de prueba aparte.
- Primero el terrario y que la araña funcione. Después, el resto.
- Estética de cómic pintado a mano, con bordes de tinta, en 3D.
- La araña apoya seis patas y usa las dos de adelante para la katana. Modelo en `modelo3d/arana.glb`; con esqueleto en `juego/arana/modelos/arana.glb`.

## Propuesto, todavía sin confirmar
No programar como si fuera decisión tomada.
- Godot como motor. La prueba de controles (`juego/`) ya está hecha en Godot 4.8.
- Katana fija, como en Sekiro (DrSaper lo planteó como duda).
- Cada jefe deja un recuerdo que sube el daño y un trofeo para el terrario.
- Bien cuidada, la araña pelea con un bonus. Descuidarla no castiga.
- Muda de piel como subida de nivel visible.
- Más poderes: veneno, saltos, trepar paredes.
- Ataque, desvío y esquive como base del combate.

## Partes del código (propuesta)
| Parte | Qué hace | Necesita |
|---|---|---|
| Terrario | Piso, paredes, cámara y límites. Sirve de base para la casa (con el muñeco adentro) y las arenas | Nada |
| Araña | Movimiento, animación, vida y lista de poderes | Terrario |
| Combate | Golpes, daño y vida. Igual para araña, muñeco y jefes | Araña |
| Muñeco | Recibe golpes y no muere. Está en el terrario base | Combate, Terrario |
| Jefes | Un comportamiento común, y cada jefe con sus datos: vida, ataques, arena y premio | Combate, Terrario |
| Poderes | Telarañas, disponibles desde el inicio. Preparado para sumar otros más adelante | Araña, Terrario |
| Progreso | Monedas, poderes, jefes vencidos y adornos. Guardar y cargar | Jefes |
| Cuidado y decoración | Comida, tranquilidad, compra y ubicación de adornos | Terrario, Progreso |

## Orden
Los pasos 1 y 2 son de DrSaper. El orden del 3 al 7 es propuesta.
1. **Terrario base.** Listo cuando hay piso, paredes y una cámara que se ve bien. Sin adornos.
2. **Araña.** Listo cuando se mueve por el terrario sin trabarse. Primera versión en `juego/`, falta que DrSaper la pruebe.
3. **Katana y muñeco.** Listo cuando pegarle al muñeco, adentro del terrario base, se siente bien.
4. **Telarañas.** Listo cuando la araña las tira y se pegan a las paredes del terrario.
5. **Primer jefe: el escorpión.** Listo cuando se puede ganar y perder una pelea entera en su arena.
6. **Terrario lindo.** Listo cuando le das de comer y las monedas compran adornos.
7. **Más jefes.** Listo cuando sumar un jefe con su bioma no obliga a tocar lo anterior.

## Preguntas abiertas
- ¿Qué da ganarle al escorpión, además de monedas?
- ¿La katana es siempre la misma?
- ¿En qué bioma pelea el escorpión?
