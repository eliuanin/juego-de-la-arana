shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
// Hojas largas que se hamacan con el agua. UV.y: 0 en la punta, 1 en la raíz.
uniform vec3 color : source_color = vec3(0.20, 0.50, 0.38);
uniform vec3 raiz : source_color = vec3(0.06, 0.16, 0.24);

void vertex() {
	float alto = 1.0 - UV.y;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float f = p.x * 0.35 + p.z * 0.45;
	VERTEX.x += sin(TIME * 0.7 + f + alto * 2.5) * 0.75 * alto * alto;
	VERTEX.z += cos(TIME * 0.55 + f * 1.3 + alto * 2.0) * 0.55 * alto * alto;
}

void fragment() {
	float alto = 1.0 - UV.y;
	vec3 c = mix(raiz, color, smoothstep(0.0, 0.8, alto));
	ALBEDO = c * mix(1.0, 0.72, step(0.5, UV.x)) * mix(1.0, 1.25, step(abs(UV.x - 0.5), 0.08));
}
