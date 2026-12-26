shader_type spatial;
render_mode ambient_light_disabled;
// La llaga: una ampolla llena de pus, tirante y brillosa, con venas. Con cada corte ("herida", de 0 a 1) se le abren más tajos.
#include "res://trofeos/agua.gdshaderinc"
uniform vec3 pie : source_color = vec3(0.72, 0.16, 0.13);
uniform vec3 cuerpo : source_color = vec3(0.98, 0.50, 0.11);
uniform vec3 punta : source_color = vec3(1.0, 0.86, 0.38);
uniform float herida : hint_range(0.0, 1.0) = 0.0;
uniform float golpe : hint_range(0.0, 1.0) = 0.0;
varying vec3 sitio;

void vertex() {
	sitio = VERTEX;
}

void fragment() {
	// mira hacia el medio de la panza (-Z): ahí está lo más maduro
	vec3 d = normalize(sitio);
	float maduro = dot(d, normalize(vec3(0.0, 0.25, -1.0))) + (ruido(sitio * 1.8) - 0.5) * 0.35;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(ondular(sitio * 2.2) * 0.10, 0.0)).xyz);
	vec3 c = mix(pie, cuerpo, smoothstep(-0.45, 0.25, maduro));
	c = mix(c, punta, smoothstep(0.50, 0.95, maduro));
	float v = abs(ruido(sitio * 1.7) - 0.5) + abs(ruido(sitio * 4.0) - 0.5) * 0.35;
	c = mix(c, vec3(0.50, 0.06, 0.10), (1.0 - smoothstep(0.025, 0.055, v)) * 0.85 * (1.0 - smoothstep(0.75, 0.95, maduro)));
	float late = 0.5 + 0.5 * sin(TIME * 9.0);
	vec3 luz = c * (0.38 + 0.18 * late * smoothstep(0.0, 0.8, maduro));
	// los tajos: tres, cruzados; se abren de a uno
	for (int i = 0; i < 3; i++) {
		float abre = clamp(herida * 3.4 - float(i), 0.0, 1.0);
		if (abre > 0.0) {
			float giro = 0.6 + float(i) * 2.2;
			vec2 q = mat2(vec2(cos(giro), sin(giro)), vec2(-sin(giro), cos(giro))) * (sitio.xy - vec2(0.15 * float(i) - 0.15, 0.12));
			float ancho = 0.17 * abre * (1.0 - pow(min(abs(q.x) / (1.05 * abre), 1.0), 2.0));
			float tajo = abs(q.y + 0.10 * sin(q.x * 3.0)) - ancho;
			float frente = step(sitio.z, 0.0);
			c = mix(c, vec3(0.32, 0.02, 0.06), frente * (1.0 - smoothstep(0.045, 0.065, tajo)));
			luz = mix(luz, vec3(1.0, 0.93, 0.55), frente * (1.0 - smoothstep(-0.03, 0.0, tajo)));
		}
	}
	ALBEDO = c;
	EMISSION = mix(luz, vec3(1.0, 0.95, 0.80), golpe * 0.55);
}

void light() {
	if (!LIGHT_IS_DIRECTIONAL) {
		float cara = dot(NORMAL, LIGHT);
		DIFFUSE_LIGHT += (smoothstep(-0.10, 0.05, cara) * 0.40 + smoothstep(0.40, 0.55, cara) * 0.35) * ATTENUATION * LIGHT_COLOR / PI;
		float brillo = dot(NORMAL, normalize(LIGHT + VIEW));
		SPECULAR_LIGHT += smoothstep(0.955, 0.970, brillo) * ATTENUATION * LIGHT_COLOR * 0.40;
	}
}
