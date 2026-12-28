shader_type canvas_item;
uniform vec2 centro;
uniform float apertura;
uniform float mirada;
varying vec4 tinte;
void vertex(){tinte=COLOR;}
void fragment(){
	vec2 d=UV/TEXTURE_PIXEL_SIZE-centro;
	d.y-=.21*d.x;
	float borde=1.-smoothstep(.85,1.,length(d/vec2(27.,12.)));
	float arco=max(0.,1.-pow(abs(d.x)/24.,1.65));
	float linea=d.y+3.*arco;
	float ventana=smoothstep(.0,.23,apertura)*(1.-smoothstep(-.75,1.,abs(linea)-apertura*11.*arco));
	vec3 metal=texture(TEXTURE,UV+vec2(0.,-12.-d.y*.83)*TEXTURE_PIXEL_SIZE).rgb;
	vec3 piel=mix(vec3(.135,.08,.046),metal,.41)*(1.-.85*(1.-smoothstep(.5,2.,abs(linea))));
	vec3 iris=texture(TEXTURE,UV+vec2(4.,.9)*mirada*TEXTURE_PIXEL_SIZE).rgb;
	iris*=vec3(1.52,1.22,1.);
	iris+=vec3(.43,.28,.095)*(1.-smoothstep(1.,2.7,length(d-vec2(2.-4.*mirada,-3.))));
	COLOR=vec4(mix(piel,iris,ventana),borde)*tinte;
}
