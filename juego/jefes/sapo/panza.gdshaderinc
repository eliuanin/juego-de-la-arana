// La forma de la panza por dentro: pliegues gordos que bajan del techo, siguen por el piso y terminan en el ácido. Los empuja
// despacio una onda, como al tragar. La usan la carne (carne.gdshader), que se deforma, y el ácido, que hace espuma contra ella.
#include "res://trofeos/agua.gdshaderinc"
uniform vec3 llaga = vec3(0.0, 1.5, 11.9);

// Cuánto sale el pliegue, de 0 (el surco) a 1 (el lomo).
float pliegue(vec3 p) {
	float a = atan(p.z, p.x);
	vec3 q = p * 0.30;
	float tuerce = (ruido(q) - 0.5) * 5.5 + (ruido(q * 2.1 + vec3(7.0)) - 0.5) * 2.4;
	float lomo = 0.5 + 0.5 * sin(a * 21.0 + tuerce * smoothstep(1.0, 5.0, length(p.xz)));
	float bultos = ruido(p * 0.85 + vec3(3.0));   // el lomo no es parejo: se hincha y se afina
	return pow(lomo, 0.60) * (0.62 + 0.38 * bultos);
}

// Cuánto se corre la carne hacia adentro de la panza, en metros.
float bulto_panza(vec3 p, float f) {
	float r = length(p.xz);
	float alto = smoothstep(0.0, 2.6, p.y);
	float traga = 0.5 + 0.5 * sin(p.y * 0.85 + r * 0.55 + TIME * 1.7);
	float centro = smoothstep(3.6, 5.6, r);
	float h = f * mix(0.24 * centro, 0.95 * smoothstep(0.6, 3.4, r), alto) + 0.22 * traga * alto;
	h += 0.9 * exp(-pow((r - 1.7) / 0.8, 2.0)) * step(4.0, p.y);     // el anillo por donde cayó, en el techo
	vec3 d = (p - llaga) * vec3(1.0, 1.0, 0.8);
	float hincha = exp(-dot(d, d) / 5.5);
	return mix(h, 1.15 + 0.12 * sin(TIME * 4.5), hincha * smoothstep(0.0, 1.0, p.y));
}
