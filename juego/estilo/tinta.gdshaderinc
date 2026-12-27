render_mode unshaded, cull_front, shadows_disabled;
// Borde de tinta: la misma malla, inflada en pantalla y dada vuelta.
uniform float grosor = 2.5;
uniform float distancia_ref = 22.0;

#ifdef CORTE
uniform float corte_z = -1000.0;
varying float mundo_z;
#endif

void vertex() {
#ifdef CORTE
	mundo_z = (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
#endif
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec2 d = (PROJECTION_MATRIX * vec4(n, 0.0)).xy;
	d /= max(length(d), 1e-4);
	float k = min(VIEWPORT_SIZE.y / 900.0, 1.2) * clamp(distancia_ref / max(p.w, 0.01), 0.45, 1.5);
	p.xy += d * grosor * k * 2.0 / VIEWPORT_SIZE * p.w * min(1.0, length(n.xy) * 1.6);
	POSITION = p;
}

#ifdef CAMUFLA
uniform float camufla = 0.0;
#endif

void fragment() {
#ifdef CAMUFLA
	if (fract(sin(dot(floor(UV * 110.0), vec2(12.9898, 78.233))) * 43758.5453) < camufla * 1.6) {
		discard;
	}
#endif
#ifdef CORTE
	if (mundo_z < corte_z) {
		discard;
	}
#endif
	ALBEDO = vec3(0.028, 0.017, 0.030);
}
