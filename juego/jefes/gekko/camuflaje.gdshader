shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_always;
// La piel de Yamori camuflado: repite lo que tiene atrás, corrido por el relieve del cuerpo. Quieto casi no se nota;
// cuando se mueve, el dibujo de la pared ondula con él.
uniform sampler2D pantalla : hint_screen_texture, filter_linear, repeat_disable;
uniform float camufla = 0.0;
uniform float mueve = 0.0;

void fragment() {
	float canto = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 atras = textureLod(pantalla, SCREEN_UV + NORMAL.xy * mix(0.005, 0.012, mueve), 0.0).rgb;
	ALBEDO = atras * mix(0.94, 0.55, canto * canto) + vec3(0.010, 0.012, 0.018) * mueve;
	ALPHA = smoothstep(0.0, 0.5, camufla);
}
