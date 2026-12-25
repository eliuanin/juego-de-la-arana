render_mode unshaded, shadows_disabled, CARA;
// Veneno líquido, en dibujo de historieta. La malla son tiritas: en cada vértice, VERTEX.xy es la vuelta
// alrededor de la tirita y VERTEX.z dónde está a lo largo (0 la cabeza, 1 la punta de la cola).
// La tirita se dobla sola por el arco por el que viene volando.
// Con SALPICA cada tirita sale para su lado desde el mismo punto: es el chorro reventando.
// Con TINTA es el borde: lo mismo, más gordo, del revés y negro.
uniform float t = 0.0;             // segundos
uniform float cola = 0.1;          // cuántos segundos de recorrido ocupa la tirita
uniform float radio = 0.3;
uniform vec3 caida = vec3(0.0, -9.0, 0.0);
uniform vec3 velocidad = vec3(0.0, 0.0, 1.0);  // con SALPICA: x cuánto se abre, y cuánto sube
uniform float dura = 0.5;          // con SALPICA: lo que tarda en gastarse
uniform float borde = 0.004;       // con TINTA: el grosor, por cada unidad de distancia a la cámara

const float CABEZA = 0.2;

varying float largo;
varying float vuelta;

float azar(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

float grosor(float s) {
	if (s < CABEZA) {
		float k = 1.0 - s / CABEZA;
		return sqrt(max(1.0 - k * k, 0.0));
	}
	float k = (s - CABEZA) / (1.0 - CABEZA);
#ifdef SALPICA
	return pow(1.0 - k, 1.3);
#else
	// bultos que corren para atrás: es líquido, no una bala
	return pow(1.0 - k, 0.85) * (1.0 + 0.30 * sin(s * 19.0 - t * 34.0) * smoothstep(0.0, 0.3, k));
#endif
}

void vertex() {
	float s = VERTEX.z;
	largo = s;
	vuelta = UV.x;
	vec3 v = velocidad;
	float r = radio;
	float atras = (s - CABEZA) * cola;
#ifdef SALPICA
	float n = UV2.x;
	float g = (n + 0.7 * azar(n)) * 2.39996;
	float abre = velocidad.x * (0.45 + 0.75 * azar(n + 7.0));
	v = vec3(cos(g) * abre, velocidad.y * (0.5 + 0.7 * azar(n + 13.0)), sin(g) * abre);
	float ahora = max(t - max(atras, 0.0), 0.0);
	vec3 p = v * ahora + 0.5 * caida * ahora * ahora;
	vec3 va = v + caida * ahora;
	r *= smoothstep(-0.02, 0.05, t - atras);  // lo que todavía no salió, no se ve cortado
	r *= (0.5 + 0.7 * azar(n + 21.0)) * (1.0 - smoothstep(0.45, 1.0, t / dura));
#else
	vec3 p = -v * atras + 0.5 * caida * atras * atras;
	vec3 va = v - caida * atras;
#endif
	vec3 z = normalize(va + vec3(0.0, 0.0001, 0.0));
	vec3 x = normalize(cross(z, abs(z.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 y = cross(x, z);
	vec3 afuera = x * VERTEX.x + y * VERTEX.y;
#ifndef SALPICA
	// la cola culebrea y la cabeza tiembla
	float suelta = smoothstep(CABEZA, 1.0, s);
	p += (x * sin(s * 9.0 - t * 27.0) + y * cos(s * 7.0 - t * 21.0)) * radio * 0.55 * suelta;
	r *= 1.0 + 0.10 * sin(t * 40.0 + VERTEX.x * 3.0) * (1.0 - suelta);
#endif
	float frente = 1.0 - clamp(s / CABEZA, 0.0, 1.0);
#ifdef SALPICA
	p += z * r * 1.1 * frente;  // la punta redonda de cada gota
#endif
	NORMAL = normalize(afuera * (1.0 - frente * frente) + z * frente + afuera * 0.001);
	VERTEX = p + afuera * r * grosor(s);
#ifdef TINTA
	float lejos = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * borde * lejos * min(1.0, r / max(radio, 0.001) * 3.0);
#endif
}

void fragment() {
#ifdef TINTA
	ALBEDO = vec3(0.028, 0.040, 0.020);
#else
	float luz = dot(normalize(NORMAL), normalize(vec3(-0.36, 0.72, 0.60)));
	vec3 c = mix(vec3(0.10, 0.36, 0.05), vec3(0.36, 0.78, 0.07), step(-0.05, luz));
	// vetas claras que corren por adentro
	float veta = sin(vuelta * 12.566 + largo * 11.0 - t * 30.0) + 0.6 * sin(vuelta * 6.283 - largo * 23.0 + t * 19.0);
	c = mix(c, vec3(0.78, 0.97, 0.22), step(0.75, veta) * step(-0.3, luz));
	c = mix(c, vec3(1.0, 1.0, 0.80), step(0.90, luz) * step(largo, 0.5));
	ALBEDO = c;
#endif
}
