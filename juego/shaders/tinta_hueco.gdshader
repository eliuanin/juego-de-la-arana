// Igual que tinta.gdshader, pero se abre si tapa a la araña. No usarlo en la araña: ensucia su sombra.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#define CON_HUECO
#include "res://shaders/tinta.gdshaderinc"
