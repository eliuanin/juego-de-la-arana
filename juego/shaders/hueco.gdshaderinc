// Abre un hueco redondo en lo que quede entre la cámara y la araña.
uniform vec4 hueco = vec4(0.0); // xyz: a quién no tapar, w: radio (0 = apagado)

bool tapa(vec3 vista, mat4 camara, vec2 pixel) {
	if (hueco.w <= 0.0) {
		return false;
	}
	vec3 p = (camara * vec4(vista, 1.0)).xyz - camara[3].xyz;
	vec3 a = hueco.xyz - camara[3].xyz;
	float t = dot(p, a) / dot(a, a);
	float lejos = length(p - a * t) / (hueco.w * max(t, 0.15));
	float trama = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return t < 0.9 && lejos < 0.8 + 0.3 * trama;
}
