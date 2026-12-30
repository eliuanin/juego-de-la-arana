shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// El borde encendido de la estatua: como el de tinta (estilo/tinta.gdshaderinc), más ancho y del color del jefe; late.
uniform vec3 color : source_color = vec3(1.0, 0.3, 0.85);
uniform float grosor = 6.5;
// Se dibuja como si estuviera esto más atrás: así queda solo la silueta, sin rayas por adentro del dibujo.
uniform float hundido = 4.0;

void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec2 d = (PROJECTION_MATRIX * vec4(n, 0.0)).xy;
	d /= max(length(d), 1e-4);
	float k = min(VIEWPORT_SIZE.y / 900.0, 1.2) * clamp(22.0 / max(p.w, 0.01), 0.6, 1.5) * (1.0 + 0.22 * sin(TIME * 2.6));
	p.xy += d * grosor * k * 2.0 / VIEWPORT_SIZE * p.w * min(1.0, length(n.xy) * 1.6);
	vec4 lejos = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) - vec4(0.0, 0.0, hundido, 0.0));
	p.z = lejos.z / lejos.w * p.w;
	POSITION = p;
}

void fragment() {
	ALBEDO = mix(color, vec3(1.0), 0.30);
}
