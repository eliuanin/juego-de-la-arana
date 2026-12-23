shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Tapa de tejido de alambre. De lejos los alambres se funden en un velo parejo, para que no titilen.
uniform vec3 color : source_color = vec3(0.02, 0.03, 0.04);
uniform float paso = 0.8;
uniform float grosor = 0.07;
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = lugar.xz / paso;
	vec2 px = fwidth(q);
	vec2 d = 0.5 - abs(fract(q) - 0.5);
	vec2 alambre = 1.0 - smoothstep(vec2(grosor) - px, vec2(grosor) + px, d);
	alambre = mix(alambre, vec2(grosor * 2.0), smoothstep(0.15, 0.5, px));
	ALBEDO = color;
	ALPHA = 0.30 + 0.6 * max(alambre.x, alambre.y);
}
