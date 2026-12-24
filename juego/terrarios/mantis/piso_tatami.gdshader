shader_type spatial;
// El piso de la pecera de la mantis: tatami en el centro, un río chico alrededor y musgo contra las paredes, todo
// pintado sobre un piso liso (nada traba ni hace caer). El río parece hondo porque el fondo se corre con la vista.
// Tonos planos, como comic_mundo.gdshader.
uniform sampler2D estrellas : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D musgo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 mitad = vec2(24.0, 19.0);
// Medio lado del tatami: 9 x 6 cuadrados de lado "paso"; cada estera ocupa dos.
uniform vec2 tatami = vec2(17.1, 11.4);
uniform float paso = 3.8;
uniform float marco = 0.75;
uniform vec2 orilla = vec2(21.4, 15.7);
uniform float hondo = 1.1;
uniform vec3 color_paja : source_color = vec3(0.62, 0.55, 0.36);
uniform vec3 color_paja_oscura : source_color = vec3(0.52, 0.47, 0.31);
uniform vec3 color_cinta : source_color = vec3(0.10, 0.17, 0.15);
uniform vec3 color_madera : source_color = vec3(0.36, 0.22, 0.16);
uniform vec3 color_agua : source_color = vec3(0.10, 0.34, 0.39);
uniform vec3 color_fondo : source_color = vec3(0.05, 0.17, 0.24);
uniform vec3 color_brillo : source_color = vec3(0.55, 0.88, 0.78);
uniform vec3 color_tinta : source_color = vec3(0.06, 0.08, 0.09);
uniform vec3 color_estrella : source_color = vec3(0.66, 1.0, 0.76);
// Quién está en el agua: x, z y cuánto la mueve. Los pone arena_tatami.gd.
uniform vec3 mojados[2];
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

// Negativo adentro del río.
float rio(vec2 p) {
	float afuera = caja(p, orilla, 4.0) + (suave(p * 0.35 + 3.0) - 0.5) * 1.3;
	return max(afuera, -caja(p, tatami + marco, 0.0));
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
	float n = suave(p * 1.3);
	float al_tatami = caja(p, tatami, 0.0);
	float agua = rio(p);
	vec3 luz_propia = vec3(0.0);

	// musgo, con canto rodado en la orilla
	vec3 c = texture(musgo, p * 0.085).rgb * vec3(0.72, 0.78, 0.82);
	vec2 celda = floor(p * 1.5);
	vec2 en = fract(p * 1.5) - 0.5 - (vec2(azar(celda + 3.1), azar(celda + 7.7)) - 0.5) * 0.25;
	float piedra = 0.40 + 0.08 * azar(celda) - length(en * vec2(1.0, 0.85 + 0.5 * azar(celda + 1.7)));
	float con_piedra = step(rio((celda + 0.5) / 1.5), 0.75);
	c *= mix(1.0, 0.55, con_piedra * corte(piedra + 0.07, 0.02 + px));
	vec3 gris = mix(vec3(0.36, 0.40, 0.42), vec3(0.58, 0.60, 0.57), azar(celda + 9.0));
	gris *= 0.78 + 0.22 * corte(en.x * 0.5 - en.y + 0.06, 0.02 + px);
	c = mix(c, gris, con_piedra * corte(piedra, 0.02 + px));

	if (agua < 0.1) {
		vec3 ojo = normalize(lugar - CAMERA_POSITION_WORLD);
		vec2 corre = ojo.xz / max(-ojo.y, 0.25);
		// el fondo, corrido por lo hondo; si cae afuera del río se ve el costado
		vec2 f = p + corre * hondo;
		float costado = rio(f);
		vec2 cf = floor(f * 1.1);
		vec2 ef = fract(f * 1.1) - 0.5 - (vec2(azar(cf + 2.0), azar(cf + 5.0)) - 0.5) * 0.3;
		float canto = step(0.45, azar(cf + 8.0)) * corte(0.2 + 0.2 * azar(cf) - length(ef), 0.03 + px);
		vec3 a = mix(color_fondo, color_agua, 0.30 + 0.45 * canto);
		a = mix(a, color_agua, corte(suave(f * 0.7) - 0.55, 0.03) * 0.5);
		a = mix(a, color_fondo * 0.55, corte(costado, fino));
		// la corriente da la vuelta al tatami: "vuelta" corre a lo largo y "borde" a lo ancho
		vec2 u = abs(p) - tatami;
		bool por_x = u.x < u.y;
		float vuelta = por_x ? p.x * -sign(p.y) : p.y * sign(p.x);
		float borde = por_x ? p.y : p.x;
		vec2 b = vec2(vuelta * 0.42 + TIME * 0.55, borde * 2.0);
		float trazo = corte(suave(b) * suave(b * vec2(1.6, 1.3) + 9.0) - 0.47, 0.02 + px * 0.3);
		// anillos alrededor de quien camina por el agua
		float ondas = 0.0;
		for (int i = 0; i < 2; i++) {
			float r = length(p - mojados[i].xy);
			ondas = max(ondas, mojados[i].z * corte(fract(r * 0.8 - TIME * 1.3) - 0.82, 0.04 + px) * (1.0 - smoothstep(1.6, 4.2, r)));
		}
		a = mix(a, color_brillo, max(trazo * 0.55, ondas * 0.8));
		// las estrellas del techo de la habitación reflejadas (cuenta como más bajo, para que entren más)
		vec2 tiembla = vec2(suave(p * 1.6 + TIME * 0.7), suave(p * 1.6 - TIME * 0.6 + 20.0)) - 0.5;
		vec3 e = textureLod(estrellas, (p + corre * 5.0 + tiembla * 0.5) / (mitad * 2.0) + 0.5, 1.5).rgb;
		luz_propia = color_estrella * (0.55 * max(e.r, e.b) + 0.10 * e.g) * (1.0 - trazo) * corte(-agua - 0.1, fino);
		a = mix(a, color_brillo, corte(0.12 + 0.07 * sin(vuelta * 1.7 + TIME) + agua, fino) * 0.45);  // espuma en la orilla
		c = mix(c, a, corte(-agua, fino));
	}

	if (al_tatami < marco + 0.1) {
		// el marco de madera, y adentro las esteras
		bool costados = abs(p.x) - tatami.x > abs(p.y) - tatami.y;
		vec3 m = tablas((costados ? p.yx : p) + 1.9, 3.8, px);
		m = mix(m, color_tinta, corte(0.07 - abs(al_tatami - marco), fino) * 0.9);
		m *= 1.0 + 0.35 * corte(0.10 - abs(al_tatami - marco + 0.16), fino);
		if (al_tatami < 0.05) {
			m = mix(m, esteras(p, px), corte(-al_tatami, fino));
		}
		m = mix(m, color_tinta, corte(0.05 - abs(al_tatami), fino) * 0.8);
		c = mix(c, m, corte(marco + 0.05 - al_tatami, fino));
	}

	// al pie de las paredes hay sombra; del otro lado siguen las tablas de la casa
	vec2 l = mitad - abs(p);
	float adentro = min(l.x, l.y);
	c *= mix(0.55, 1.0, corte(adentro - 0.6 - n * 0.9, 0.03 + px));
	ALBEDO = adentro < 0.0 ? tablas(p, 3.0, px) * 0.35 : c;
	EMISSION = luz_propia;
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float luz = (step(0.0, cara) * 0.5 + step(0.45, cara) * 0.5) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
