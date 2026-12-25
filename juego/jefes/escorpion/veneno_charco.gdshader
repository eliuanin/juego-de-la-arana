shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// El charco que deja el veneno: se abre de golpe, burbujea y se seca.
uniform float t = 0.0;
uniform float dura = 1.8;
uniform float semilla = 0.0;

float azar(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float g = atan(p.y, p.x);
	float lejos = length(p);
	float orilla = 0.70 + 0.12 * sin(g * 3.0 + semilla) + 0.09 * sin(g * 5.0 - semilla * 2.0) + 0.07 * sin(g * 8.0 + semilla * 3.0);
	float abre = 1.0 - pow(1.0 - clamp(t / 0.16, 0.0, 1.0), 3.0);
	orilla *= abre * (1.0 - smoothstep(0.55, 1.0, t / dura));
	if (lejos > orilla) {
		discard;
	}
	vec3 tinta = vec3(0.028, 0.040, 0.020);
	vec3 c = mix(vec3(0.36, 0.78, 0.07), vec3(0.16, 0.46, 0.05), step(orilla - 0.20, lejos));
	for (int i = 0; i < 7; i++) {
		float n = float(i) + semilla;
		float ciclo = t * 1.7 + azar(n);
		float k = fract(ciclo);
		float a = azar(n + floor(ciclo) * 3.0) * 6.283;
		vec2 donde = vec2(cos(a), sin(a)) * 0.48 * azar(n + floor(ciclo) * 5.0 + 9.0);
		float d = length(p - donde);
		float r = 0.17 * k * (0.5 + 0.5 * azar(n + 4.0));
		if (d < r) {  // crece y, cuando está por reventar, queda el aro solo
			c = d > r - 0.03 ? tinta : (k < 0.8 ? vec3(0.78, 0.97, 0.22) : c);
			if (k < 0.8 && length(p - donde - vec2(-0.3, -0.3) * r) < r * 0.25) {
				c = vec3(1.0, 1.0, 0.80);
			}
		}
	}
	ALBEDO = lejos > orilla - 0.055 ? tinta : c;
}
