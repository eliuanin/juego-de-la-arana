shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled;
// Las estrellas de plástico que brillan en la oscuridad (terrarios/estrellas_techo.gd). Se prenden de a una.
uniform float prendidas = 0.0;
varying float turno;

void vertex() {
	turno = INSTANCE_CUSTOM.x;
}

void fragment() {
	float ya = smoothstep(turno, turno + 0.18, prendidas * 1.2);
	// al prenderse brillan de más un momento
	float golpe = ya * (1.0 - smoothstep(turno + 0.18, turno + 0.45, prendidas * 1.2));
	ALBEDO = mix(vec3(0.62, 0.95, 0.55), vec3(1.0, 1.0, 0.85), golpe);
	ALPHA = ya * mix(0.55, 0.95, fract(turno * 17.0) * 0.6 + golpe * 0.4);
}
