shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// Un dibujo plano sobre el piso. Se acerca apenas a la cámara, sin moverse en pantalla, para que las lomitas no lo tapen.
uniform vec3 color : source_color = vec3(0.27, 0.80, 0.80);
instance uniform float alfa : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.982, 1.0);
}

void fragment() {
	ALBEDO = color;
	ALPHA = alfa;
}
