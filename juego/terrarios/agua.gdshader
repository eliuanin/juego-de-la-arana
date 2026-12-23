shader_type spatial;
render_mode unshaded;
// Charquito visto desde arriba: agua plana con ondas de tinta que se abren despacio desde el centro.
uniform vec3 color_agua : source_color = vec3(0.24, 0.47, 0.53);
uniform vec3 color_onda : source_color = vec3(0.15, 0.31, 0.38);
varying vec3 lugar;

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	float r = length(lugar.xz + vec2(0.6, -0.4));
	float vuelta = fract(r * 0.8 - TIME * 0.12);
	// cada onda está cortada en pedazos, como un trazo a mano
	float corte = step(0.0, sin(atan(lugar.z, lugar.x) * 3.0 + floor(r * 0.8 - TIME * 0.12) * 2.3));
	ALBEDO = mix(color_agua, color_onda, step(0.93, vuelta) * corte);
}
