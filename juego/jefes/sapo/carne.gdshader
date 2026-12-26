shader_type spatial;
render_mode ambient_light_disabled;
// Las paredes y el piso de la panza por dentro: carne mojada con volumen, que recibe las luces de acá abajo (el sol no llega).
#include "res://jefes/sapo/panza.gdshaderinc"
uniform vec3 color : source_color = vec3(0.66, 0.20, 0.28);
uniform vec3 color_claro : source_color = vec3(0.90, 0.46, 0.45);
uniform vec3 color_oscuro : source_color = vec3(0.25, 0.05, 0.19);
uniform vec3 inflamada : source_color = vec3(0.93, 0.36, 0.16);
varying vec3 lugar;
varying float lomo;

void vertex() {
	lugar = VERTEX;
	lomo = pliegue(VERTEX);
	vec3 t = normalize(cross(NORMAL, abs(NORMAL.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 b = cross(NORMAL, t);
	const float PASO = 0.12;
	vec3 pt = VERTEX + t * PASO;
	vec3 pb = VERTEX + b * PASO;
	float h = bulto_panza(VERTEX, lomo);
	float ht = bulto_panza(pt, pliegue(pt)) - h;
	float hb = bulto_panza(pb, pliegue(pb)) - h;
	VERTEX += NORMAL * h;
	NORMAL = normalize(NORMAL - (t * ht + b * hb) / PASO);
}

void fragment() {
	// granitos y pocitos chicos, que no hacen falta en la malla
	vec3 grano = ondular(lugar * 2.6) * 0.16 + ondular(lugar * 5.0) * 0.06;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(grano, 0.0)).xyz);
	float mancha = ruido(lugar * 0.55 + vec3(11.0));
	vec3 c = mix(color_oscuro, color, smoothstep(0.16, 0.46, lomo));
	c = mix(c, color_claro, smoothstep(0.62, 0.86, lomo) * (0.35 + 0.55 * mancha));
	// venas finas, moradas, sobre los lomos
	float v = abs(ruido(lugar * 0.75 + vec3(ruido(lugar * 2.2) * 0.5)) - 0.5);
	c = mix(c, vec3(0.36, 0.07, 0.24), (1.0 - smoothstep(0.012, 0.030, v)) * 0.6 * smoothstep(0.3, 0.5, lomo));
	// el surco, con la tinta del juego
	c = mix(c, vec3(0.045, 0.014, 0.032), 1.0 - smoothstep(0.07, 0.17, lomo));
	// el garguero, arriba, queda negro
	float r = length(lugar.xz);
	c = mix(c, vec3(0.030, 0.008, 0.022), (1.0 - smoothstep(0.7, 1.5, r)) * step(4.0, lugar.y));
	// alrededor de la llaga está inflamada
	float cerca = 1.0 - smoothstep(1.3, 3.6, length(lugar - llaga) + (ruido(lugar * 1.4) - 0.5) * 1.6);
	c = mix(c, inflamada, cerca * 0.8);
	ALBEDO = c;
	float canto = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	EMISSION = c * (0.20 + 0.16 * smoothstep(0.5, 0.9, canto)) + inflamada * cerca * 0.10 * (0.5 + 0.5 * sin(TIME * 4.5));
}

void light() {
	if (!LIGHT_IS_DIRECTIONAL) {
		float cara = dot(NORMAL, LIGHT);
		DIFFUSE_LIGHT += (smoothstep(-0.10, 0.06, cara) * 0.45 + smoothstep(0.40, 0.58, cara) * 0.55) * ATTENUATION * LIGHT_COLOR / PI;
		float brillo = dot(NORMAL, normalize(LIGHT + VIEW));
		SPECULAR_LIGHT += smoothstep(0.988, 0.995, brillo) * ATTENUATION * LIGHT_COLOR * 0.15;
	}
}
