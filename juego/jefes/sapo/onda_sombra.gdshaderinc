// Si lo que hay entre el sapo y ese lugar tapa la onda. El mapa lo arma onda_redonda.gd (_mirar_alrededor):
// columnas alrededor, filas hacia arriba, y en cada una la distancia en dos bytes, como parte de "hasta".
uniform vec3 centro;
uniform float hasta = 100.0;
uniform sampler2D sombra : filter_nearest, repeat_disable;

bool tapada(vec3 lugar) {
	vec3 d = lugar - centro;
	float lejos = length(d);
	if (lejos < 0.01) {
		return false;
	}
	vec3 dir = d / lejos;
	ivec2 medida = textureSize(sombra, 0);
	float giro = fract(atan(dir.z, dir.x) / 6.28318530718);
	int columna = min(int(giro * float(medida.x)), medida.x - 1);
	int fila = clamp(int(dir.y * float(medida.y)), 0, medida.y - 1);
	vec2 b = texelFetch(sombra, ivec2(columna, fila), 0).rg;
	float parte = (floor(b.r * 255.0 + 0.5) * 256.0 + floor(b.g * 255.0 + 0.5)) / 65535.0;
	return parte < 0.9999 && lejos > parte * hasta + 0.15;
}
