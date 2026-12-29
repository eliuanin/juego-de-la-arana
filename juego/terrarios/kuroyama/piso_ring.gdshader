shader_type spatial;
// La tapa del tronco de Kuroyama: arcilla barrida adentro del borde de paja, una franja de arena fina afuera, donde
// quedaría marcada la pisada del que sale, y la madera con sus anillos hasta el filo. Los radios son los de arena_kuroyama.gd.
// Tonos planos, como comic_mundo.gdshader.
uniform float ring = 15.0;
uniform float arena = 16.9;
uniform float tronco = 18.5;
uniform vec3 color_arcilla : source_color = vec3(0.655, 0.515, 0.345);
uniform vec3 color_gastada : source_color = vec3(0.575, 0.435, 0.285);
uniform vec3 color_arena : source_color = vec3(0.770, 0.665, 0.480);
uniform vec3 color_madera : source_color = vec3(0.690, 0.510, 0.325);
uniform vec3 color_anillo : source_color = vec3(0.560, 0.375, 0.235);
uniform vec3 color_corteza : source_color = vec3(0.330, 0.200, 0.150);
uniform vec3 color_tinta : source_color = vec3(0.105, 0.075, 0.090);
uniform vec3 color_cal : source_color = vec3(0.950, 0.920, 0.850);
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
	float lejos = length(p);
	float vuelta = atan(p.y, p.x);
	float manchas = suave(p * 0.28 + 4.0);
	float granos = suave(p * 1.7);
	float cerca = 1.0 - smoothstep(0.03, 0.14, px);

	// la madera del tronco
	float torcido = lejos + (suave(p * 0.35) - 0.5) * 0.9;
	float anillo = abs(fract(torcido * 1.6) - 0.5);
	vec3 madera = mix(color_madera, color_anillo, corte(0.09 - anillo, 0.03 + px * 1.6));
	float raja = abs(fract(vuelta * 11.0 / TAU + 0.25 * azar(vec2(floor(vuelta * 11.0 / TAU), 3.0))) - 0.5) * lejos * TAU / 11.0;
	madera = mix(madera, color_tinta, corte(0.10 * smoothstep(arena - 0.2, tronco, lejos) - raja, fino));
	madera = mix(madera, color_corteza, corte(lejos - tronco + 0.55 + (granos - 0.5) * 0.3, fino));

	// la arcilla: pisada en el medio, con los barridos de la escoba en redondo
	float barrido = abs(fract(lejos * 1.15 + 0.5 * suave(vec2(vuelta * 3.0, lejos * 0.4))) - 0.5);
	vec3 c = mix(color_arcilla, color_gastada, corte(manchas + granos * 0.18 - 0.62 + 0.10 * smoothstep(9.0, 2.0, lejos), 0.03 + px * 0.3) * 0.75);
	c = mix(c, c * 0.90, corte(0.07 - barrido, 0.03 + px * 1.2) * step(0.36, suave(vec2(vuelta * 4.0, lejos * 0.9))));
	// polvo de sal, de tanto que tira
	vec2 grano = floor(p * 3.0);
	vec2 en_grano = fract(p * 3.0) - 0.3 - 0.4 * vec2(azar(grano + 5.0), azar(grano + 8.0));
	c = mix(c, color_cal, 0.6 * cerca * step(0.90, azar(grano)) * step(0.5, manchas) * corte(0.05 + 0.10 * azar(grano + 2.0) - length(en_grano), 0.03 + px));
	// las dos rayas de donde se arranca
	vec2 raya = vec2(abs(p.x) - 2.3, abs(abs(p.y) - 1.9) - 0.24) + (granos - 0.5) * 0.10;
	c = mix(c, color_cal, corte(-max(raya.x, raya.y), fino) * 0.95);

	// afuera de la paja, la arena fina peinada
	float peine = abs(fract(lejos * 3.2) - 0.5);
	vec3 fina = mix(color_arena, color_arena * 0.88, corte(0.14 - peine, 0.04 + px * 3.2));
	float borde = arena + (suave(vec2(vuelta * 9.0, 1.0)) - 0.5) * 0.7;
	c = mix(c, fina, corte(lejos - ring - 0.35, fino));
	c = mix(c, madera, corte(lejos - borde, fino));
	c = mix(c, color_anillo * 0.7, corte(0.05 - abs(lejos - borde), fino));
	ALBEDO = c;
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float luz = (step(0.0, cara) * 0.5 + step(0.45, cara) * 0.5) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
