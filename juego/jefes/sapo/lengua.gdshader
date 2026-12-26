shader_type spatial;
// Carne húmeda con relieve: pliegues que cruzan de lado a lado, botones que sobresalen y bordes gordos. Recibe la luz en
// escalones, como el resto del juego, y la baba le deja reflejos duros que corren al moverse.
#include "res://jefes/sapo/lengua.gdshaderinc"
uniform vec3 carne : source_color = vec3(0.80, 0.22, 0.31);
uniform vec3 clara : source_color = vec3(0.92, 0.40, 0.37);
uniform vec3 honda : source_color = vec3(0.40, 0.07, 0.19);
uniform vec3 boton : source_color = vec3(0.97, 0.60, 0.47);
uniform vec3 baba : source_color = vec3(1.0, 0.96, 0.90);
varying float arriba;
varying float metros;

void vertex() {
	arriba = NORMAL.y;
	metros = largo > 0.0 ? UV.y * largo : UV.y * 3.3;
	VERTEX = estirar(VERTEX);
}

// A qué distancia está del botón más cercano, en radios (1 = el borde).
float al_boton(float x, float m) {
	vec2 q = vec2(x < 0.0 ? -1.0 : 1.0, 0.0);
	q.y = m * 1.55 + 0.35 * q.x;
	float cual = floor(q.y) + 20.0 * q.x;
	vec2 p = vec2((abs(x) - 0.48 - 0.09 * sin(cual * 2.3)) * 0.95, (fract(q.y) - 0.5 - 0.12 * sin(cual * 3.7)) / 1.55);
	return length(p) / (0.115 + 0.035 * sin(cual * 5.3));
}

// Lo que sobresale la carne en ese lugar: pliegues redondos con el surco angosto, el canal del medio, y los botones.
float relieve(float x, float m) {
	float lado = abs(x);
	float f = fract(m * 0.95 + lado * lado * 0.55);
	float pliegue = pow(max(sin(f * 3.14159265), 0.0), 0.55) * (1.0 - 0.80 * smoothstep(0.35, 0.95, lado));
	float b = al_boton(x, m);
	return 0.15 * pliegue - 0.10 * exp(-x * x * 40.0) + 0.085 * sqrt(max(1.0 - b * b, 0.0));
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float lado = abs(x);
	float hay = smoothstep(0.0, 0.3, arriba);
	// para qué lado de la pantalla quedan el ancho y el largo de la lengua
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec2 ux = dFdx(vec2(x, metros));
	vec2 uy = dFdy(vec2(x, metros));
	float gira = ux.x * uy.y - ux.y * uy.x < 0.0 ? -1.0 : 1.0;
	vec3 ancho = normalize((dx * uy.y - dy * ux.y) * gira + vec3(1e-6));
	vec3 largo_ = normalize((dy * ux.x - dx * uy.x) * gira + vec3(1e-6));
	float h = relieve(x, metros);
	vec2 sube = vec2(relieve(x + 0.03, metros) - h, relieve(x, metros + 0.03) - h) / 0.03;
	NORMAL = normalize(NORMAL - (ancho * sube.x + largo_ * sube.y) * hay * 0.9);

	float f = fract(metros * 0.95 + lado * lado * 0.55);
	float surco = (1.0 - smoothstep(0.03, 0.17, min(f, 1.0 - f))) * (1.0 - smoothstep(0.45, 0.85, lado));
	vec3 c = mix(carne, honda, surco * 0.85);
	c = mix(c, clara, smoothstep(0.70, 0.84, lado + 0.04 * sin(metros * 5.0)));
	float b = al_boton(x, metros);
	c = mix(c, honda, hay * 0.7 * (1.0 - smoothstep(1.0, 1.35, b)));
	c = mix(c, boton, hay * (1.0 - smoothstep(0.88, 1.0, b)));
	c = mix(c, honda, (1.0 - smoothstep(-0.35, -0.05, arriba)) * (1.0 - smoothstep(0.75, 0.95, lado)));
	ALBEDO = c;
	// el canto deja pasar un poco de luz: es carne, no plástico
	EMISSION = carne * 0.20 * smoothstep(0.45, 0.95, 1.0 - abs(dot(NORMAL, VIEW)));
}

void light() {
	float cara = dot(NORMAL, LIGHT);
	float sombra = smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += (smoothstep(-0.10, 0.02, cara) * 0.55 + smoothstep(0.42, 0.56, cara) * 0.50) * sombra * LIGHT_COLOR / PI;
	float brillo = dot(NORMAL, normalize(LIGHT + VIEW));
	SPECULAR_LIGHT += baba * smoothstep(0.955, 0.970, brillo) * sombra * LIGHT_COLOR * 0.30;
}
