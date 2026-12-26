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
// La altura del piso donde se apoya, para ensuciar de sombra lo que tiene pegado.
uniform float suelo = 0.0;
// Luces chicas pintadas: x, y, z y alcance (0 = apagada). Las pone EstiloMundo.poner_focos().
uniform vec4 focos[4];
uniform vec3 color_foco : source_color = vec3(1.0, 0.56, 0.22);
// Lo que rebota de la arena: tiñe de cálido lo que mira para abajo.
uniform vec3 color_rebote : source_color = vec3(0.60, 0.42, 0.30);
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
	c *= color;
	// pegado al piso se ensucia de sombra, así cada cosa apoya
	c *= mix(vec3(0.60, 0.56, 0.70), vec3(1.0), max(smoothstep(-0.1, 1.1, lugar.y - suelo), step(0.72, normal_mundo.y)));
	ALBEDO = c;
	vec3 n_mundo = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	EMISSION = c * color_rebote * 0.32 * clamp(0.35 - n_mundo.y, 0.0, 1.0) * (1.0 - smoothstep(1.0, 11.0, lugar.y));
	for (int i = 0; i < 4; i++) {
		vec3 d = focos[i].xyz - lugar;
		float cerca = 1.0 - length(d) / max(focos[i].w, 0.001);
		if (focos[i].w > 0.0 && cerca > 0.0) {
			float cara = dot(n_mundo, normalize(d));
			EMISSION += c * color_foco * (step(0.0, cara) * 0.35 + step(0.4, cara) * 0.45) * (step(0.0, cerca) * 0.35 + step(0.35, cerca) * 0.65);
		}
	}
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float luz = (step(0.0, cara) + step(0.32, cara)) * 0.5 * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
	// filo de luna: el contorno del lado de la luz se enciende
	float filo = step(0.70, 1.0 - max(dot(NORMAL, VIEW), 0.0)) * step(0.12, cara) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += filo * (facetas ? 0.25 : 0.7) * LIGHT_COLOR / PI;
}
