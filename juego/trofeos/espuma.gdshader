shader_type spatial;
// La espuma: bolas de crema con luz, media luz y sombra celeste. Adentro de la sombra nunca se apaga del todo.
uniform vec3 luz : source_color = vec3(1.0, 0.975, 0.920);
uniform vec3 sombra : source_color = vec3(0.560, 0.800, 0.820);
varying vec3 normal_mundo;

void vertex() {
	normal_mundo = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	float arriba = normalize(normal_mundo).y;
	ALBEDO = mix(sombra, luz, smoothstep(-0.45, 0.35, arriba));
	EMISSION = sombra * 0.16;
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float s = smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += (smoothstep(-0.25, 0.0, cara) * 0.5 + smoothstep(0.25, 0.5, cara) * 0.5) * s * LIGHT_COLOR / PI;
}
