shader_type spatial;
render_mode unshaded, shadows_disabled;
// La espuma: crema arriba y celeste en la sombra, con el corte neto.
uniform vec3 luz : source_color = vec3(1.0, 0.965, 0.870);
uniform vec3 sombra : source_color = vec3(0.560, 0.800, 0.820);
varying vec3 normal_mundo;

void vertex() {
	normal_mundo = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = normalize(normal_mundo);
	ALBEDO = mix(sombra, luz, step(-0.12, n.y + 0.30 * n.x));
}
