shader_type spatial;
render_mode shadows_disabled, unshaded;
#include "res://terrarios/suigetsu/ruido.gdshaderinc"
// La arena del fondo: rizada, con piedritas, y la red de luz que hace el agua moviéndose encima.
uniform vec3 clara : source_color = vec3(0.50, 0.56, 0.66);
uniform vec3 oscura : source_color = vec3(0.30, 0.36, 0.50);
uniform vec3 luz : source_color = vec3(0.78, 0.90, 1.0);
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Distancia al borde más cercano entre celdas: una red.
float red(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 8.0;
	float b = 8.0;
	for (int x = -1; x < 2; x++) {
		for (int y = -1; y < 2; y++) {
			vec2 v = vec2(float(x), float(y));
			vec2 o = 0.5 + 0.38 * sin(t + 6.28 * vec2(azar(i + v), azar(i + v + 17.0)));
			float d = length(v + o - f);
			b = d < a ? a : min(b, d);
			a = min(a, d);
		}
	}
	return b - a;
}

void fragment() {
	vec2 p = lugar.xz;
	float px = length(fwidth(p));
	float riza = sin(p.y * 2.2 + 3.0 * suave(p * 0.22) + 1.2 * suave(p * 0.7));
	vec3 c = mix(clara, oscura, 0.55 * corte(riza - 0.35, 0.05 + px) + 0.30 * corte(suave(p * 0.16 + 3.0) - 0.55, 0.05));
	vec2 celda = floor(p * 1.3);
	float piedrita = step(0.80, azar(celda)) * corte(0.20 * azar(celda + 3.0) + 0.05 - length(fract(p * 1.3) - 0.5), 0.02 + px);
	c = mix(c, oscura * 0.6, piedrita);
	float malla = red(p * 0.20 + 0.25 * suave(p * 0.4), TIME * 0.55);
	c = mix(c, luz, 0.42 * (1.0 - smoothstep(0.03, 0.12, malla)));
	ALBEDO = c;
}
