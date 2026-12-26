shader_type spatial;
render_mode shadows_disabled, depth_draw_never;
// La bola de agua que junta el sapo antes de pegar: tiembla, deja ver lo que tiene adentro y tiene el canto claro y un reflejo
// duro. Al encenderse ("prende") se pone casi blanca. Con "maciza" es una gota: no se ve a través.
#include "res://trofeos/agua.gdshaderinc"
uniform vec3 agua : source_color = vec3(0.05, 0.43, 0.57);
uniform vec3 clara : source_color = vec3(0.37, 0.90, 0.92);
uniform float prende : hint_range(0.0, 1.0) = 0.0;
uniform bool maciza = false;
uniform float tiembla = 1.0;
varying vec3 sitio;

float bulto(vec3 p) {
	return ruido(p * 1.9 + vec3(0.0, -TIME * 3.4, TIME * 1.6)) - 0.5;
}

void vertex() {
	sitio = VERTEX;
	if (!maciza) {
		vec3 t = normalize(cross(NORMAL, vec3(0.3, 1.0, 0.2)));
		vec3 b = cross(NORMAL, t);
		float c = bulto(VERTEX);
		float x = bulto(VERTEX + t * 0.12) - c;
		float y = bulto(VERTEX + b * 0.12) - c;
		VERTEX += NORMAL * c * 0.55 * tiembla;
		NORMAL = normalize(NORMAL - (t * x + b * y) * 3.2 * tiembla);
	}
}

void fragment() {
	float canto = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 c = mix(agua, clara, smoothstep(0.55, 0.90, canto));
	c = mix(c, clara, 0.30 * smoothstep(0.3, 0.9, n.y));
	// el reflejo de la ventana, arriba, y uno chico abajo
	float brillo = smoothstep(0.90, 0.93, dot(n, normalize(vec3(-0.45, 0.80, -0.40)))) + 0.6 * smoothstep(0.955, 0.97, dot(n, normalize(vec3(0.55, -0.35, -0.75))));
	c = mix(c, vec3(1.0), clamp(brillo, 0.0, 1.0));
	c = mix(c, mix(clara, vec3(1.0), 0.55), prende * 0.5);
	ALBEDO = vec3(0.0);
	EMISSION = c * (1.0 + 0.3 * prende);
	ALPHA = maciza ? 1.0 : clamp(mix(0.68, 0.97, smoothstep(0.15, 0.75, canto)) + brillo + prende * 0.35, 0.0, 1.0);
	SPECULAR = 0.0;
}
