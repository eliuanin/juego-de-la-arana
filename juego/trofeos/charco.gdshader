shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;
// El agua que queda en el piso: el charco que tiembla debajo del tambor (con anillos que salen del centro) y el rastro que deja
// la ola ("rastro"). Se acerca apenas a la cámara, sin moverse en pantalla, para que las lomitas no lo tapen.
#include "res://trofeos/agua.gdshaderinc"
uniform bool rastro = false;
instance uniform float alfa : hint_range(0.0, 1.0) = 1.0;
varying vec3 lugar;
varying float atras;   // en el rastro: 0 junto a la ola, 1 en la punta

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	atras = -VERTEX.z;
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.982, 1.0);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float n = ruido(lugar * 1.7);
	float hasta;     // 0 en el medio, 1 en la orilla
	float hondura;   // cuánta agua hay
	vec3 inclina;
	if (rastro) {
		hasta = abs(q.x) + (n - 0.5) * 0.5 + 0.5 * atras * atras;
		hondura = 1.0 - atras;
		inclina = ondular(lugar * 2.2 + vec3(0.0, TIME * 3.0, 0.0)) * 0.30;
	} else {
		float r = length(q);
		hasta = r * 1.06 + (n - 0.5) * 0.22;
		hondura = 1.0;
		float anillo = cos(r * 30.0 - TIME * 17.0) * smoothstep(1.0, 0.3, r);
		vec2 d = q / max(r, 0.01) * anillo * 0.55;
		inclina = (MODEL_MATRIX * vec4(d.x, 0.0, d.y, 0.0)).xyz;
		inclina = normalize(inclina + vec3(1e-4)) * abs(anillo) * 0.5 + ondular(lugar * 2.0 + vec3(0.0, TIME * 2.0, 0.0)) * 0.12;
	}
	if (hasta > 1.0) {
		discard;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.0, 1.0, 0.0) + inclina), 0.0)).xyz);
	float orilla = smoothstep(0.88, 0.94, hasta);
	vec3 n_mundo = normalize(vec3(0.0, 1.0, 0.0) + inclina);
	vec3 c = mix(medio, claro, smoothstep(0.82, 1.0, n_mundo.y) * 0.5 + 0.3 * n);
	c = mix(c, veta, smoothstep(0.10, 0.16, n_mundo.x * 0.6 + n_mundo.z * 0.8) * 0.75);
	c = mix(c, hondo, smoothstep(0.10, 0.18, -n_mundo.x * 0.6 - n_mundo.z * 0.8) * 0.55);
	ALBEDO = mix(c, vec3(1.0, 0.98, 0.93), orilla * 0.9);
	EMISSION = ALBEDO * 0.12;
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	ALPHA = alfa * mix(0.62, 0.85, orilla) * (0.35 + 0.65 * hondura);
}
