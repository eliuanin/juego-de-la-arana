shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// El anillo violeta que barre el piso cuando la mantis empuja o le salen las hoces. Va en un plano de 2 x 2.
uniform vec3 color : source_color = vec3(0.541, 0.247, 0.988);
uniform vec3 filo : source_color = vec3(0.90, 0.80, 1.0);
uniform float abierta = 0.0; // de 0 a 1

float azar(float x) {
	return fract(sin(x * 91.7) * 4375.5);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) * 24.0 / 6.28318;
	float puntas = abs(fract(a) - 0.5) * 2.0 * azar(floor(a) + 24.0) * 0.12; // lenguas de fuego, no un aro liso
	float borde = abierta - puntas;
	float grueso = 0.22 * (1.0 - abierta) + 0.03;
	float adentro = step(borde - grueso, r) * step(r, borde);
	float fino = step(borde - grueso * 0.25, r) * step(r, borde);
	ALBEDO = mix(color, filo, fino) * adentro * (1.0 - abierta * abierta) * 1.2;
}
