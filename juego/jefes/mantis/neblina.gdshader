shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Un bollo de neblina que siempre mira a la cámara: dos tonos planos y borde comido por el ruido, que corre despacio.
uniform vec3 claro : source_color = vec3(0.34, 0.47, 0.51);
uniform vec3 hondo : source_color = vec3(0.10, 0.17, 0.21);
uniform float fuerza = 0.0;
instance uniform float semilla = 0.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

varying float alto;

void vertex() {
	float ancho = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * ancho, INV_VIEW_MATRIX[1] * ancho, INV_VIEW_MATRIX[2] * ancho, MODEL_MATRIX[3]);
	alto = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec2 q = UV * 3.2 + vec2(semilla * 17.0 + TIME * 0.22, semilla * 9.0 - TIME * 0.10);
	float n = 0.6 * ruido(q) + 0.4 * ruido(q * 2.3 + 4.0);
	float bulto = 1.0 - length(UV - 0.5) * 2.0;
	float a = smoothstep(0.10, 0.55, bulto * 1.1 + (n - 0.5) * 0.7);
	ALBEDO = mix(hondo, claro, smoothstep(0.50, 0.56, n + 0.25 * (0.5 - UV.y)));
	// se aclara al tocar el piso, y pegada a la cámara, para que no tape a la araña
	ALPHA = a * fuerza * smoothstep(0.0, 0.9, alto) * smoothstep(5.0, 11.0, -VERTEX.z);
}
