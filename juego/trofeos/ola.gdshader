shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// El agua de la ola, pintada como un grabado: azul hondo abajo, más claro hacia la cresta, y vetas que suben.
// UV.x: a lo ancho. UV.y: del pie de atrás (0), por el lomo, hasta la punta del rulo (LABIO), y por la panza al pie.
const float LABIO = 0.538;
uniform vec3 hondo : source_color = vec3(0.075, 0.165, 0.310);
uniform vec3 medio : source_color = vec3(0.095, 0.340, 0.500);
uniform vec3 claro : source_color = vec3(0.150, 0.560, 0.620);
uniform vec3 veta : source_color = vec3(0.660, 0.900, 0.870);
uniform vec3 tinta : source_color = vec3(0.028, 0.017, 0.030);

void fragment() {
	bool panza = UV.y > LABIO;
	float sube = panza ? (1.0 - UV.y) / (1.0 - LABIO) : UV.y / LABIO; // 0 en el pie, 1 en la cresta
	float onda = 0.045 * sin(UV.x * 19.0 + sube * 4.0) + 0.02 * sin(UV.x * 43.0);
	vec3 c = mix(hondo, medio, step(0.34 + onda, sube));
	c = mix(c, claro, step(0.66 + onda, sube));
	if (panza) {
		c = mix(hondo, medio, step(0.55 + onda, sube));
	}
	// vetas: tiras finas que se corren para la cresta y se cortan
	float x = UV.x * 8.0 + 0.45 * sin(sube * 3.2 + UV.x * 3.0);
	float cual = floor(x);
	float d = abs(fract(x) - 0.5);
	float corre = sin(sube * 7.0 - TIME * 15.0 + cual * 2.4);
	float ancho = 0.12 * smoothstep(-0.55, 0.5, corre) * smoothstep(0.02, 0.3, sube);
	c = mix(c, tinta, step(d, ancho + 0.045) * step(0.02, ancho));
	c = mix(c, veta, step(d, ancho));
	ALBEDO = c;
}
