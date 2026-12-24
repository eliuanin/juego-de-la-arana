shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// La onda sobre el piso, las paredes y el techo: una franja donde la distancia al sapo es igual al radio.
#include "res://jefes/sapo/onda_sombra.gdshaderinc"
uniform float radio = 1.0;
uniform float ancho = 1.3;
uniform vec3 color : source_color = vec3(0.35, 0.72, 0.74);
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (tapada(lugar)) {
		discard;
	}
	float d = (distance(lugar, centro) - radio) / ancho;
	// atrás de la franja quedan dos rayas finas, como la estela
	float estela = step(abs(d + 1.1), 0.09) + step(abs(d + 1.7), 0.05);
	if (abs(d) > 0.5 && estela < 0.5) {
		discard;
	}
	float borde = max(step(0.38, abs(d)), estela);
	ALBEDO = mix(mix(color, vec3(1.0, 0.96, 0.86), step(abs(d - 0.12), 0.12)), vec3(0.028, 0.017, 0.030), borde);
}
