shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;
// Cuerpo de las hoces fantasma: violeta translúcido, en tonos planos, con fuego que corre de la espalda a la punta.
// COLOR.r = largo, COLOR.g = 1 en las llamas sueltas, COLOR.b = cercanía al filo.
uniform vec3 hondo : source_color = vec3(0.20, 0.05, 0.42);
uniform vec3 medio : source_color = vec3(0.541, 0.247, 0.988);
uniform vec3 claro : source_color = vec3(0.847, 0.706, 1.0);
uniform float opaco = 0.72;
uniform float tiempo = -1.0; // >= 0: lo fija quien hace la captura
varying vec3 lugar;

float azar(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(azar(i), azar(i + vec3(1, 0, 0)), f.x), mix(azar(i + vec3(0, 1, 0)), azar(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(azar(i + vec3(0, 0, 1)), azar(i + vec3(1, 0, 1)), f.x), mix(azar(i + vec3(0, 1, 1)), azar(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lugar = VERTEX;
	float t = tiempo >= 0.0 ? tiempo : TIME;
	VERTEX += NORMAL * 0.05 * COLOR.g * sin(t * 7.0 + VERTEX.y * 6.0 + VERTEX.z * 4.0);
}

void fragment() {
	float t = tiempo >= 0.0 ? tiempo : TIME;
	vec3 q = lugar * vec3(1.6, 1.1, 1.1) - vec3(0.0, t * 1.4, -t * 0.6);
	float n = 0.62 * ruido(q * 1.5) + 0.38 * ruido(q * 3.7);
	float borde = 1.0 - abs(dot(NORMAL, VIEW));
	float luz = n * 0.62 + borde * 0.42 + COLOR.b * 0.24;
	vec3 c = mix(hondo, medio, smoothstep(0.44, 0.47, luz));
	c = mix(c, claro, smoothstep(0.80, 0.83, luz));
	ALBEDO = c;
	float a = opaco + 0.28 * smoothstep(0.80, 0.83, luz);
	a *= mix(1.0, 0.62, COLOR.g);
	a *= smoothstep(0.0, 0.035, COLOR.r); // nace de a poco en la espalda
	ALPHA = clamp(a, 0.0, 1.0);
}
