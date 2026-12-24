shader_type spatial;
// La mesa donde apoya la pecera de la mantis: tablas anchas a oscuras, con la sombra de la pecera pintada, así se ve
// apoyada y no cortada. Tonos planos, como comic_mundo.gdshader.
uniform sampler2D tabla : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(0.60, 0.50, 0.52);
uniform vec3 color_tinta : source_color = vec3(0.06, 0.05, 0.07);
uniform float ancho = 7.0;
// Medio lado de lo que apoya (el marco), y hacia dónde cae su sombra.
uniform vec2 apoyo = vec2(25.6, 20.6);
uniform vec2 cae = vec2(1.6, 1.4);
varying vec3 lugar;
varying vec3 normal_mundo;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float azar(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float corte(float v, float ancho_corte) {
	return smoothstep(-ancho_corte, ancho_corte, v);
}

float caja(vec2 p, vec2 medio) {
	vec2 d = abs(p) - medio;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	bool arriba = normal_mundo.y > 0.5;
	// en los cantos la veta corre a lo largo
	vec2 p = arriba ? lugar.xz : vec2(abs(normal_mundo.x) > 0.5 ? lugar.z : lugar.x, lugar.y);
	float px = max(length(dFdx(p)), length(dFdy(p)));
	float fino = 0.02 + px * 0.6;
	float cual = arriba ? floor(p.y / ancho) : 40.0;
	vec3 c = texture(tabla, vec2(p.x / 30.0 + azar(cual) * 3.0, p.y / 15.0 + azar(cual + 7.0))).rgb;
	c *= color * (0.86 + 0.24 * azar(cual + 3.0));
	if (arriba) {
		float junta = (0.5 - abs(fract(p.y / ancho) - 0.5)) * ancho;
		c = mix(c, color_tinta, corte(0.09 - junta, fino));
		// la sombra de la pecera, en dos escalones, y más cerrada justo al pie
		float onda = sin(p.x * 0.7) * 0.12 + sin(p.y * 0.9 + 1.0) * 0.12;
		c *= mix(1.0, 0.74, corte(2.2 - caja(p - cae, apoyo) + onda, fino));
		c *= mix(1.0, 0.62, corte(0.7 - caja(p - cae * 0.4, apoyo) + onda, fino));
	} else {
		c *= 0.7;
	}
	ALBEDO = c;
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float luz = (step(0.0, cara) + step(0.32, cara)) * 0.5;
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
