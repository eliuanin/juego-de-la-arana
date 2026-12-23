// Sombras planas de historieta, brillo duro y contraluz.
#ifdef CON_HUECO
#include "res://shaders/hueco.gdshaderinc"
#endif

uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec4 tinte : source_color = vec4(1.0);
uniform vec3 relleno = vec3(0.30, 0.23, 0.46); // luz violeta en la sombra
uniform float brillo = 0.0;
uniform float corte_brillo = 0.98;
uniform float contraluz = 0.0;

void fragment() {
#ifdef CON_HUECO
	if (tapa(VERTEX, INV_VIEW_MATRIX, FRAGCOORD.xy)) {
		discard;
	}
#endif
	vec3 c = texture(pintura, UV).rgb * tinte.rgb;
	vec3 n = normalize(NORMAL);
	ALBEDO = c;
	float br = smoothstep(corte_brillo - 0.006, corte_brillo + 0.006, dot(n, normalize(vec3(-0.36, 0.55, 0.75))));
	float bo = smoothstep(0.70, 0.74, dot(n, normalize(vec3(0.62, 0.62, -0.30)))) * (1.0 - step(0.62, dot(n, VIEW)));
	EMISSION = c * relleno + vec3(br * brillo) + contraluz * bo * (c * 0.8 + vec3(0.05, 0.08, 0.12));
}

void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float tono = nl < 0.25 ? 0.275 : (nl < 0.5 ? 0.647 : 1.0);
	DIFFUSE_LIGHT += tono * ATTENUATION * LIGHT_COLOR / PI;
}
