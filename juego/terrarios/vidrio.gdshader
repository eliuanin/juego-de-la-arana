shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Vidrio de terrario: casi nada, con unas barras de reflejo en diagonal.
uniform vec4 tinte : source_color = vec4(0.45, 0.75, 0.70, 0.05);
uniform float reflejo = 0.10;
// 0 = recién limpio.
uniform float suciedad = 1.0;
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float s = (lugar.x + lugar.z) * 0.052 + lugar.y * 0.03;
	float t = fract(s);
	float barra = step(0.10, t) * step(t, 0.19) + step(0.22, t) * step(t, 0.24);
	// polvo de arena pegado abajo, con el borde gastado
	float l = lugar.x + lugar.z;
	float polvo = 1.0 - smoothstep(0.0, 1.0, lugar.y - 0.7 - sin(l * 0.7) * 0.35 - sin(l * 1.9 + 2.0) * 0.2);
	polvo *= suciedad;
	ALBEDO = mix(tinte.rgb, vec3(0.52, 0.38, 0.27), polvo);
	ALPHA = tinte.a + barra * reflejo + polvo * 0.22;
}
