shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://terrarios/suigetsu/ruido.gdshaderinc"
// El vidrio: arriba casi nada, abajo azul de tanta agua, y una línea clara donde el agua se le pega.
uniform vec4 tinte : source_color = vec4(0.45, 0.66, 0.85, 0.05);
uniform vec4 tinte_agua : source_color = vec4(0.035, 0.100, 0.220, 0.55);
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float l = lugar.x + lugar.z;
	float t = fract(l * 0.040 + lugar.y * 0.026);
	float barra = step(0.10, t) * step(t, 0.17) + step(0.20, t) * step(t, 0.215);
	float px = fwidth(lugar.y);
	vec4 c = vec4(tinte.rgb, tinte.a + barra * 0.06);
	c = mix(c, tinte_agua, corte(-lugar.y, px + 0.01));
	float borde = 0.30 + 0.10 * sin(l * 0.9 + TIME * 0.5) - abs(lugar.y - 0.12);
	c = mix(c, vec4(0.72, 0.88, 1.0, 0.65), corte(borde - 0.14, 0.02 + px));
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
