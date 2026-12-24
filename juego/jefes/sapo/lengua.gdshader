shader_type spatial;
render_mode shadows_disabled;
// Carne húmeda en el estilo cómic: pliegues que cruzan de lado a lado, bordes claros, botones y un brillo duro que corre.
#include "res://jefes/sapo/lengua.gdshaderinc"
uniform vec3 carne : source_color = vec3(0.74, 0.20, 0.30);
uniform vec3 clara : source_color = vec3(0.93, 0.42, 0.36);
uniform vec3 honda : source_color = vec3(0.43, 0.08, 0.21);
uniform vec3 boton : source_color = vec3(1.0, 0.78, 0.55);
uniform vec3 baba : source_color = vec3(1.0, 0.96, 0.90);
varying float arriba;
varying float metros;

void vertex() {
	arriba = NORMAL.y;
	metros = largo > 0.0 ? UV.y * largo : UV.y * 3.3;
	VERTEX = estirar(VERTEX);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float lado = abs(x);
	// pliegues: arcos que cruzan la cinta, más finos hacia los bordes
	float f = fract(metros * 0.95 + lado * lado * 0.55);
	vec3 c = mix(carne, honda, step(f, 0.30 * (1.0 - 0.75 * lado)));
	c = mix(c, clara, step(0.76 + 0.05 * sin(metros * 5.0), lado));
	// los botones: una hilera despareja de cada lado
	vec2 q = vec2(sign(x), metros * 1.55 + 0.35 * sign(x));
	float cual = floor(q.y) + 20.0 * q.x;
	vec2 p = vec2((lado - 0.50 - 0.07 * sin(cual * 2.3)) * 0.95, (fract(q.y) - 0.5) / 1.55);
	float tam = 0.10 + 0.035 * sin(cual * 5.3);
	float hay = step(0.2, arriba);
	c = mix(c, honda, hay * step(length(p - vec2(0.0, -0.035)), tam * 1.25));
	c = mix(c, boton, hay * step(length(p), tam));
	c = mix(c, honda, step(arriba, -0.2) * step(lado, 0.85));
	// el brillo mojado, cortado en tramos, sobre un borde
	float tramo = step(-0.15, sin(metros * 2.1 + 0.8 * sin(metros * 1.3) - fase * 0.35));
	float b = step(abs(x + 0.86), 0.04) * tramo * step(0.0, arriba);
	ALBEDO = c;
	EMISSION = baba * b * 0.75;
}

void light() {
	float luz = step(0.0, dot(NORMAL, LIGHT)) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
