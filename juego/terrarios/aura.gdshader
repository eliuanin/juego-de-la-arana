shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Las llamas del aura: un plano parado que siempre mira a la cámara, atrás de la estatua, en tres tonos de bordes netos.
uniform vec3 color : source_color = vec3(1.0, 0.3, 0.85);
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
// Ancho y alto del plano, y cuánto se corre para atrás de la estatua.
uniform vec2 tamano = vec2(10.0, 9.0);
uniform float atras = 2.0;
// 0 = no se ve, 1 = normal; más, arde más fuerte.
uniform float fuerza = 1.0;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 ojo = INV_VIEW_MATRIX[3].xyz;
	vec2 d = centro.xz - ojo.xz;
	vec3 hacia = length(d) > 0.01 ? normalize(vec3(d.x, 0.0, d.y)) : vec3(0.0, 0.0, -1.0);
	vec3 lado = normalize(cross(hacia, vec3(0.0, 1.0, 0.0)));
	float u = VERTEX.x * 2.0;  // los costados se curvan para adelante, como la pared: si no, se meten en ella y quedan cortados
	vec3 p = centro + hacia * atras * (1.0 - 1.6 * u * u) + lado * VERTEX.x * tamano.x + vec3(0.0, VERTEX.y * tamano.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	// el ruido sube: grande para las lenguas, chico para las puntas
	float lenta = texture(ruido, vec2(x * 0.30, y * 0.34 - TIME * 0.21)).r;
	float rapida = texture(ruido, vec2(x * 0.75 + 0.37, y * 0.62 - TIME * 0.46)).r;
	float mueve = (lenta - 0.5) * 1.0 + (rapida - 0.5) * 0.55;
	x += (lenta - 0.5) * 0.35 * y;
	// una gota: panzona abajo y en punta arriba
	float ancho = mix(0.66, 0.80, smoothstep(0.0, 0.25, y)) * pow(max(1.0 - y, 0.0), 0.42);
	float calor = 1.0 - abs(x) / max(ancho, 0.02) + mueve * (0.45 + 0.9 * y) - 0.55 * y * y;
	calor += (fuerza - 1.0) * 0.35;
	calor -= 2.0 * smoothstep(0.72, 1.0, abs(UV.x * 2.0 - 1.0));  // que las lenguas se cierren antes del costado del plano
	float suave = fwidth(calor) + 0.015;
	float afuera = smoothstep(0.0, suave, calor);
	float medio = smoothstep(0.24, 0.24 + suave, calor);
	float adentro = smoothstep(0.52, 0.52 + suave, calor);
	ALBEDO = mix(mix(color * 0.62, color, medio), mix(color, vec3(1.0), 0.42), adentro);
	float borde = smoothstep(1.0, 0.92, y);
	ALPHA = afuera * mix(mix(0.42, 0.62, medio), 0.80, adentro) * borde * smoothstep(0.0, 0.07, y) * clamp(fuerza, 0.0, 1.0);
}
