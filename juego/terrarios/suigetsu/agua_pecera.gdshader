shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://terrarios/suigetsu/ruido.gdshaderinc"
// La superficie de la pecera de Suigetsu, quieta como un espejo. Deja ver lo de abajo, y cuanto más hondo está, más azul:
// el pez se pierde al bajar y se aclara al subir, que es como se sabe que viene. Refleja la luna de la lámina del fondo.
uniform sampler2D hondura : hint_depth_texture, filter_nearest;
uniform vec3 color_claro : source_color = vec3(0.16, 0.42, 0.56);
uniform vec3 color_hondo : source_color = vec3(0.030, 0.085, 0.200);
uniform vec3 color_brillo : source_color = vec3(0.72, 0.88, 1.0);
uniform vec3 color_luna : source_color = vec3(0.96, 0.96, 0.88);
// Cuánto tapa cada unidad de agua.
uniform float turbia = 0.036;
// Dónde está la luna en la lámina, y su radio. Los pone arena_suigetsu.gd.
uniform vec3 luna = vec3(9.0, 13.5, -28.0);
uniform float luna_radio = 6.0;
// Quién toca el agua: x, z, cuánto la mueve y qué tan grande es.
uniform vec4 mojados[3];
// Los costados del agua, vistos desde afuera de la pecera: sin anillos ni luna.
uniform bool costado = false;
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = texture(hondura, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
#endif
	vec4 atras = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float agua = max(length(atras.xyz / atras.w) - length(VERTEX), 0.0);
	float tapa = 1.0 - exp(-agua * turbia);
	vec2 p = lugar.xz;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	vec3 ojo = normalize(lugar - CAMERA_POSITION_WORLD);
	float rasante = pow(1.0 - min(abs(ojo.y), 1.0), 4.0);
	vec3 c = mix(color_claro, color_hondo, smoothstep(0.1, 0.75, tapa));
	float a = max(0.10 + 0.86 * tapa, costado ? 0.0 : rasante * 0.80);

	// anillos finos de tinta clara alrededor de quien la toca
	float onda = 0.0;
	for (int i = 0; i < 3; i++) {
		float r = length(p - mojados[i].xy) / max(mojados[i].w, 0.1);
		float fila = fract(r * 1.1 - TIME * 0.8);
		onda = max(onda, mojados[i].z * corte(fila - 0.90, 0.03 + px) * (1.0 - smoothstep(1.0, 3.6, r)));
	}
	// algún trazo suelto, muy quieto
	float trazo = corte(suave(vec2(p.x * 0.16 + TIME * 0.05, p.y * 1.1)) * suave(p * vec2(0.35, 0.5) - TIME * 0.04 + 9.0) - 0.60, 0.012 + px * 0.2);
	// la luna: se sigue el rebote de la vista hasta la lámina
	vec3 rebote = vec3(ojo.x, -ojo.y, ojo.z);
	float luz = 0.0;
	if (rebote.z < -0.01 && ojo.y < 0.0) {
		vec3 q = lugar + rebote * ((luna.z - lugar.z) / rebote.z);
		float tiembla = (suave(vec2(p.x * 0.5, p.y * 1.7 + TIME * 0.35)) - 0.5) * 2.2;
		float fajas = step(0.16, abs(fract(p.y * 0.42 + TIME * 0.03) - 0.5) + 0.25 * suave(p * 0.8));
		luz = corte(luna_radio - length(q.xy - luna.xy + vec2(tiembla, 0.0)), 0.25) * mix(fajas, 1.0, 0.25);
	}
	if (costado) {
		onda = 0.0;
		trazo = 0.0;
		luz = 0.0;
	}
	c = mix(c, color_brillo, max(onda * 0.75, trazo * 0.35));
	a = max(a, max(onda * 0.75, trazo * 0.5));
	c = mix(c, color_luna, luz * 0.85);
	a = max(a, luz * 0.80);
	ALBEDO = c;
	ALPHA = a;
}
