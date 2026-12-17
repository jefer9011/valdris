shader_type canvas_item;
render_mode unshaded;
#include "res://congregacion/cielo.gdshaderinc"
uniform float reloj;
uniform float umbral;
void fragment(){
	vec4 c=cielo((UV-.5)*2.56,reloj*1.4,1.65);
	COLOR=vec4(c.rgb,umbral*c.a);
}
