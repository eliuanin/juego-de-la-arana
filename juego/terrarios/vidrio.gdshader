shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Vidrio de terrario: casi nada, con unas barras de reflejo en diagonal.
uniform vec4 tinte : source_color = vec4(0.45, 0.75, 0.70, 0.05);
uniform float reflejo = 0.10;
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float s = (lugar.x + lugar.z) * 0.052 + lugar.y * 0.03;
	float t = fract(s);
	float barra = step(0.10, t) * step(t, 0.19) + step(0.22, t) * step(t, 0.24);
	ALBEDO = tinte.rgb;
	ALPHA = tinte.a + barra * reflejo;
}
