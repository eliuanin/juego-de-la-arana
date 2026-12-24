shader_type canvas_item;
// Bordes de la pantalla más oscuros, para que la pelea quede en el centro. No lee la imagen: casi no cuesta.
uniform vec4 color : source_color = vec4(0.02, 0.025, 0.06, 1.0);
uniform float fuerza = 0.5;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.52)) * vec2(1.0, 0.92);
	COLOR = vec4(color.rgb, fuerza * smoothstep(0.34, 0.78, length(p)));
}
