// Pintura plana: luz o sombra, sin degradé. El brillo es una mancha dura.
uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 color : source_color = vec3(1.0);
uniform float brillo = 0.0;
uniform float brillo_corte = 0.95;
// De 0 a 1: pierde el color y queda como la piel recién mudada, sin perder el dibujo (arana/muerte.gd).
uniform float palidez = 0.0;
uniform vec3 color_palido : source_color = vec3(0.97, 0.86, 0.70);

#ifdef CORTE
uniform float corte_z = -1000.0;
varying float mundo_z;

void vertex() {
	mundo_z = (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
}
#endif

void fragment() {
#ifdef CORTE
	if (mundo_z < corte_z) {
		discard;
	}
#endif
	vec3 c = texture(pintura, UV).rgb * color;
	float claro = sqrt(dot(c, vec3(0.30, 0.59, 0.11)));
	ALBEDO = mix(c, color_palido * mix(0.55, 1.0, smoothstep(0.05, 0.70, claro)), palidez);
	EMISSION = vec3(brillo * (1.0 - palidez) * smoothstep(brillo_corte - 0.006, brillo_corte + 0.006,
			dot(NORMAL, normalize(vec3(-0.36, 0.55, 0.75)))));
	EMISSION += ALBEDO * palidez * 0.22;  // que a la sombra también se note
}

void light() {
	float luz = step(0.0, dot(NORMAL, LIGHT)) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
