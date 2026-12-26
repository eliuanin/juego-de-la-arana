shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_back;
// La burbuja del sapo inflado: una bola colorada que tiembla y late, con el borde grueso, reflejos de ventana y manchas que le corren
// por la superficie. "fuerza" la hace crecer y aparecer.
#include "res://trofeos/agua.gdshaderinc"
uniform float fuerza : hint_range(0.0, 1.0) = 0.0;
const vec3 ROJO = vec3(0.86, 0.10, 0.06);
const vec3 HONDO = vec3(0.42, 0.02, 0.04);
varying vec3 sitio;

float bulto(vec3 p) {
	return ruido(p * 0.42 + vec3(0.0, -TIME * 2.2, TIME)) - 0.5;
}

void vertex() {
	vec3 n = normalize(VERTEX);
	vec3 t = normalize(cross(n, vec3(0.3, 1.0, 0.2)));
	vec3 b = cross(n, t);
	float c = bulto(VERTEX);
	NORMAL = normalize(n - (t * (bulto(VERTEX + t * 0.5) - c) + b * (bulto(VERTEX + b * 0.5) - c)) * 2.6);
	sitio = VERTEX;
	VERTEX *= mix(0.7, 1.0, fuerza) + (0.02 * sin(TIME * 18.0) + c * 0.10) * fuerza;
}

void fragment() {
	float canto = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	float late = 0.5 + 0.5 * sin(TIME * 18.0);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float brillo = smoothstep(0.93, 0.95, dot(n, normalize(vec3(-0.50, 0.70, -0.50)))) + 0.6 * smoothstep(0.970, 0.98, dot(n, normalize(vec3(0.60, 0.10, -0.75))));
	float mancha = smoothstep(0.56, 0.62, ruido(sitio * 0.55 + vec3(0.0, -TIME * 1.6, 0.0)));
	float aro = smoothstep(0.45, 0.90, canto);
	vec3 c = mix(ROJO, HONDO, smoothstep(0.80, 0.97, canto) * 0.8);
	c = mix(c, vec3(1.0, 0.88, 0.82), clamp(brillo, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = fuerza * clamp(aro * (0.62 + 0.30 * late) + 0.08 + 0.10 * mancha + brillo * 0.8, 0.0, 1.0);
}
