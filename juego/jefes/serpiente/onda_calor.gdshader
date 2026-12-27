shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Brilla solo el borde, y en franjas: aire caliente, no una pelota.

uniform vec3 color : source_color = vec3(1.0, 0.55, 0.22);
uniform float fuerza = 1.0;

void fragment() {
	float borde = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.5);
	float franja = step(0.35, borde) * 0.45 + step(0.72, borde) * 0.55;
	ALBEDO = color;
	ALPHA = franja * fuerza * 0.8;
}
