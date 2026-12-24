shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Haz de luz pintado: el cono de la lámpara, o un rayo de luna (plano). Se pierde hacia abajo y en los bordes.
uniform vec3 color : source_color = vec3(1.0, 0.62, 0.28);
uniform float fuerza = 0.2;
uniform bool plano = false;
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float borde;
	if (plano) {
		// tres franjas, como luz que entra por una persiana
		float x = UV.x * 3.0;
		float d = abs(fract(x) - 0.5) * 2.0;
		borde = (1.0 - smoothstep(0.45, 0.95, d)) * (0.55 + 0.45 * sin(floor(x) * 2.4 + 1.0)) * smoothstep(0.0, 0.25, UV.y);
	} else {
		borde = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	}
	float alto = clamp(lugar.y / 16.0, 0.0, 1.0);
	float cerca = smoothstep(1.0, 6.0, -VERTEX.z);
	ALBEDO = color * fuerza * borde * (0.25 + 0.75 * alto) * cerca * smoothstep(0.0, 1.2, lugar.y);
}
