shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_back;
// La burbuja del sapo inflado: solo se le ve el borde, colorado y latiendo, con rayas de tinta que suben.
uniform float fuerza : hint_range(0.0, 1.0) = 0.0;
const vec3 ROJO = vec3(0.86, 0.10, 0.06);
const vec3 TINTA = vec3(0.028, 0.017, 0.030);

void vertex() {
	VERTEX *= mix(0.7, 1.0, fuerza) + 0.02 * sin(TIME * 18.0) * fuerza;
}

void fragment() {
	float borde = 1.0 - abs(dot(NORMAL, VIEW));
	float late = 0.5 + 0.5 * sin(TIME * 18.0);
	float aro = smoothstep(0.55, 0.92, borde);
	float linea = step(0.93, borde);
	ALBEDO = mix(ROJO, TINTA, linea);
	ALPHA = fuerza * clamp(max(linea, aro * (0.45 + 0.35 * late) + 0.06), 0.0, 1.0);
}
