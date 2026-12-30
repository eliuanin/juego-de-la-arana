shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// El fondo de una salida: la luz que viene de más adentro, en escalones de tinta. Tapa a la araña cuando lo pasa.
uniform vec3 claro : source_color = vec3(1.0, 0.86, 0.55);
uniform vec3 oscuro : source_color = vec3(0.10, 0.05, 0.05);
uniform vec2 centro = vec2(0.5, 0.62);
uniform vec2 forma = vec2(1.0, 1.0);
// 0 = todo negro, 1 = prendido.
uniform float prende = 1.0;

void fragment() {
	vec2 d = (UV - centro) * forma;
	float lejos = length(d) * 2.0 + 0.03 * sin(atan(d.y, d.x) * 7.0 + TIME * 0.7) + 0.02 * sin(TIME * 1.9);
	float luz = floor((1.0 - clamp(lejos / max(prende, 0.001), 0.0, 1.0)) * 6.0 + 0.5) / 6.0;
	ALBEDO = mix(oscuro * prende, claro, luz * luz * (3.0 - 2.0 * luz));
}
