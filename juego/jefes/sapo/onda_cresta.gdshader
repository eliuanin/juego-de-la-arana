shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// La cresta de la onda en el piso. La malla es un aro de radio 1: acá se lleva a su tamaño.
// UV.x: de adentro (0) a afuera (1). UV.y: altura.
#include "res://jefes/sapo/onda_sombra.gdshaderinc"
uniform float radio = 1.0;
uniform float ancho = 1.3;
uniform float alto = 0.75;
uniform vec3 color : source_color = vec3(0.91, 0.52, 0.14);
uniform vec3 hondo : source_color = vec3(0.60, 0.19, 0.06);
uniform vec3 medio : source_color = vec3(0.86, 0.40, 0.09);
uniform vec3 veta : source_color = vec3(1.0, 0.88, 0.58);
const vec3 TINTA = vec3(0.028, 0.017, 0.030);
const vec3 ESPUMA = vec3(1.0, 0.965, 0.870);
uniform vec3 minimo = vec3(-100.0);
uniform vec3 maximo = vec3(100.0);
varying vec3 lugar;

varying float giro;

// Cuántos dibujos entran en la vuelta: al abrirse se duplican, así no se estiran.
float vueltas(float medida) {
	return floor(6.28318530718 * 4.0 / medida) * exp2(floor(log2(max(radio, 4.0) / 4.0)));
}

void vertex() {
	vec2 dir = normalize(VERTEX.xz);
	giro = atan(dir.y, dir.x) / 6.28318530718 + 0.5;
	float picos = 0.90 + 0.10 * sin(giro * 6.28318530718 * 34.0 + TIME * 9.0);
	float r = radio + (UV.x - 0.5) * ancho;
	VERTEX = vec3(dir.x * r, UV.y * alto * picos, dir.y * r);
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (tapada(lugar)) {
		discard;
	}
	if (any(lessThan(lugar, minimo)) || any(greaterThan(lugar, maximo))) {
		discard;
	}
	// como ola.gdshader: honda abajo, clara arriba, vetas que suben y la espuma con lenguas que chorrean
	float h = UV.y;
	bool panza = UV2.x > 0.56;
	vec3 c = mix(hondo, medio, step(0.28, h));
	c = mix(c, color, step(panza ? 0.75 : 0.55, h));
	float x = giro * vueltas(0.75);
	float d = abs(fract(x) - 0.5);
	float fina = 0.13 * smoothstep(-0.5, 0.5, sin(h * 6.0 - TIME * 13.0 + floor(x) * 2.4)) * smoothstep(0.02, 0.3, h);
	c = mix(c, TINTA, step(d, fina + 0.05) * step(0.02, fina));
	c = mix(c, veta, step(d, fina));
	float e = giro * vueltas(1.25);
	float lengua = pow(abs(sin(e * 3.14159265)), 0.6) * (0.65 + 0.35 * sin(floor(e) * 2.7 + 1.0));
	float hasta_donde = panza ? 0.86 - 0.22 * lengua : 0.90 - 0.42 * lengua;
	c = mix(c, TINTA, step(hasta_donde - 0.07, h));
	c = mix(c, ESPUMA, step(hasta_donde, h));
	ALBEDO = mix(TINTA, c, step(0.07, h));
}
