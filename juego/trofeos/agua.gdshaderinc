// El agua con cuerpo: recibe la luz como el resto del mundo (en escalones), con reflejos duros, el canto que deja pasar luz y
// ondas chicas que se mueven. La usan la ola, la corona y la onda redonda del sapo.
uniform vec3 hondo : source_color = vec3(0.045, 0.150, 0.290);
uniform vec3 medio : source_color = vec3(0.070, 0.330, 0.480);
uniform vec3 claro : source_color = vec3(0.150, 0.600, 0.660);
uniform vec3 veta : source_color = vec3(0.660, 0.900, 0.870);

// Alturas sueltas, para mover la superficie y desparejar la espuma.
float azar3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(azar3(i), azar3(i + vec3(1, 0, 0)), f.x), mix(azar3(i + vec3(0, 1, 0)), azar3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(azar3(i + vec3(0, 0, 1)), azar3(i + vec3(1, 0, 1)), f.x), mix(azar3(i + vec3(0, 1, 1)), azar3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Hacia dónde se inclina la superficie en ese lugar (p: coordenadas del dibujo, ya en metros y corridas en el tiempo).
vec3 ondular(vec3 p) {
	float c = ruido(p);
	return vec3(ruido(p + vec3(0.12, 0, 0)) - c, ruido(p + vec3(0, 0.12, 0)) - c, ruido(p + vec3(0, 0, 0.12)) - c) * 8.0;
}

// El color del agua según cuánto sube (0 en el pie, 1 en la cresta): más arriba es más fina y más clara.
vec3 cuerpo_agua(float sube, float canto) {
	vec3 c = mix(hondo, medio, smoothstep(0.05, 0.50, sube));
	c = mix(c, claro, smoothstep(0.45, 1.0, sube));
	return mix(c, claro, 0.45 * smoothstep(0.35, 0.85, canto));
}
