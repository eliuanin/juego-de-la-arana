shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Una carpa vista de arriba, recortada en un plano: el cuerpo, las aletas, la cola que se mueve y una mancha.
uniform vec3 color : source_color = vec3(0.9, 0.3, 0.2);
uniform vec3 mancha : source_color = vec3(1.0);
uniform float fase = 0.0;

void vertex() {
	float atras = 1.0 - UV.y;
	VERTEX.x += sin(TIME * 5.0 + fase - atras * 4.0) * 0.16 * atras * atras;
}

void fragment() {
	float x = abs(UV.x - 0.5) * 0.75;
	float y = 1.0 - UV.y;  // 0 = la boca, 1 = la punta de la cola
	float cuerpo = 0.15 * sqrt(max(1.0 - pow((y - 0.34) / 0.40, 2.0), 0.0));
	float cola = step(0.68, y) * (y - 0.66) * 0.62 * step(0.10, 1.0 - y + x * 0.55);
	float aleta = step(0.30, y) * step(y, 0.46) * (0.13 + (y - 0.30) * 0.95);
	float forma = max(max(cuerpo, cola), aleta);
	vec3 c = mix(color, mancha, step(0.45, sin(y * 17.0 + fase) * 0.5 + 0.5 - x * 1.5) * step(x, cuerpo));
	ALBEDO = mix(vec3(0.05, 0.08, 0.09), c, step(x, forma - 0.022));
	ALPHA = step(x, forma);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
