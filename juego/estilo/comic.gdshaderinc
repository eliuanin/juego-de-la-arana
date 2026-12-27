// Pintura plana: luz o sombra, sin degradé. El brillo es una mancha dura.
uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 color : source_color = vec3(1.0);
uniform float brillo = 0.0;
uniform float brillo_corte = 0.95;
// De 0 a 1: pierde el color y queda como la piel recién mudada, sin perder el dibujo (arana/muerte.gd).
uniform float palidez = 0.0;
uniform vec3 color_palido : source_color = vec3(0.97, 0.86, 0.70);

#ifdef CORTE
uniform float corte_z = -1000.0;
varying float mundo_z;

void vertex() {
	mundo_z = (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
}
#endif

#ifdef PIEDRA
// Se vuelve piedra desde abajo hasta esta altura del mundo (jefes/sapo/muerte_sapo.gd).
uniform float piedra_y = -1000.0;
varying vec3 lugar;
varying vec3 quieto;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	quieto = VERTEX;
}

float manchas(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, p - i);
	float v[2];
	for (int z = 0; z < 2; z++) {
		vec4 c;
		for (int k = 0; k < 4; k++) {
			c[k] = fract(sin(dot(i + vec3(float(k & 1), float(k >> 1), float(z)), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		}
		v[z] = mix(mix(c.x, c.y, f.x), mix(c.z, c.w, f.x), f.y);
	}
	return mix(v[0], v[1], f.z);
}
#endif

#ifdef CAMUFLA
// De 0 a 1: escama por escama deja de dibujarse, y se ve lo que tiene atrás (jefes/gekko/modelo_gekko.gd).
uniform float camufla = 0.0;
#endif

void fragment() {
#ifdef CAMUFLA
	if (fract(sin(dot(floor(UV * 110.0), vec2(12.9898, 78.233))) * 43758.5453) < camufla) {
		discard;
	}
#endif
#ifdef CORTE
	if (mundo_z < corte_z) {
		discard;
	}
#endif
	vec3 c = texture(pintura, UV).rgb * color;
	float claro = sqrt(dot(c, vec3(0.30, 0.59, 0.11)));
	ALBEDO = mix(c, color_palido * mix(0.55, 1.0, smoothstep(0.05, 0.70, claro)), palidez);
	EMISSION = vec3(brillo * (1.0 - palidez) * smoothstep(brillo_corte - 0.006, brillo_corte + 0.006,
			dot(NORMAL, normalize(vec3(-0.36, 0.55, 0.75)))));
	EMISSION += ALBEDO * palidez * 0.22;  // que a la sombra también se note
#ifdef PIEDRA
	// el borde sube a los escalones, como si se fuera cuajando
	float sube = piedra_y - lugar.y - 0.35 * manchas(quieto * 2.6) - 0.12 * manchas(quieto * 7.0);
	if (sube > 0.0) {
		float gris = mix(0.30, 0.62, smoothstep(0.05, 0.75, claro));
		gris *= mix(0.88, 1.0, step(0.42, manchas(quieto * 4.0)));
		vec3 musgo = vec3(0.30, 0.40, 0.16);
		vec3 arriba = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float verde = step(0.72, arriba.y) * step(0.58, manchas(quieto * 2.2)) * step(1.6, sube);
		ALBEDO = mix(vec3(0.93, 0.95, 1.0) * gris, musgo, verde);
		EMISSION = vec3(0.75, 0.80, 0.85) * step(sube, 0.12);  // la línea por donde va
	}
#endif
}

void light() {
	float luz = step(0.0, dot(NORMAL, LIGHT)) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
