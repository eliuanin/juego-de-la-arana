shader_type spatial;
render_mode unshaded, shadows_disabled;
// Las paredes de la panza por dentro: pliegues que se mueven como al tragar, con tinta en los surcos.
uniform vec3 color : source_color = vec3(0.68, 0.25, 0.30);
uniform vec3 color_oscuro : source_color = vec3(0.46, 0.13, 0.20);
uniform bool piso = false;
varying vec3 lugar;

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	float a = atan(lugar.z, lugar.x);
	float r = length(lugar.xz);
	float onda = piso ? r * 1.1 - TIME * 0.35 + sin(a * 5.0) * 0.22 : lugar.y * 0.95 + sin(a * 7.0) * 0.3 - TIME * 0.35;
	float f = fract(onda);
	vec3 c = mix(color, color_oscuro, step(0.62, f));
	c = mix(c, vec3(0.028, 0.017, 0.030), step(0.93, f) * step(-0.55, sin(a * 3.0 + floor(onda) * 2.1)));
	if (piso) {  // el charco de ácido, en el medio
		float borde = r + sin(a * 4.0 + TIME) * 0.25 + sin(a * 9.0 - TIME * 1.4) * 0.1;
		c = mix(c, vec3(0.028, 0.017, 0.030), step(borde, 5.3));
		c = mix(c, vec3(0.42, 0.62, 0.10), step(borde, 5.15));
		c = mix(c, vec3(0.62, 0.80, 0.20), step(borde, 5.15) * step(0.86, fract(r * 0.9 - TIME * 0.3)));
	}
	ALBEDO = c;
}
