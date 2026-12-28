shader_type canvas_item;
render_mode unshaded;
uniform sampler2D pantalla : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D pigmento : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D lamina : source_color,filter_linear,repeat_disable;
uniform vec4 zona=vec4(0.,0.,1.,1.);
uniform vec2 centro;
uniform float amplitud;
uniform float cierre;
uniform float reloj;
uniform float pulso;
uniform vec2 portal;
uniform float ancho_inicial;
uniform bool abriendo=false;
const vec4 recorte=vec4(1023.,502.,452.,506.);
const float atencion=1.;
#include "res://shaders/ui/telon_carcosa.gdshaderinc"

void fragment(){
	float t=abriendo?1.:cierre;
	float salida=abriendo?1.-cierre:0.;
	float paso=t+.67*salida;
	float gesto=min(.8,.52+reloj);
	float ratio=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
	vec2 eje=mix(portal,vec2(.5),smoothstep(.0,.68,t));
	float escala0=ancho_inicial/(506.*1.09);
	float final=max(1.,1.1/ratio)/150.;
	float avance=t*t*(2.-t);
	float escala=escala0*pow(final/escala0,avance)*(1.+1.64*salida);
	vec2 q=(UV-eje)*vec2(1.,1./ratio)/escala+vec2(226.,253.)-vec2(11.,55.)*smoothstep(.5,1.17,paso);
	vec2 mapa=portal+(UV-eje)*escala0/escala;
	vec3 exterior=textureLod(pantalla,mapa,0.).rgb;
	exterior*=1.-.97*smoothstep(.025,.51,t);
	vec2 texel=1./vec2(textureSize(pigmento,0));
	vec4 arco=textureLod(pigmento,(recorte.xy+clamp(q,vec2(1.),recorte.zw-1.))*texel,0.);
	vec2 limite=min(q,recorte.zw-q);
	arco.a*=step(0.,min(limite.x,limite.y));
	// La ilustración pertenece al augurio elegido y queda detrás del paño.
	vec2 dim=vec2(textureSize(lamina,0))*zona.zw;
	vec2 plano=(UV-.5)*vec2(ratio*dim.y/dim.x,1.);
	vec2 uv=centro+plano*amplitud*(1.24-.24*t-.12*salida);
	vec3 arte=texture(lamina,zona.xy+zona.zw*clamp(uv,.002,.998)).rgb;
	float reserva=1.-smoothstep(.26,.79,length((UV-.5)*vec2(1.05,1.4)));
	arte*=reserva*smoothstep(.38,.97,t)*vec3(.84,.77,.66);
	vec3 dentro=telon(q,texel,arco.rgb,arte,paso,gesto);
	float penumbra=1.-.39*smoothstep(.27,1.,t);
	vec3 color=mix(exterior,dentro*penumbra,arco.a*smoothstep(.0,.18,t));
	float grano=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
	color+=.023*(grano-.5)*smoothstep(.33,.84,t);
	float revelar=smoothstep(.03,.66,salida-.29*smoothstep(.04,.49,abs(UV.x-.5)));
	revelar=mix(revelar,1.,smoothstep(.85,1.,salida));
	COLOR=vec4(color,1.-revelar);
}
