shader_type canvas_item;
render_mode unshaded;
#include "res://congregacion/cielo.gdshaderinc"
uniform float edad;
uniform vec2 origen;
uniform vec2 fin;
uniform int rostro;
uniform vec3 tinte:source_color;

float marca(vec2 p, float x, float u, float arco, float ancho, float fase){
	float y=mix(origen.y,fin.y,x)+arco*sin(x*3.141593);
	float frente=u-x;
	float cola=smoothstep(-.048,.027,frente)*(1.-smoothstep(.04,.66,frente));
	if(cola<.003||abs(y-p.y)>ancho*2.3)return 0.;
	vec2 q=p*.009+vec2(edad*2.8,fase);
	float n=polvo(q+vec2(0.,edad*.7));
	float h=polvo(q*vec2(1.65,3.72)+vec2(n*1.2+edad*2.,n*3.4));
	float curva=(p.y-y)/ancho+(h-.5)*.96+(n-.5)*1.24;
	return max(0.,1.-abs(curva))*(.46+.95*h)*cola;
}

void fragment(){

	vec2 p=UV*vec2(1920.,768.);
	float x=(origen.x-p.x)/max(origen.x-fin.x,1.);
	float u=(edad-.34)/((rostro==2||rostro==5)?.7:.65);
	float m=0.;
	if(x>-.04&&x<1.04){
		if(rostro==6){
			m=marca(p,x,u,-131.,40.,1.)+marca(p,x,u-.23,131.,40.,3.);
		}else{
			float arco=rostro==1? -159.+23.*sin(x*5.) : -59.;
			float ancho=rostro==1? 87. : (rostro==2?106.:64.);
			m=marca(p,x,u,arco,ancho,2.);
		}
	}
	vec3 color=vec3(.014,.002,.025);
	float veta=smoothstep(.38,.89,m);
	color+=tinte*(veta*.79+.38*exp(-abs(m-.53)*28.));
	color+=vec3(1.,.66,.27)*smoothstep(.89,1.22,m);
	COLOR=vec4(color,smoothstep(.04,.54,m)*.93);
}
