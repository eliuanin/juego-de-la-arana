shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Las lenguas de fuego del piso (combate/llamas.gd). El fuego es su propia luz: el volumen lo dan las capas de calor, que
// giran con la cámara (crema en el corazón, rojo en el canto), no una sombra. Todo el movimiento está acá.
// VERTEX: la lengua, parada en su pie. UV: la vuelta y la altura (0 a 1). UV2: dónde está el pie. COLOR.r: su azar.
// COLOR.g: 0 lengua, 0.5 llama que se suelta y sube, 1 chispa.
#include "res://trofeos/agua.gdshaderinc"
uniform vec3 crema : source_color = vec3(1.000, 0.900, 0.600);
uniform vec3 ambar : source_color = vec3(1.000, 0.640, 0.150);
uniform vec3 naranja : source_color = vec3(0.950, 0.310, 0.055);
uniform vec3 rojo : source_color = vec3(0.560, 0.075, 0.035);
instance uniform float prende = 1.0;
varying vec3 sitio;
varying float alto;
varying float gasta;

void vertex() {
	float azar = COLOR.r;
	float h = UV.y;
	float t = TIME + azar * 31.0;
	vec3 p = VERTEX;
	vec3 pie = vec3(UV2.x, 0.0, UV2.y);
	// las de afuera prenden después y se apagan antes
	float vive = smoothstep(0.0, 1.0, clamp(prende * 1.7 - length(UV2) * 0.65, 0.0, 1.0));
	gasta = 0.0;
	alto = h;
	if (COLOR.g < 0.25) {
		float late = 0.86 + 0.20 * sin(t * 7.3) + 0.12 * sin(t * 12.7 + 1.7);
		p.y *= late;
		// panzas que suben por la lengua, y la punta que va atrás del pie
		p.xz *= (1.0 + 0.26 * h * sin(h * 8.5 - t * 11.0)) * (1.12 - 0.14 * late);
		float dobla = pow(h, 1.5);
		p.x += dobla * (0.30 * sin(t * 5.1 - h * 3.6) + 0.10 * sin(t * 9.7 - h * 6.0));
		p.z += dobla * (0.30 * cos(t * 4.3 - h * 3.2) + 0.10 * sin(t * 8.9 - h * 5.0));
		p.xz -= UV2 * dobla * 0.22;
	} else {
		bool chispa = COLOR.g > 0.75;
		float f = fract(t * (chispa ? 0.75 : 1.25));
		float vuelta = floor(t * (chispa ? 0.75 : 1.25)) + azar * 17.0;
		pie.xz *= 0.55 + 0.6 * fract(vuelta * 0.618);
		p *= chispa ? 1.0 - f * f : smoothstep(0.0, 0.25, f) * (1.0 - f * 0.75);
		p.y += chispa ? 0.2 + f * 2.7 : 0.55 + f * 1.35;
		p.x += 0.22 * sin(t * 4.0 + f * 5.0) * f;
		p.z += 0.22 * cos(t * 3.4 + f * 6.0) * f;
		gasta = f;
		alto = chispa ? 0.1 + 0.5 * f : mix(0.35 + 0.35 * h, 0.9, f);
	}
	VERTEX = pie + p * vive;
	sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float frente = abs(dot(normalize(NORMAL), VIEW));
	float r = ruido(sitio * vec3(3.4, 2.1, 3.4) - vec3(0.0, TIME * 6.2, 0.0));
	float calor = 0.92 - alto * 1.02 + (frente - 0.62) * 1.05 + (r - 0.5) * 0.50;
	// la punta se deshace en lenguas, y la llama suelta se gasta
	if (alto * 0.50 + gasta * 0.36 > 0.40 + r * 0.55) {
		discard;
	}
	vec3 c = mix(rojo, naranja, smoothstep(0.10, 0.24, calor));
	c = mix(c, ambar, smoothstep(0.46, 0.58, calor));
	c = mix(c, crema, smoothstep(0.86, 0.98, calor));
	ALBEDO = c;
}
