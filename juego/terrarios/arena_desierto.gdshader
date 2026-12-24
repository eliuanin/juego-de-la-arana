shader_type spatial;
// Arena de noche: manchas grandes barridas por el viento, ondas que nacen y se pierden, el rastro que
// dejó el escorpión al salir de la cueva y sombra contra los vidrios. Tonos planos, mismos cortes que comic.gdshader.
uniform sampler2D campos : filter_linear_mipmap, repeat_enable;
// Sombra de contacto de lo que apoya en la arena, vista desde arriba. Sale de terrario/fuentes/escorpion/sombras_piso.gd.
uniform sampler2D piso : filter_linear, repeat_disable, hint_default_black;
uniform vec3 color_clara : source_color = vec3(0.80, 0.64, 0.43);
uniform vec3 color_arena : source_color = vec3(0.69, 0.51, 0.34);
uniform vec3 color_onda : source_color = vec3(0.38, 0.29, 0.23);
uniform vec3 color_borde : source_color = vec3(0.31, 0.24, 0.22);
uniform vec3 color_contacto : source_color = vec3(0.60, 0.56, 0.72);
uniform vec2 mitad = vec2(26.0, 21.0);
// El charco de luz de la lámpara de calor va pintado: no gasta una luz de verdad.
uniform vec2 lampara = vec2(0.0, 10.0);
// Los faroles: x, y, z y alcance. Los pone EstiloMundo.poner_focos().
uniform vec4 focos[4];
uniform vec3 color_foco : source_color = vec3(1.0, 0.50, 0.18);
uniform vec3 color_lampara : source_color = vec3(0.69, 0.51, 0.34);
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// corte duro pero sin dientes, de cerca y de lejos
float corte(float v, float ancho) {
	return smoothstep(-ancho, ancho, v);
}

void fragment() {
	vec2 p = lugar.xz;
	vec3 grande = texture(campos, p * vec2(0.018, 0.022)).rgb;
	vec3 medio = texture(campos, p * vec2(0.05, 0.061) + 0.37).rgb;
	float px = max(length(dFdx(p)), length(dFdy(p)));

	float mancha = grande.g + (medio.r - 0.5) * 0.5;
	vec3 c = mix(color_arena, color_clara, corte(mancha - 0.53, 0.004 + px * 0.05));

	// ondas del viento: solo donde sopla, y ahí se afinan hasta desaparecer
	float fase = p.y * 0.95 + p.x * 0.22 + sin(p.x * 0.17 + sin(p.y * 0.11) * 1.7) * 1.3
			+ sin(p.y * 0.23 - p.x * 0.09 + 2.0) * 0.8 + sin(p.x * 0.61 + p.y * 0.3) * 0.16;
	float f = abs(fract(fase) - 0.5);
	float sopla = clamp((grande.b * 0.35 + medio.g * 0.65 - 0.47) * 3.2, 0.0, 1.0);
	float onda = corte(sopla * 0.11 - f, 0.004 + px * 0.9) * step(0.001, sopla);
	c = mix(c, color_onda, onda * (1.0 - smoothstep(0.12, 0.4, px)));

	// rastro: la panza arrastrada y las patas a los dos lados
	float z = p.y + mitad.y - 3.2;
	float centro = sin(z * 0.42) * 1.3 * smoothstep(0.0, 5.0, z);
	float lejos = abs(p.x - centro);
	float hay = step(0.0, z) * (1.0 - smoothstep(9.0, 17.0, z + medio.b * 3.0));
	float panza = corte(0.13 * hay * (0.5 + medio.b) - lejos, 0.01 + px);
	vec2 pie = vec2(lejos - 1.15 - 0.35 * step(0.5, fract(z * 0.5)), fract(z + step(centro, p.x) * 0.5) - 0.5);
	float patas = corte(0.13 * hay - length(pie * vec2(0.8, 0.5)), 0.01 + px) * step(0.01, hay);
	c = mix(c, color_onda, max(panza * step(0.01, hay), patas));

	// granitos: uno cada tanto
	vec2 celda = floor(p * 2.0);
	vec2 dentro = fract(p * 2.0) - 0.5 - (vec2(azar(celda + 3.1), azar(celda + 7.7)) - 0.5) * 0.6;
	float grano = step(0.90, azar(celda)) * corte(0.05 + 0.07 * azar(celda + 1.3) - length(dentro * vec2(1.0, 1.5)), 0.01 + px);
	c = mix(c, color_borde, grano * (1.0 - smoothstep(0.05, 0.2, px)));

	// contra los vidrios se oscurece, con un borde irregular
	vec2 d = mitad - abs(p);
	float orilla = min(d.x, d.y) - 0.5 - medio.r * 2.6;
	c = mix(color_borde, c, corte(orilla, 0.02 + px));

	// sombra de contacto: oscura contra la base y rayada en el borde, como a pluma
	float tapa = texture(piso, p / (mitad * 2.0) + 0.5).r;
	float raya = abs(fract((p.x + p.y * 0.8) * 1.5 + medio.r * 0.8) - 0.5) * 2.0;
	raya = mix(raya, 0.5, smoothstep(0.08, 0.3, px));
	float contacto = max(corte(tapa - 0.52, 0.02 + px * 0.2), corte(tapa * 1.9 - 0.22 - raya * 0.78, 0.05 + px * 1.5) * 0.75);
	c = mix(c, c * color_contacto, contacto);
	ALBEDO = c;

	float al_foco = length(p - lampara);
	EMISSION = c * color_lampara * 0.55 * (corte(8.9 - al_foco, 0.01 + px) + corte(4.6 - al_foco, 0.01 + px));
	for (int i = 0; i < 4; i++) {
		if (focos[i].w > 0.0) {
			float d = length(p - focos[i].xz) + (medio.g - 0.5) * 0.7;
			EMISSION += c * color_foco * 0.42 * (corte(focos[i].w * 0.95 - d, 0.02 + px) + corte(focos[i].w * 0.55 - d, 0.02 + px));
		}
	}
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	// los médanos: la ladera que da la espalda a la luna queda a media luz
	float luz = (step(0.0, cara) * 0.45 + step(0.60, cara) * 0.55) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
