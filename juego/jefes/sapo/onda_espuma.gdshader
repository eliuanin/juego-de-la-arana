shader_type spatial;
// Las bolas de espuma que lleva la onda redonda. VERTEX: la bola, de radio 1. UV: en qué parte del perfil va. UV2: la vuelta y su tamaño.
#include "res://jefes/sapo/onda_sombra.gdshaderinc"
#include "res://jefes/sapo/onda_forma.gdshaderinc"
uniform vec3 luz : source_color = vec3(1.0, 0.975, 0.920);
uniform vec3 sombra_espuma : source_color = vec3(0.96, 0.76, 0.46);
varying vec3 lugar;
varying float arriba;

void vertex() {
	float a = UV2.x;
	float hierve = 0.5 + 0.5 * sin(TIME * 13.0 + a * 57.0);
	float tam = UV2.y * (0.85 + 0.35 * hierve) * (1.0 + radio * 0.045) * (0.6 + 0.4 * alto);
	arriba = NORMAL.y;
	VERTEX = en_onda(UV, a) + VERTEX * tam + vec3(0.0, 0.10 * hierve, 0.0);
	lugar = (MODEL_MATRIX * vec4(en_onda(UV, a), 1.0)).xyz;
}

void fragment() {
	if (tapada(lugar) || afuera(lugar)) {
		discard;
	}
	ALBEDO = mix(sombra_espuma, luz, smoothstep(-0.45, 0.35, arriba));
	EMISSION = sombra_espuma * 0.16;
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float s = smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += (smoothstep(-0.25, 0.0, cara) * 0.5 + smoothstep(0.25, 0.5, cara) * 0.5) * s * LIGHT_COLOR / PI;
}
