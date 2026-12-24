shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled;
// Resplandor de las hoces: la misma malla inflada y dada vuelta. Con poco grosor hace de contorno.
uniform vec3 color : source_color = vec3(0.541, 0.247, 0.988);
uniform float grosor = 0.1;
uniform float fuerza = 0.3;

void vertex() {
	VERTEX += NORMAL * grosor;
}

void fragment() {
	ALBEDO = color * fuerza * smoothstep(0.0, 0.05, COLOR.r) * mix(1.0, 0.6, COLOR.g);
}
