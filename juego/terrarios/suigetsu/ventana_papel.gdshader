shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://terrarios/suigetsu/ruido.gdshaderinc"
// El cuarto a oscuras, adelante de la pecera: una ventana corrediza de papel con la luz de la noche atrás y la sombra de una rama.
uniform vec3 cuarto : source_color = vec3(0.022, 0.032, 0.075);
uniform vec3 papel : source_color = vec3(0.235, 0.315, 0.460);
uniform vec3 madera : source_color = vec3(0.060, 0.050, 0.085);
uniform vec2 medida = vec2(150.0, 90.0);
uniform vec2 ventana = vec2(44.0, 27.0);

float palo(vec2 p, vec2 a, vec2 b, float ga, float gb) {
	float t = clamp(dot(p - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
	return length(p - mix(a, b, t)) - mix(ga, gb, t);
}

void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * medida;
	float px = length(fwidth(p)) + 0.03;
	vec3 c = cuarto;
	vec2 b = ventana - abs(p);
	float adentro = min(b.x, b.y);
	vec3 h = papel * (0.72 + 0.38 * smoothstep(50.0, 0.0, length(p - vec2(-14.0, 9.0))));
	vec2 q = p + 1.2 * (vec2(suave(p * 0.16), suave(p * 0.16 + 7.0)) - 0.5);
	float r = palo(q, vec2(46.0, -8.0), vec2(14.0, 3.0), 1.9, 1.1);
	r = min(r, palo(q, vec2(14.0, 3.0), vec2(-20.0, -1.0), 1.1, 0.25));
	r = min(r, palo(q, vec2(24.0, -0.5), vec2(8.0, 19.0), 0.9, 0.2));
	r = min(r, palo(q, vec2(2.0, 1.6), vec2(-12.0, 13.0), 0.6, 0.15));
	r = min(r, palo(q, vec2(16.0, 9.0), vec2(20.0, 21.0), 0.45, 0.12));
	for (int i = 0; i < 9; i++) {
		float n = float(i);
		vec2 f = vec2(-18.0 + n * 4.1, 1.5 + 13.0 * azar(vec2(n, 2.0)));
		vec2 d = q - f;
		r = min(r, length(d) - 0.95 - 0.30 * cos(5.0 * atan(d.y, d.x) + n));
	}
	h = mix(h, papel * 0.42, corte(-r, 0.25 + px));
	vec2 celda = abs(fract(p / vec2(7.33, 9.0) + 0.5) - 0.5) * vec2(7.33, 9.0);
	h = mix(h, madera, corte(0.22 - min(celda.x, celda.y), px));
	h = mix(h, madera, corte(0.9 - min(abs(abs(p.x) - ventana.x + 0.5), abs(p.x)), px));
	c = mix(c, h, corte(adentro, px));
	c = mix(c, madera * 1.3, corte(1.3 - abs(adentro + 0.6), px));
	ALBEDO = c;
}
