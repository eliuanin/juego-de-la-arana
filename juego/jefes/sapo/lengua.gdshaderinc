// La lengua que lanza el sapo. El tallo mide 1 y acá se estira y se curva; la punta usa el mismo dibujo sin deformarse
// (largo = 0). lengua.gd hace la misma cuenta para saber para dónde mira la punta.
uniform float largo = 0.0;
uniform float fino = 1.0;     // cuánto se afina por el medio al estirarse
uniform vec2 curva = vec2(0.0); // cuánto se corre el medio: al costado y para arriba
uniform float onda = 0.0;     // el latigazo que la recorre
uniform float fase = 0.0;
const float RAIZ = 2.2;       // cuánto se mete para adentro de la boca

vec3 estirar(vec3 p) {
	if (largo <= 0.0) {
		return p;
	}
	float u = p.z;
	float medio = sin(u * 3.14159265);
	float g = mix(1.0, fino, medio);
	float traga = pow(1.0 - u, 9.0); // la raíz baja hacia la garganta
	return vec3(p.x * g + curva.x * medio, p.y * g - 0.9 * traga + (curva.y + onda * sin(u * 11.0 - fase)) * medio, mix(-RAIZ, largo, u));
}
