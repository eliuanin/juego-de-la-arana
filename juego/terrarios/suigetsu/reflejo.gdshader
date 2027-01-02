shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
#include "res://terrarios/suigetsu/ruido.gdshaderinc"
// El reflejo del pez en el vidrio: su figura, con luz de luna alrededor para que el negro también se vea de noche.
// Con el pez abajo del agua tiembla y se corta en fajas; afuera queda quieto, como en un espejo.
uniform sampler2D foto : source_color, filter_linear, repeat_disable;
uniform float fuerza = 1.0;
uniform float hundido = 1.0;
uniform vec3 halo : source_color = vec3(0.56, 0.78, 1.0);
uniform vec3 caja_desde = vec3(-34.0, 0.0, -27.0);
uniform vec3 caja_hasta = vec3(34.0, 22.0, 27.0);
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (any(lessThan(lugar, caja_desde - 0.5)) || any(greaterThan(lugar, caja_hasta + 0.5)) || lugar.y < 0.1) {
		discard;
	}
	vec2 u = vec2(1.0 - UV.x, UV.y);
	u.x += hundido * (suave(vec2(3.0, lugar.y * 1.1 - TIME * 1.4)) - 0.5) * 0.022;
	u.x += hundido * sin(lugar.y * 2.3 + TIME * 2.2) * 0.003;
	vec4 pez = texture(foto, u);
	float cerca = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 d = vec2(cos(float(i) * 0.785), sin(float(i) * 0.785));
		cerca += texture(foto, u + d * 0.018).a * 0.085 + texture(foto, u + d * 0.045).a * 0.040;
	}
	float faja = mix(1.0, step(0.05, abs(fract(lugar.y * 0.38 - TIME * 0.12) - 0.5)), hundido * 0.45);
	// con transparencia la foto viene oscurecida en los bordes
	vec3 c = pez.a > 0.01 ? pez.rgb / max(pez.a, 0.3) : halo;
	c = mix(c, halo, 0.12 + 0.13 * hundido);
	ALBEDO = mix(halo, c, pez.a);
	ALPHA = fuerza * faja * max(pez.a * 0.82, min(cerca, 1.0) * 0.62);
}
