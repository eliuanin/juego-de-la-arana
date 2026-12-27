shader_type spatial;
// El piso de Kiyohime: tapas de columnas de basalto al ras, pintadas sobre un piso liso, con la misma red que las columnas
// de verdad (COLUMNA en terrario/fuentes/serpiente/volcan.py). Encima, su historia: el río que cruzó, hecho de lava fría,
// la marca quemada que dejó al arrastrarse, y el anillo gastado donde se enrosca.
// Tonos planos, como comic_mundo.gdshader.
uniform vec2 mitad = vec2(42.0, 30.0);
uniform float columna = 2.0;
uniform vec2 campana = vec2(0.0, -20.0);
// De 0 a 1: cuánto brillan las grietas calientes alrededor de la campana.
uniform float calor = 1.0;
uniform vec3 color_piedra : source_color = vec3(0.250, 0.247, 0.272);
uniform vec3 color_ceniza : source_color = vec3(0.310, 0.306, 0.326);
uniform vec3 color_rio : source_color = vec3(0.130, 0.185, 0.215);
uniform vec3 color_rio_claro : source_color = vec3(0.190, 0.310, 0.325);
uniform vec3 color_quemado : source_color = vec3(0.165, 0.125, 0.130);
uniform vec3 color_pulido : source_color = vec3(0.500, 0.430, 0.405);
uniform vec3 color_brasa : source_color = vec3(0.900, 0.440, 0.190);
uniform vec3 color_tinta : source_color = vec3(0.070, 0.070, 0.105);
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

// xy: el centro de la columna donde cae el punto; z: cuánto falta para el borde
vec3 panal(vec2 p) {
	float lado = columna * sqrt(3.0);
	vec2 red = vec2(lado, columna * 3.0);
	vec2 a = round(p / red) * red;
	vec2 b = (floor(p / red) + 0.5) * red;
	vec2 c = distance(p, a) < distance(p, b) ? a : b;
	vec2 d = abs(p - c);
	return vec3(c, lado * 0.5 - max(d.x, d.x * 0.5 + d.y * 0.8660254));
}

// Por dónde vino, de la puerta a la campana.
float camino(float z) {
	float t = z - campana.y;
	return 9.5 * sin(t * 0.155) * smoothstep(3.0, 16.0, t);
}

// El medio del río, y su ancho.
float rio(float x) {
	return 20.5 + 2.6 * sin(x * 0.085 + 0.4) + 0.9 * sin(x * 0.21);
}

void fragment() {
	vec2 p = lugar.xz;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	float fino = 0.02 + px * 0.6;
	float manchas = suave(p * 0.22);
	float granos = suave(p * 1.6);

	// las tapas: cada una con su tono, y gastada en el medio
	vec3 celda = panal(p);
	float cual = azar(celda.xy);
	vec3 c = color_piedra * (0.90 + 0.10 * floor(cual * 4.0) / 1.5);
	c = mix(c, c * 1.10, corte(celda.z - 0.75 - granos * 0.35, fino));
	float cerca = 1.0 - smoothstep(0.03, 0.14, px);
	c *= 1.0 - 0.16 * cerca * step(0.80, azar(floor(p * 5.0))) * step(0.35, granos);
	// la ceniza tapa las juntas de a ratos
	float ceniza = corte(manchas + granos * 0.16 - 0.52, 0.02 + px * 0.2);
	c = mix(c, color_tinta, corte(0.055 * (0.4 + 1.2 * suave(p * 0.55 + 9.0)) - celda.z, fino) * 0.8 * (1.0 - ceniza));
	c = mix(c, color_ceniza, ceniza * 0.8);

	// el río de lava fría: cuerdas que corren para un lado
	float ancho = 2.7 + 0.5 * sin(p.x * 0.13 + 2.0);
	float al_rio = ancho - abs(p.y - rio(p.x)) + (suave(p * 0.9) - 0.5) * 0.5;
	float corre = (p.y - rio(p.x)) * 1.25 + 0.55 * sin(p.x * 0.55 + p.y * 0.3) + (suave(p * vec2(0.35, 0.8)) - 0.5) * 1.6;
	float cuerda = abs(fract(corre) - 0.5);
	vec3 agua = mix(color_rio, color_rio_claro, corte(cuerda - 0.36, 0.03 + px * 1.2) * 0.9);
	agua = mix(agua, color_tinta, corte(0.07 - cuerda, 0.02 + px * 1.2) * 0.7);
	c = mix(c, agua, corte(al_rio, fino));
	c = mix(c, color_tinta, corte(0.09 - abs(al_rio), fino) * 0.9);

	// la marca de cuando se arrastró: quemada, con el borde comido y las escamas marcadas
	float t = p.y - campana.y;
	float pendiente = (camino(p.y + 0.5) - camino(p.y - 0.5));
	float al_medio = (p.x - camino(p.y)) / sqrt(1.0 + pendiente * pendiente);
	float marca = (1.25 - abs(al_medio) + (suave(p * 1.3) - 0.5) * 0.7) * step(7.0, t);
	vec2 e = vec2(al_medio * 1.6, p.y * 0.8);
	float escama = abs(fract(e.x + e.y) - 0.5) + abs(fract(e.x - e.y) - 0.5);
	vec3 quema = mix(color_quemado, color_quemado * 0.62, corte(escama - 0.62, 0.05 + px) * cerca);
	c = mix(c, quema, corte(marca, fino) * 0.88);
	c = mix(c, color_ceniza * 1.35, corte(0.09 - abs(marca + 0.06), fino) * step(7.0, t) * 0.7);

	// donde se enrosca, la piedra está pulida, y entre las juntas se ve el calor
	vec2 a_ella = p - campana;
	float lejos = length(a_ella);
	float vueltas = abs(fract(lejos * 0.62 + 0.35 * sin(atan(a_ella.y, a_ella.x)) * 0.5) - 0.5);
	float anillo = corte(1.9 - abs(lejos - 4.9) + (granos - 0.5) * 0.7, fino);
	c = mix(c, mix(color_pulido, color_pulido * 0.80, corte(0.10 - vueltas, 0.03 + px)), anillo * 0.75);
	float llega = 10.5 + 3.5 * (suave(p * 0.5) - 0.5) - lejos;
	float brasa = corte(0.075 * clamp(llega / 5.0, 0.0, 1.0) - celda.z, fino) * step(0.0, llega) * step(0.30, azar(celda.xy + 3.0));
	c = mix(c, color_brasa * 0.5, brasa);
	EMISSION = color_brasa * brasa * 0.55 * calor;

	// al pie de las paredes hay sombra
	vec2 l = mitad - abs(p);
	c *= mix(0.62, 1.0, corte(min(l.x, l.y) - 0.7 - suave(p * 1.3) * 0.7, 0.03 + px));
	ALBEDO = c;
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float luz = (step(0.0, cara) * 0.5 + step(0.45, cara) * 0.5) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
