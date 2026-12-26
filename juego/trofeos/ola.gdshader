shader_type spatial;
render_mode cull_disabled;
// El agua de la ola y de la corona. UV.x: a lo ancho. UV.y: del pie de atrás (0), por el lomo, hasta la punta del rulo
// (LABIO), y por la panza al pie.
#include "res://trofeos/agua.gdshaderinc"
const float LABIO = 0.538;
varying vec3 sitio;
varying float espuma;

void vertex() {
	sitio = VERTEX;
}

void fragment() {
	bool panza = UV.y > LABIO;
	float sube = panza ? (1.0 - UV.y) / (1.0 - LABIO) : UV.y / LABIO;
	// la superficie corre hacia la cresta
	vec3 p = vec3(sitio.x * 2.6, sube * 3.4 - TIME * 5.0, sitio.z * 2.6);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(ondular(p), 0.0)).xyz * 0.34);
	float canto = 1.0 - abs(dot(NORMAL, VIEW));
	vec3 c = cuerpo_agua(sube, canto);
	// burbujas que quedan atrás de la cresta, en manchas
	espuma = smoothstep(0.60, 0.66, ruido(p * vec3(1.5, 0.8, 1.5)) * 0.62 + sube * 0.30);
	ALBEDO = mix(c, vec3(1.0, 0.98, 0.93), espuma);
	EMISSION = c * (0.06 + 0.16 * sube * sube) * (1.0 - espuma);
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float sombra = smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += (smoothstep(-0.05, 0.10, cara) * 0.42 + smoothstep(0.35, 0.60, cara) * 0.33) * sombra * LIGHT_COLOR / PI;
	float brillo = dot(NORMAL, normalize(LIGHT + VIEW));
	SPECULAR_LIGHT += smoothstep(0.945, 0.965, brillo) * sombra * LIGHT_COLOR * 0.32 * (1.0 - espuma);
}
