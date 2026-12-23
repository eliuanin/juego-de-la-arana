shader_type spatial;
// Pintura plana: luz o sombra, sin degradé. El brillo es una mancha dura.
uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 color : source_color = vec3(1.0);
uniform float brillo = 0.0;
uniform float brillo_corte = 0.95;

void fragment() {
	ALBEDO = texture(pintura, UV).rgb * color;
	EMISSION = vec3(brillo * smoothstep(brillo_corte - 0.006, brillo_corte + 0.006,
			dot(NORMAL, normalize(vec3(-0.36, 0.55, 0.75)))));
}

void light() {
	float luz = step(0.0, dot(NORMAL, LIGHT)) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
