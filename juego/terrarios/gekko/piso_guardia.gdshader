shader_type spatial;
// El piso del puesto de guardia: tatami en el centro y alrededor un pasillo de madera, pintado sobre un piso liso.
// Tonos planos, como comic_mundo.gdshader.
uniform vec2 mitad = vec2(29.0, 23.0);
// Medio lado del tatami: 15 x 10 cuadrados de lado "paso"; cada estera ocupa dos.
uniform vec2 tatami = vec2(25.5, 17.0);
uniform float paso = 3.4;
uniform vec3 color_paja : source_color = vec3(0.60, 0.55, 0.38);
uniform vec3 color_paja_oscura : source_color = vec3(0.51, 0.47, 0.33);
uniform vec3 color_cinta : source_color = vec3(0.20, 0.09, 0.12);
uniform vec3 color_madera : source_color = vec3(0.36, 0.22, 0.17);
// Visto de arriba: rojo = quemado por el farol, verde = gastado de tanto rondar, azul = arañazos. Lo pinta
// terrario/fuentes/gekko/pintura.py.
uniform sampler2D mapa : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform vec3 color_nueva : source_color = vec3(0.55, 0.55, 0.37);
uniform vec3 color_gastada : source_color = vec3(0.74, 0.68, 0.49);
uniform vec3 color_tinta : source_color = vec3(0.06, 0.05, 0.08);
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

float caja(vec2 p, vec2 medio, float redondo) {
	vec2 d = abs(p) - medio + redondo;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - redondo;
}

vec3 esteras(vec2 p, float px) {
	vec2 q = (p + tatami) / paso;
	float fila = floor(q.y / 2.0);
	vec2 en = vec2(mod(q.x, 3.0), mod(q.y, 2.0));
	// de cada tres columnas, una estera parada y dos acostadas; fila por medio cambia de lado
	bool dado_vuelta = mod(fila, 2.0) > 0.5;
	if (dado_vuelta) {
		en.x = 3.0 - en.x;
	}
	bool parada = en.x < 1.0;
	vec2 l = parada ? vec2(en.x, en.y * 0.5) : vec2(fract(en.y), (en.x - 1.0) * 0.5);  // a lo ancho y a lo largo
	float cual = azar(vec2(floor(q.x / 3.0) * 3.0 + (parada ? 0.0 : 1.0 + floor(en.y)), fila));
	vec3 c = mix(color_paja, color_paja_oscura, parada ? 0.75 : 0.0) * (0.94 + 0.1 * cual);
	c = mix(c, color_nueva, step(0.88, cual));  // alguna la cambió hace menos
	// el tejido, que de lejos se vuelve liso
	float cerca = 1.0 - smoothstep(0.015, 0.06, px);
	float hilo = parada ? p.y : p.x;
	c *= 1.0 - 0.10 * cerca * step(0.5, fract(hilo * 8.0));
	c *= 1.0 - 0.07 * corte(suave(vec2(l.x * 5.0, l.y * 1.2) + cual * 40.0) - 0.62, 0.02);
	// la cinta en los lados largos y la junta en los cortos
	float al_borde = min(l.x, 1.0 - l.x) * paso;
	float a_la_punta = min(l.y, 1.0 - l.y) * paso * 2.0;
	c = mix(c, color_cinta, corte(0.13 - al_borde, 0.01 + px * 0.6));
	return mix(c, color_cinta, corte(0.04 - a_la_punta, 0.01 + px * 0.6) * 0.8);
}

vec3 tablas(vec2 p, float ancho, float px) {
	float n = p.x / ancho;
	vec3 c = color_madera * (0.85 + 0.25 * azar(vec2(floor(n), 5.0)));
	c *= 1.0 - 0.16 * corte(suave(vec2(p.x * 7.0, p.y * 0.5)) - 0.6, 0.05);
	return mix(c, color_tinta, corte(0.04 - abs(fract(n + 0.5) - 0.5) * ancho, 0.01 + px * 0.6));
}

void fragment() {
	vec2 p = lugar.xz;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	float fino = 0.015 + px * 0.6;
	float al_tatami = caja(p, tatami, 0.0);
	bool costados = abs(p.x) - tatami.x > abs(p.y) - tatami.y;
	vec3 c = tablas(costados ? p : p.yx, 1.35, px);
	c = mix(c, esteras(p, px), corte(-al_tatami, fino));
	c = mix(c, color_tinta, corte(0.10 - abs(al_tatami), fino) * 0.9);
	vec3 marcas = texture(mapa, p / (mitad * 2.0) + 0.5).rgb;
	float hebra = suave(p * vec2(2.2, 2.2)) * 0.5;
	c = mix(c, al_tatami < 0.0 ? color_gastada : c * 1.12, corte(marcas.g - 0.35 - hebra, 0.03 + px) * 0.55);
	c = mix(c, color_tinta, corte(marcas.b - 0.45, 0.2) * 0.75);
	c = mix(c, c * vec3(0.72, 0.56, 0.44), corte(marcas.r - 0.30, 0.03 + px));
	c = mix(c, color_tinta, corte(marcas.r - 0.74, 0.03 + px) * 0.72);
	// al pie de las paredes hay sombra
	vec2 l = mitad - abs(p);
	c *= mix(0.6, 1.0, corte(min(l.x, l.y) - 0.6 - suave(p * 1.3) * 0.6, 0.03 + px));
	ALBEDO = c;
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float luz = (step(0.0, cara) * 0.5 + step(0.45, cara) * 0.5) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
