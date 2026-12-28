shader_type canvas_item;
// La lámina se va pintando sobre el papel: aparece por manchas, de izquierda a derecha.
uniform float avance : hint_range(0.0, 1.0) = 0.0;
uniform vec4 papel : source_color = vec4(0.89, 0.85, 0.76, 1.0);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	float m = ruido(UV * vec2(9.0, 5.0)) * 0.6 + ruido(UV * vec2(42.0, 24.0)) * 0.4;
	float orden = m * 0.6 + UV.x * 0.4;
	float t = smoothstep(orden - 0.08, orden + 0.02, avance * 1.12);
	COLOR = vec4(mix(papel.rgb, color.rgb, t), color.a);
}
