shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// El borde de tinta de la lengua: como estilo/tinta.gdshaderinc, pero sobre la malla ya estirada.
#include "res://jefes/sapo/lengua.gdshaderinc"
uniform float grosor = 3.0;
uniform float distancia_ref = 22.0;

void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(estirar(VERTEX), 1.0);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec2 d = (PROJECTION_MATRIX * vec4(n, 0.0)).xy;
	d /= max(length(d), 1e-4);
	float k = min(VIEWPORT_SIZE.y / 900.0, 1.2) * clamp(distancia_ref / max(p.w, 0.01), 0.45, 1.5);
	k *= smoothstep(0.0, 0.05, largo > 0.0 ? 1.0 - UV.y : UV.y);  // donde se unen el tallo y la punta no va línea
	p.xy += d * grosor * k * 2.0 / VIEWPORT_SIZE * p.w * min(1.0, length(n.xy) * 1.6);
	POSITION = p;
}

void fragment() {
	ALBEDO = vec3(0.028, 0.017, 0.030);
}
