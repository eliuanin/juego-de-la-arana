shader_type spatial;
render_mode ambient_light_disabled, shadows_disabled;
// El charco de ácido: líquido espeso que brilla solo, con ondas y reflejos, y espuma donde toca la carne.
#include "res://jefes/sapo/panza.gdshaderinc"
uniform vec3 acido_hondo : source_color = vec3(0.13, 0.27, 0.03);
uniform vec3 acido_medio : source_color = vec3(0.33, 0.56, 0.06);
uniform vec3 acido_claro : source_color = vec3(0.68, 0.86, 0.18);
uniform vec3 crema : source_color = vec3(0.95, 0.97, 0.66);
varying vec3 lugar;

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	float r = length(lugar.xz);
	float a = atan(lugar.z, lugar.x);
	// se mete entre los pliegues del piso
	float orilla = 5.3 + sin(a * 3.0 + TIME * 0.5) * 0.25 + (0.5 - smoothstep(0.1, 0.9, pliegue(vec3(lugar.x, 0.0, lugar.z)))) * 0.75;
	float falta = orilla - r;
	if (falta < 0.0) {
		discard;
	}
	vec3 p = vec3(lugar.x, TIME * 0.55, lugar.z);
	vec3 inclina = ondular(p * 0.9) * 0.22 + ondular(p * vec3(2.4, 1.6, 2.4)) * 0.10;
	inclina.y = 0.0;
	vec3 n = normalize(vec3(0.0, 1.0, 0.0) + inclina);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float vuelta = ruido(vec3(lugar.x * 0.55, TIME * 0.22, lugar.z * 0.55));
	vec3 c = mix(acido_hondo, acido_medio, smoothstep(0.0, 1.0, 0.25 + vuelta - 0.25 * smoothstep(0.0, 4.0, falta)));
	c = mix(c, acido_claro, smoothstep(0.10, 0.20, n.x * 0.7 + n.z * 0.7) * 0.75);
	c = mix(c, acido_claro, (1.0 - smoothstep(0.15, 0.9, falta)) * 0.55);
	// espuma en la orilla y en islas que giran despacio
	float g = ruido(vec3(lugar.x * 3.0, TIME * 0.5, lugar.z * 3.0));
	float espuma = 1.0 - smoothstep(0.10, 0.17, falta + (g - 0.5) * 0.28);
	float isla = ruido(vec3(lugar.x * 0.8 + TIME * 0.10, 4.0, lugar.z * 0.8 - TIME * 0.07));
	espuma = max(espuma, smoothstep(0.70, 0.74, isla * 0.8 + g * 0.30) * 0.85);
	ALBEDO = mix(c, crema, espuma);
	EMISSION = ALBEDO * mix(0.55, 0.35, espuma);
	SPECULAR = 1.0 - espuma;
}

void light() {
	if (!LIGHT_IS_DIRECTIONAL) {
		float cara = dot(NORMAL, LIGHT);
		DIFFUSE_LIGHT += (0.35 + smoothstep(0.55, 0.75, cara) * 0.20) * ATTENUATION * LIGHT_COLOR / PI;
		float brillo = dot(NORMAL, normalize(LIGHT + VIEW));
		SPECULAR_LIGHT += smoothstep(0.988, 0.994, brillo) * ATTENUATION * LIGHT_COLOR * 0.25;
	}
}
