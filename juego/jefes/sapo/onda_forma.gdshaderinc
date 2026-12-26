// La forma de la cresta de la onda redonda, igual para el agua y para la espuma que lleva encima.
uniform float radio = 1.0;
uniform float ancho = 1.3;
uniform float alto = 0.75;
uniform vec3 minimo = vec3(-100.0);
uniform vec3 maximo = vec3(100.0);

// Cuánto sube en esa parte de la vuelta: despareja, con lomos que se corren.
float picos(float a) {
	float p = 0.50 * sin(a * 9.0 + TIME * 2.6) + 0.30 * sin(a * 23.0 - TIME * 4.1 + 1.0) + 0.20 * sin(a * 41.0 + TIME * 6.0);
	return 0.90 + 0.17 * p;
}

// El punto de la ola: q es el perfil (x hacia afuera en anchos, y de 0 a 1) y a, la vuelta. Donde sube más, el rulo se adelanta.
vec3 en_onda(vec2 q, float a) {
	float h = picos(a);
	float r = radio + (q.x - 0.5 + (h - 0.9) * 0.9 * q.y) * ancho;
	return vec3(cos(a) * r, q.y * alto * h, sin(a) * r);
}

bool afuera(vec3 lugar) {
	return any(lessThan(lugar, minimo)) || any(greaterThan(lugar, maximo));
}
