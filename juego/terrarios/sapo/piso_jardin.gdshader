shader_type spatial;
// El piso del jardín del sapo: musgo, el patio de grava rastrillada, el estanque con su arroyo y la orilla, todo
// pintado sobre un piso liso (nada sobresale: lo que se ve es donde se pisa). Tonos planos, como comic_mundo.gdshader.
// Mapa visto de arriba (terrario/fuentes/sapo/pintura.py): rojo = distancia al agua, verde = distancia a la grava
// (0.5 es el borde, 8 unidades de punta a punta), azul = sombra de lo que apoya.
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform sampler2D musgo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 mitad = vec2(48.0, 32.0);
uniform vec3 color_grava : source_color = vec3(0.60, 0.57, 0.49);
uniform vec3 color_surco : source_color = vec3(0.47, 0.45, 0.40);
uniform vec3 color_tierra : source_color = vec3(0.33, 0.26, 0.20);
uniform vec3 color_agua : source_color = vec3(0.13, 0.33, 0.37);
uniform vec3 color_hondo : source_color = vec3(0.07, 0.20, 0.27);
uniform vec3 color_brillo : source_color = vec3(0.55, 0.76, 0.74);
uniform vec3 color_tinta : source_color = vec3(0.10, 0.12, 0.10);
uniform vec3 color_foco : source_color = vec3(1.0, 0.58, 0.24);
// Lo que rodean los surcos del rastrillo: x, z y radio. El primero es el lugar del sapo.
uniform vec3 centros[5];
// Los faroles: x, z y alcance.
uniform vec3 faroles[8];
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
	float fino = 0.015 + px * 0.6;
	vec3 m = texture(mapa, p / (mitad * 2.0) + 0.5).rgb;
	float agua = (m.r - 0.5) * 8.0;
	float grava = (m.g - 0.5) * 8.0;
	float n = suave(p * 1.3);
	float n_fino = suave(p * 5.0);

	// musgo
	vec3 c = texture(musgo, p * 0.085).rgb;
	c *= vec3(0.86, 0.84, 0.90) * mix(0.84, 1.06, corte(suave(p * 0.13 + 4.0) - 0.5, 0.02));

	// grava: surcos en redondo alrededor de las piedras y del lugar del sapo, derechos en el resto
	float borde = grava + (n_fino - 0.5) * 0.16;
	float cerca = 1e3;
	float vuelta = 0.0;
	for (int i = 0; i < 5; i++) {
		float d = length(p - centros[i].xy) - centros[i].z;
		float ancho = i == 0 ? 0.0 : 4.6;
		if (d < ancho && d - ancho < cerca) {
			cerca = d - ancho;
			vuelta = length(p - centros[i].xy);
		}
	}
	float fase = cerca < 0.0 ? vuelta : p.y + sin(p.x * 0.16) * 0.8;
	float surco = abs(fract(fase / 0.92) - 0.5) * 2.0;
	float raya = corte(surco - 0.70, 0.05 + px * 1.6) * (1.0 - smoothstep(0.16, 0.6, px));
	vec3 g = mix(color_grava, color_surco, max(raya, 0.24 * smoothstep(0.16, 0.6, px)));
	g = mix(g, color_surco * 0.94, corte(0.10 - abs(cerca), fino) * 0.8);
	vec2 celda = floor(p * 3.0);
	vec2 dentro = fract(p * 3.0) - 0.3 - 0.4 * vec2(azar(celda + 3.1), azar(celda + 7.7));
	g *= 1.0 - 0.2 * step(0.86, azar(celda)) * corte(0.10 - length(dentro), 0.02 + px * 1.5) * (1.0 - smoothstep(0.03, 0.12, px));
	c = mix(c, color_tinta * 1.6, corte(0.22 - borde, fino) * 0.75);
	c = mix(c, g, corte(-borde, fino));

	// orilla de tierra mojada y agua
	c = mix(c, color_tierra, corte(0.75 + (n - 0.5) * 0.7 - agua, fino));
	if (agua < 0.4) {
		float hondo = -agua;
		vec3 a = mix(color_agua, color_hondo, corte(hondo - 1.5 - (n - 0.5) * 0.9, fino));
		a = mix(a, color_agua * 1.35, corte(0.45 - hondo + (n - 0.5) * 0.25, fino) * 0.7);
		// anillos que se abren desde donde cae el arroyo, cortados como trazos
		float r = length(p - vec2(28.0, -3.6));
		float t = r * 0.62 - TIME * 0.28;
		float trazo = step(0.15, sin(atan(p.y + 3.6, p.x - 28.0) * 5.0 + floor(t) * 2.3));
		float onda = corte(fract(t) - 0.90, 0.03 + px * 0.6) * trazo * step(0.5, hondo) * (1.0 - smoothstep(5.0, 11.0, r));
		// brillos quietos que titilan apenas
		vec2 b = p * vec2(0.55, 1.9) + vec2(TIME * 0.10, 0.0);
		float brillo = corte(suave(b) * suave(b * 1.7 + 9.0) - 0.50, 0.02) * step(0.25, hondo);
		a = mix(a, color_brillo, max(onda * 0.55, brillo * 0.8));
		c = mix(c, color_tinta, corte(0.10 - abs(agua), fino) * 0.8);
		c = mix(c, a, corte(-agua, fino));
	}

	// contra los vidrios se oscurece, y al pie de cada cosa hay sombra
	vec2 l = mitad - abs(p);
	c *= mix(0.62, 1.0, corte(min(l.x, l.y) - 0.7 - n * 1.6, 0.03 + px));
	float rayita = abs(fract((p.x + p.y * 0.8) * 1.6 + n * 0.8) - 0.5) * 2.0;
	rayita = mix(rayita, 0.5, smoothstep(0.08, 0.3, px));
	float contacto = max(corte(m.b - 0.60, 0.03 + px * 0.2), corte(m.b * 1.7 - 0.25 - rayita * 0.75, 0.06 + px * 1.5) * 0.75);
	c *= mix(vec3(1.0), vec3(0.58, 0.58, 0.68), contacto);
	ALBEDO = c;

	// los faroles alumbran pintados, en dos escalones
	EMISSION = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float d = length(p - faroles[i].xy) + (n - 0.5) * 0.7;
		if (d < faroles[i].z * 1.1) {
			EMISSION += c * color_foco * 0.34 * (corte(faroles[i].z * 0.95 - d, 0.02 + px) + corte(faroles[i].z * 0.55 - d, 0.02 + px));
		}
	}
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float luz = (step(0.0, cara) * 0.5 + step(0.45, cara) * 0.5) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
