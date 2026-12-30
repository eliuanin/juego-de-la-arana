shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// El agua que llena el torii cuando el sapo ya no toca: un velo opaco que sube del piso, con los anillos de un golpe de
// tambor. Donde lo cruza la araña se abren más.
uniform vec2 medida = vec2(15.0, 9.3);
uniform float sube = 1.0;
// Dónde lo cruza (en unidades del velo, desde abajo al medio) y hace cuánto. Negativo: todavía no.
uniform vec2 cruce = vec2(0.0, 1.4);
uniform float hace = -1.0;
uniform vec3 hondo : source_color = vec3(0.05, 0.20, 0.24);
uniform vec3 medio : source_color = vec3(0.10, 0.42, 0.44);
uniform vec3 claro : source_color = vec3(0.42, 0.80, 0.70);
uniform vec3 espuma : source_color = vec3(0.92, 1.0, 0.88);

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * medida.x, (1.0 - UV.y) * medida.y);
	float borde = sube * (medida.y + 1.2) - 0.6 + 0.35 * sin(p.x * 1.3 + TIME * 3.0) + 0.2 * sin(p.x * 3.1 - TIME * 4.3);
	if (p.y > borde) discard;
	float r = length((p - vec2(0.0, 3.6)) * vec2(1.0, 1.15));
	float onda = sin(r * 2.2 - TIME * 2.4 + 0.5 * sin(p.x * 0.8 + TIME));
	float cerca = 1.0 - smoothstep(0.0, 7.5, r);
	vec3 c = mix(hondo, medio, step(0.25, cerca));
	c = mix(c, claro, step(0.90 - 0.5 * cerca, onda) * (0.35 + 0.5 * cerca));
	c = mix(c, claro, step(0.80, cerca) * 0.8);
	if (hace >= 0.0) {
		float d = length(p - cruce);
		float anillo = abs(d - hace * 7.0) - 0.28 * exp(-hace * 1.2);
		float otro = abs(d - hace * 4.2) - 0.18 * exp(-hace * 1.2);
		c = mix(c, espuma, step(min(anillo, otro), 0.0) * exp(-hace));
	}
	c = mix(c, espuma, step(borde - 0.22, p.y) * (1.0 - step(1.0, sube)));
	ALBEDO = c;
}
