shader_type spatial;
render_mode unshaded;
// Agua quieta del plato: oscura, con la luna reflejada y unas ondas de tinta que se abren despacio.
uniform vec3 color_agua : source_color = vec3(0.06, 0.17, 0.21);
uniform vec3 color_onda : source_color = vec3(0.16, 0.36, 0.38);
uniform vec3 color_luna : source_color = vec3(0.75, 0.84, 0.36);
varying vec3 lugar;

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	float r = length(lugar.xz);
	float t = r * 1.5 - TIME * 0.10;
	float corte = step(0.2, sin(atan(lugar.z, lugar.x) * 2.0 + floor(t) * 2.3));
	vec3 c = mix(color_agua, color_onda, step(0.92, fract(t)) * corte);
	vec2 q = lugar.xz - vec2(-0.45, -0.35);
	q.x += sin(q.y * 9.0 + TIME * 0.7) * 0.05;
	ALBEDO = mix(c, color_luna, step(length(q), 0.52) * step(0.12, abs(q.y - 0.18)));
}
