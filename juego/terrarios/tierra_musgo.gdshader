shader_type spatial;
// Tierra con manchas de musgo y piedritas, en tonos planos. Misma luz plana que comic.gdshader.
uniform vec3 color_tierra : source_color = vec3(0.60, 0.46, 0.30);
uniform vec3 color_tierra_oscura : source_color = vec3(0.52, 0.39, 0.26);
uniform vec3 color_musgo : source_color = vec3(0.45, 0.56, 0.26);
uniform vec3 color_borde : source_color = vec3(0.32, 0.41, 0.20);
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float suave(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = lugar.xz;
	float mancha = suave(p * 0.22) * 0.72 + suave(p * 1.1 + 7.0) * 0.2 + suave(p * 4.0) * 0.08;
	vec3 c = mix(color_tierra, color_tierra_oscura, step(0.62, suave(p * 0.8 + 31.0)));
	c = mix(c, color_borde, step(0.50, mancha));
	c = mix(c, color_musgo, step(0.525, mancha));
	// piedritas en la tierra, pastitos en el musgo
	vec2 dentro = fract(p * 2.5) - 0.5;
	float hay = step(0.93, azar(floor(p * 2.5))) * step(length(dentro), 0.16);
	ALBEDO = mix(c, mancha > 0.5 ? color_borde : color_tierra * 1.3, hay);
}

void light() {
	float luz = step(0.0, dot(NORMAL, LIGHT)) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
