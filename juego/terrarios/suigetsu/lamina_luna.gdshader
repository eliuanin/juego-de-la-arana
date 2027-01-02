shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://terrarios/suigetsu/ruido.gdshaderinc"
// La lámina de atrás de la pecera, que sigue por los costados: un paisaje de tinta con la luna. Del agua para abajo está pintado el reflejo, y ahí la luna es negra.
uniform vec2 luna = vec2(9.0, 13.5);
uniform float luna_radio = 6.0;
// Medio ancho de la pecera y dónde está el vidrio del fondo: ahí dobla.
uniform vec2 esquina = vec2(34.0, -27.0);
uniform vec3 noche_arriba : source_color = vec3(0.055, 0.075, 0.170);
uniform vec3 noche_abajo : source_color = vec3(0.190, 0.270, 0.420);
uniform vec3 color_luna : source_color = vec3(0.96, 0.96, 0.88);
uniform vec3 tinta : source_color = vec3(0.030, 0.040, 0.095);
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float cerro(float x, float semilla) {
	return suave(vec2(x, semilla)) * 0.62 + suave(vec2(x * 2.3, semilla + 4.0)) * 0.26 + suave(vec2(x * 6.1, semilla + 8.0)) * 0.12;
}

void fragment() {
	bool abajo = lugar.y < 0.0;
	float dobla = abs(lugar.x) > esquina.x ? max(lugar.z - esquina.y, 0.0) * sign(lugar.x) : 0.0;
	vec2 p = vec2(clamp(lugar.x, -esquina.x, esquina.x) + dobla, abs(lugar.y));
	if (abajo) {
		p.x += (suave(vec2(p.x * 0.2, p.y * 1.5 - TIME * 0.25)) - 0.5) * 1.1;
	}
	float px = length(fwidth(lugar));
	float f = 0.05 + px;
	float banda = floor((p.y + 1.6 * suave(p * vec2(0.10, 0.5))) / 3.2) * 3.2;
	vec3 c = mix(noche_abajo, noche_arriba, smoothstep(0.0, 21.0, banda));
	float d = length(p - luna);
	for (int i = 0; i < 2; i++) {
		c = mix(c, noche_abajo * 1.35, 0.30 * corte(luna_radio * (1.35 + 0.42 * float(i)) + suave(p * 0.5 + float(i) * 7.0) - 0.5 - d, f));
	}
	vec3 disco = color_luna * mix(1.0, 0.86, corte(suave(p * 0.42 + 5.0) - 0.56, 0.03));
	if (abajo) {
		disco = mix(tinta, color_luna, corte(d - luna_radio * 0.94, f));
	}
	c = mix(c, disco, corte(luna_radio - d, f));
	// nubes largas que le cruzan por adelante
	float nube = suave(vec2(p.x * 0.085 + 2.0, p.y * 0.62)) * 0.75 + suave(vec2(p.x * 0.3, p.y * 1.7)) * 0.25;
	c = mix(c, mix(noche_arriba, noche_abajo, 0.55), 0.92 * corte(nube - 0.66, 0.012 + px * 0.05) * step(7.0, p.y));
	// tres filas de montañas, cada vez más negras, con niebla en el pie
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		float alto = cerro(p.x * (0.045 + 0.018 * n) + n * 3.7, n * 11.0) * (13.5 - 2.8 * n) - 0.8 * n;
		vec3 m = mix(noche_abajo * 0.80, tinta, (n + 0.6) / 2.6);
		m = mix(noche_abajo * 0.95, m, smoothstep(0.0, 0.75, p.y / max(alto, 0.1)));
		m = mix(m, tinta, 0.55 * corte(suave(vec2(p.x * 1.1 + p.y * 0.5, p.y * 0.22 + n * 5.0)) - 0.66, 0.03));
		c = mix(c, m, corte(alto - p.y, f));
	}
	ALBEDO = abajo ? mix(c, tinta, 0.35) : c;
}
