shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Techo y paredes del cuarto de la mantis: pared lisa a oscuras con estrellas y luna autoadhesivas que brillan.
// La pintura sale de terrario/fuentes/mantis/pintura.py: rojo = estrellas, verde = resplandor, azul = luna.
uniform sampler2D estrellas : filter_linear_mipmap_anisotropic, repeat_enable;
// Qué parte de la pintura se usa: desde (x, y) y cuánto (z, w).
uniform vec4 parte = vec4(0.0, 0.0, 1.0, 1.0);
// En el techo se ubica por el lugar, así coincide con el reflejo del río. Medio ancho y medio fondo.
uniform bool techo = false;
uniform vec2 mitad = vec2(24.0, 19.0);
uniform vec3 color : source_color = vec3(0.035, 0.105, 0.105);
uniform vec3 color_halo : source_color = vec3(0.10, 0.42, 0.29);
uniform vec3 color_estrella : source_color = vec3(0.66, 1.0, 0.76);
uniform vec3 color_luna : source_color = vec3(0.90, 1.0, 0.78);
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = techo ? lugar.xz / (mitad * 2.0) + 0.5 : UV;
	vec3 e = texture(estrellas, parte.xy + uv * parte.zw).rgb;
	// el resplandor va en escalones, como el resto de la pintura
	float halo = floor(e.g * 5.0 + 0.5) / 5.0;
	vec3 c = color + color_halo * mix(halo, e.g, 0.6);
	c = mix(c, color_estrella, e.r);
	ALBEDO = mix(c, color_luna, e.b);
}
