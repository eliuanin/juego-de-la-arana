shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// Dónde va a caer el sapo: un borde de tinta fijo y una mancha que lo va llenando hasta que cae.
uniform float lleno : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color : source_color = vec3(0.74, 0.20, 0.14);
const vec3 TINTA = vec3(0.028, 0.017, 0.030);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float borde = step(0.93, r) * step(0.12, abs(sin(atan(p.y, p.x) * 8.0)));
	float mancha = step(r, lleno * 0.93);
	ALBEDO = mix(TINTA, color, borde);
	ALPHA = max(borde, mancha * 0.55);
}
