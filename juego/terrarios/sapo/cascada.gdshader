shader_type spatial;
render_mode unshaded, cull_disabled;
// Agua que cae por las piedras: hilos claros que bajan sobre celeste oscuro, con espuma abajo y bordes recortados.
uniform vec3 color_agua : source_color = vec3(0.24, 0.50, 0.55);
uniform vec3 color_sombra : source_color = vec3(0.15, 0.36, 0.43);
uniform vec3 color_espuma : source_color = vec3(0.78, 0.90, 0.86);

float azar(float v) {
	return fract(sin(v * 91.7) * 4375.85);
}

void fragment() {
	float x = UV.x * 11.0;
	float hilo = floor(x);
	float baja = UV.y * (2.2 + azar(hilo) * 1.4) - TIME * (0.9 + azar(hilo + 3.0) * 0.7) + azar(hilo + 7.0) * 5.0;
	float trazo = step(0.62, fract(baja)) * step(0.18, abs(fract(x) - 0.5) + 0.32 * azar(floor(baja) + hilo));
	vec3 c = mix(color_agua, color_sombra, step(0.5, azar(hilo + 11.0)));
	c = mix(c, color_espuma, trazo * step(0.10, UV.y));
	c = mix(c, color_espuma, step(0.93 + 0.04 * sin(UV.x * 21.0 + TIME * 5.0), UV.y));
	ALBEDO = c;
	float orilla = abs(UV.x - 0.5) * 2.0;
	ALPHA = step(orilla, 0.90 + 0.09 * sin(UV.y * 19.0 - TIME * 3.0));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
