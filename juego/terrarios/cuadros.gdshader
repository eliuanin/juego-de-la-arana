shader_type spatial;
// Piso de prueba: cuadros de dos tonos, para medir distancias a ojo. Misma luz plana que comic.gdshader.
uniform vec3 color_a : source_color = vec3(1.0);
uniform vec3 color_b : source_color = vec3(0.8);
uniform float lado = 2.0;
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 c = floor(lugar.xz / lado);
	ALBEDO = mix(color_a, color_b, mod(c.x + c.y, 2.0));
}

void light() {
	float luz = step(0.0, dot(NORMAL, LIGHT)) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
