shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, specular_disabled;
// Lo que quema: el piso chamuscado debajo de las llamas, con brasas que respiran. Llega hasta donde llega el daño.
#include "res://trofeos/agua.gdshaderinc"
uniform vec3 carbon : source_color = vec3(0.045, 0.028, 0.025);
uniform vec3 brasa : source_color = vec3(1.000, 0.270, 0.035);
uniform vec3 viva : source_color = vec3(1.000, 0.680, 0.220);
instance uniform float prende = 1.0;
varying vec3 sitio;

void vertex() {
	sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float lejos = length(UV);
	float r = ruido(sitio * 2.6);
	float borde = lejos + (r - 0.5) * 0.30;
	float abre = smoothstep(0.0, 0.45, prende);
	float mancha = 1.0 - smoothstep(0.80 * abre, 0.98 * abre, borde);
	// las grietas entre los carbones
	float g = 1.0 - abs(ruido(sitio * 5.2 + 7.0) * 2.0 - 1.0);
	g = max(g, 1.0 - abs(ruido(sitio * 8.5) * 2.0 - 1.0) - 0.06);
	float late = 0.75 + 0.25 * sin(TIME * 3.1 + r * 14.0);
	float arde = smoothstep(0.76, 0.93, g) * late * (1.0 - smoothstep(0.55, 0.95, borde));
	float corazon = (1.0 - smoothstep(0.0, 0.75, borde)) * 0.35;
	float orilla = smoothstep(0.66, 0.78, borde) * (1.0 - smoothstep(0.80, 0.92, borde)) * 0.75;
	ALBEDO = carbon;
	EMISSION = (mix(brasa, viva, arde * arde) * (arde + orilla) + brasa * corazon) * prende;
	ALPHA = mancha * 0.92 * smoothstep(0.0, 0.3, prende);
}
