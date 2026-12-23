shader_type spatial;
// Arena del terrario de desierto: ondas que deja el viento y granitos sueltos, en dos o tres tonos planos.
// Misma luz plana que comic.gdshader.
uniform vec3 color_arena : source_color = vec3(0.89, 0.76, 0.53);
uniform vec3 color_onda : source_color = vec3(0.82, 0.67, 0.44);
uniform vec3 color_grano : source_color = vec3(0.70, 0.55, 0.36);
uniform float separacion = 1.6;
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = lugar.xz;
	// ondas que serpentean un poco, cortadas en franjas finas
	float onda = sin((p.x + sin(p.y * 0.21) * 2.4 + sin(p.y * 0.07 + p.x * 0.05) * 4.0) * 6.2831 / separacion);
	vec3 c = mix(color_arena, color_onda, step(0.82, onda));
	// granitos: uno cada tanto en una grilla chica
	vec2 celda = floor(p * 3.0);
	vec2 dentro = fract(p * 3.0) - 0.5;
	float hay = step(0.93, azar(celda)) * step(length(dentro), 0.14);
	ALBEDO = mix(c, color_grano, hay);
}

void light() {
	float luz = step(0.0, dot(NORMAL, LIGHT)) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
