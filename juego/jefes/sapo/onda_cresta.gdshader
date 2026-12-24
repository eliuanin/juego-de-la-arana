shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// La cresta de la onda en el piso. La malla es un aro de radio 1: acá se lleva a su tamaño.
// UV.x: de adentro (0) a afuera (1). UV.y: altura.
#include "res://jefes/sapo/onda_sombra.gdshaderinc"
uniform float radio = 1.0;
uniform float ancho = 1.3;
uniform float alto = 0.75;
uniform vec3 color : source_color = vec3(0.35, 0.72, 0.74);
uniform vec3 minimo = vec3(-100.0);
uniform vec3 maximo = vec3(100.0);
varying vec3 lugar;

void vertex() {
	vec2 dir = normalize(VERTEX.xz);
	float picos = 0.85 + 0.15 * sin(atan(dir.y, dir.x) * 34.0);
	VERTEX = vec3(dir.x * (radio + (UV.x - 0.5) * ancho), UV.y * alto * picos, dir.y * (radio + (UV.x - 0.5) * ancho));
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (tapada(lugar)) {
		discard;
	}
	if (any(lessThan(lugar, minimo)) || any(greaterThan(lugar, maximo))) {
		discard;
	}
	// tinta abajo, color en el medio y espuma arriba
	vec3 c = mix(vec3(0.028, 0.017, 0.030), color, step(0.16, UV.y));
	c = mix(c, vec3(0.028, 0.017, 0.030), step(0.70, UV.y));
	ALBEDO = mix(c, vec3(1.0, 0.96, 0.86), step(0.78, UV.y));
}
