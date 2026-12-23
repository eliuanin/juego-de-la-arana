shader_type spatial;
render_mode cull_disabled;
// Pintura plana para escenarios: luz, media luz y sombra con corte duro, como comic.gdshader.
// Con "facetas" cada cara tiene un solo tono (piedra tallada). Con "por_ejes" la pintura se proyecta
// desde el costado y desde arriba, sin coordenadas de textura.
uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D pintura_arriba : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 color : source_color = vec3(1.0);
uniform bool facetas = false;
uniform bool por_ejes = false;
uniform float escala = 0.16;
varying vec3 lugar;
varying vec3 normal_mundo;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	if (facetas) {
		vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = n * sign(dot(n, VIEW) + 1e-6);
	}
	vec3 c = texture(pintura, UV).rgb;
	if (por_ejes) {
		vec3 a = abs(normal_mundo);
		vec2 lado = vec2(a.x > a.z ? lugar.z : lugar.x, -lugar.y) * escala;
		// se leen las tres antes de elegir, para no perder el suavizado en los bordes
		vec3 costado = textureGrad(pintura, lado, vec2(length(dFdx(lugar)) * escala, 0.0), vec2(0.0, length(dFdy(lugar)) * escala)).rgb;
		vec3 arriba = texture(pintura_arriba, lugar.xz * escala).rgb;
		c = normal_mundo.y > 0.72 ? arriba : costado;
	}
	ALBEDO = c * color;
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float luz = (step(0.0, cara) + step(0.32, cara)) * 0.5 * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
