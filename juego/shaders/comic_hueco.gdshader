// Igual que comic.gdshader, pero se abre si tapa a la araña. No usarlo en la araña: ensucia su sombra.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#define CON_HUECO
#include "res://shaders/comic.gdshaderinc"
