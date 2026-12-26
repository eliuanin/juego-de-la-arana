shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;
// La onda sobre el piso, las paredes y el techo: una franja de agua donde la distancia al sapo es igual al radio.
// Donde ya pasó queda mojado un rato: una película que brilla y se va secando.
#include "res://jefes/sapo/onda_sombra.gdshaderinc"
#include "res://trofeos/agua.gdshaderinc"
uniform float radio = 1.0;
uniform float ancho = 1.3;
uniform bool piso = false;
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float lejos = (distance(lugar, centro) - radio) / ancho;
	if (lejos > 0.8 || lejos < -4.8 || tapada(lugar)) {  // antes que nada: es casi toda la pantalla
		discard;
	}
	vec3 dir = normalize(lugar - centro);
	float n = ruido(lugar * 1.3);
	float d = lejos + (n - 0.5) * 0.5;
	if (d > 0.5 || d < -4.5) {
		discard;
	}
	float franja = smoothstep(-0.95, -0.55, d);
	float mojado = smoothstep(-4.5, -0.8, d);
	vec3 p = lugar * 1.6 - dir * TIME * 5.0;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(ondular(p), 0.0)).xyz * mix(0.10, 0.40, franja));
	vec3 c = mix(medio, claro, smoothstep(-0.6, 0.4, d));
	float borde = smoothstep(0.24, 0.34, d) + franja * smoothstep(0.62, 0.68, ruido(lugar * 3.2 - dir * TIME * 4.0) + 0.12 * d);
	// lo que queda atrás: espuma suelta, en hilos
	float hilos = (1.0 - franja) * smoothstep(0.070, 0.035, abs(ruido(lugar * 1.1) - 0.5)) * mojado * mojado;
	borde = clamp(max(borde, hilos), 0.0, 1.0);
	ALBEDO = mix(c, vec3(1.0, 0.975, 0.92), borde);
	EMISSION = ALBEDO * 0.22 * franja;
	ALPHA = max(max(piso ? franja * 0.7 : franja * 0.95, borde * 0.85 * max(franja, mojado)), mojado * 0.24);
	SPECULAR = 0.6;
	ROUGHNESS = 0.18;
}
