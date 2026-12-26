shader_type spatial;
render_mode cull_disabled;
// La onda redonda: un aro de agua que se abre por el piso. La malla trae el perfil y acá se lleva a su tamaño.
// UV: el perfil. UV2: el recorrido (0 en el pie de atrás, 1 en el de adelante) y la vuelta.
#include "res://jefes/sapo/onda_sombra.gdshaderinc"
#include "res://jefes/sapo/onda_forma.gdshaderinc"
#include "res://trofeos/agua.gdshaderinc"
varying vec3 lugar;
varying float espuma;

void vertex() {
	float a = UV2.y;
	VERTEX = en_onda(UV, a);
	vec3 al_lado = en_onda(UV, a + 0.01) - VERTEX;
	vec3 sube = normalize(vec3(cos(a) * NORMAL.x, NORMAL.y, sin(a) * NORMAL.x));
	vec3 t = normalize(al_lado);
	NORMAL = normalize(sube - t * dot(sube, t));
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (tapada(lugar) || afuera(lugar)) {
		discard;
	}
	float h = UV.y;
	vec3 afuera_ = vec3(cos(UV2.y), 0.0, sin(UV2.y));
	vec3 p = lugar * 1.5 - afuera_ * TIME * 6.0 + vec3(0.0, -TIME * 5.0, 0.0);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(ondular(p), 0.0)).xyz * 0.36);
	float canto = 1.0 - abs(dot(NORMAL, VIEW));
	vec3 c = cuerpo_agua(h, canto);
	bool panza = UV2.x > 0.70;
	float mancha = ruido(lugar * vec3(2.4, 1.0, 2.4) - afuera_ * TIME * 5.0) * 0.6 + ruido(lugar * 5.5) * 0.25;
	espuma = smoothstep(0.88, 0.94, mancha + h * (panza ? 0.30 : 0.52));
	espuma = max(espuma, smoothstep(0.20, 0.02, h) * step(0.42, mancha));   // la orilla
	ALBEDO = mix(c, vec3(1.0, 0.975, 0.92), espuma);
	EMISSION = c * (0.06 + 0.16 * h * h) * (1.0 - espuma);
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float s = smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += (smoothstep(-0.05, 0.10, cara) * 0.42 + smoothstep(0.35, 0.60, cara) * 0.33) * s * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += smoothstep(0.945, 0.965, dot(NORMAL, normalize(LIGHT + VIEW))) * s * LIGHT_COLOR * 0.32 * (1.0 - espuma);
}
