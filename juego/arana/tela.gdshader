shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// La telaraña pegada: seda de color parejo, con luz o sombra de corte duro como el resto del juego.
// El color viene de los vértices (ya lineal). La tinta casi negra queda igual con luz o sin luz.
uniform vec3 sombra = vec3(0.40, 0.34, 0.52);

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
	// de noche o en un rincón oscuro se apaga, pero se sigue viendo dónde pegó
	EMISSION = COLOR.rgb * sombra * 0.45;
}

void light() {
	DIFFUSE_LIGHT += step(0.0, dot(NORMAL, LIGHT)) * step(0.5, ATTENUATION) * LIGHT_COLOR / PI * 0.72;  // 0.72: que no se queme a blanco puro
}
