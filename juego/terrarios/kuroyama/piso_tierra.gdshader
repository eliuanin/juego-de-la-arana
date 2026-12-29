shader_type spatial;
// El fondo de la pecera de Kuroyama: tierra de hojas, húmeda, con viruta y manchas de musgo.
// Tonos planos, como comic_mundo.gdshader.
uniform vec2 mitad = vec2(36.0, 28.0);
uniform float tronco = 18.5;
uniform vec3 color_tierra : source_color = vec3(0.330, 0.220, 0.165);
uniform vec3 color_clara : source_color = vec3(0.420, 0.290, 0.205);
uniform vec3 color_musgo : source_color = vec3(0.370, 0.500, 0.235);
uniform vec3 color_viruta : source_color = vec3(0.760, 0.590, 0.385);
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

float corte(float v, float ancho) {
	return smoothstep(-ancho, ancho, v);
}

void fragment() {
	vec2 p = lugar.xz;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	float fino = 0.02 + px * 0.6;
	float granos = suave(p * 1.5);
	float manchas = suave(p * 0.24);
	float cerca = 1.0 - smoothstep(0.03, 0.14, px);
	vec3 c = mix(color_tierra, color_clara, corte(manchas + granos * 0.25 - 0.60, 0.03 + px * 0.3));
	float musgo = suave(p * 0.17 + 7.0) + (granos - 0.5) * 0.22 + (suave(p * 4.0) - 0.5) * 0.10 * cerca;
	c = mix(c, color_musgo * 0.72, corte(musgo - 0.63, 0.015 + px * 0.2));
	c = mix(c, color_musgo, corte(musgo - 0.68, 0.015 + px * 0.2));
	// viruta: astillas sueltas, cada una acostada para su lado
	vec2 celda = floor(p * 1.6);
	float gira = azar(celda) * TAU;
	vec2 d = (fract(p * 1.6) - 0.5) * mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira)));
	c = mix(c, color_viruta, 0.8 * cerca * step(0.86, azar(celda + 3.0)) * corte(0.06 - abs(d.y), 0.02 + px) * corte(0.24 - abs(d.x) - d.y, 0.02 + px));
	c *= 1.0 - 0.20 * cerca * corte(suave(p * 5.0) - 0.74, 0.04 + px * 2.0);
	// sombra al pie del tronco y de las paredes
	vec2 l = mitad - abs(p);
	float pie = min(min(l.x, l.y), length(p) - tronco);
	c *= mix(0.62, 1.0, corte(pie - 0.9 - granos * 0.7, 0.03 + px));
	ALBEDO = c;
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float luz = (step(0.0, cara) * 0.5 + step(0.45, cara) * 0.5) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
