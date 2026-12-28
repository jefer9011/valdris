shader_type canvas_item;
render_mode unshaded;
#include "res://congregacion/cielo.gdshaderinc"
uniform float t;
uniform float apertura;
uniform float pulso;
void fragment(){
	vec2 p=(UV-vec2(.706,.259))*vec2(2.26,1.65)/(1.+.095*apertura+.014*pulso);
	vec4 c=cielo(p,t,1.22);
	float margen=smoothstep(.0,.12,UV.x)*(1.-smoothstep(.78,.992,UV.y));
	COLOR=vec4(c.rgb,c.a*margen*(.83+.17*apertura)*COLOR.a);
}
