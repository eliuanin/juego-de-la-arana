// Borde de tinta: la misma malla, inflada en pantalla y dada vuelta.
#ifdef CON_HUECO
#include "res://shaders/hueco.gdshaderinc"
#endif

uniform float grosor = 2.6;
uniform float referencia = 6.0; // distancia a la que el borde tiene su grosor justo

void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec2 d = (PROJECTION_MATRIX * vec4(n, 0.0)).xy;
	d /= max(length(d), 0.0001);
	float k = min(VIEWPORT_SIZE.y / 900.0, 1.6) * clamp(referencia / p.w, 0.45, 1.5);
	p.xy += d * grosor * k * 2.0 / VIEWPORT_SIZE * p.w * min(1.0, length(n.xy) * 1.6);
	POSITION = p;
}

void fragment() {
#ifdef CON_HUECO
	if (tapa(VERTEX, INV_VIEW_MATRIX, FRAGCOORD.xy)) {
		discard;
	}
#endif
	ALBEDO = vec3(0.028, 0.017, 0.030);
}
