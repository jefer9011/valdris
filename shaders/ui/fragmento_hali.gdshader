shader_type canvas_item;
uniform sampler2D visitante : source_color, filter_linear_mipmap, repeat_disable;
uniform int pieza;
uniform bool combate;
uniform float foco;
uniform float gesto;
uniform float reloj;
uniform float visita = -1.;
uniform bool rey;
varying vec4 tinta;
varying vec4 agua;
varying vec4 figura;
varying vec4 luces;
varying vec3 fondo;

float pulso(float x,float ancho){
	return 1.-smoothstep(0.,ancho,abs(x));
}
float intervalo(float x,float a,float b,float c,float d){
	return smoothstep(a,b,x)*(1.-smoothstep(c,d,x));
}
void vertex(){
	tinta=COLOR;
	float t=reloj;
	float mirar=foco*intervalo(gesto,0.,.25,.6,1.);
	agua=vec4(sin(t*1.4)*.0027,cos(t*.87)*.003,mirar,fract(t*.126));
	float v=rey ? -1. : visita;
	float golpe=pulso(v-2.15,.105)+pulso(v-2.402,.087)+pulso(v-2.946,.12);
	figura=vec4(intervalo(v,0.,1.84,4.1,6.2),intervalo(v,1.28,2.15,3.72,4.85),golpe,sin(t*2.1)*.003);
	float noche=rey ? intervalo(visita,.12,.51,2.05,2.83) : 0.;
	luces=vec4(.45*sin(t*3.1)+.25*sin(t*7.),.6*sin(t*2.6),noche,rey ? intervalo(visita,.72,.94,1.53,1.86) : 0.);
	fondo=vec3(.535+.009*sin(t*1.7),.27+.4*agua.w,fract(t/15.));
}
float disco(vec2 q,float r){
	return 1.-smoothstep(.0,r,dot(q,q));
}
float capa(vec2 q){
	float m=intervalo(q.y,-.005,.007,.041,.048);
	return max(disco(q, .000068),m*(1.-smoothstep(.004,.01,abs(q.x)-q.y*.19)));
}
void fragment(){
	vec2 p=UV;
	// Refracción confinada al agua, con el arco y la cadena inmóviles.
	float vidrio=intervalo(p.x,.20,.31,.70,.79)*intervalo(p.y,.14+abs(p.x-.54)*.9,.24+abs(p.x-.54)*.9,.65,.74-.22*max(p.x-.46,0.));
	vec2 q=p+vidrio*(vec2(agua.x,agua.y)+(p-vec2(.56,.57))*agua.z*.043);
	vec4 c=texture(TEXTURE,q);
	float mano=smoothstep(.338,.371,p.x)*smoothstep(.54,.581,p.y);
	float avance=mix(figura.x,figura.y,mano);
	vec2 pos=q+vec2(.103*(1.-figura.x),-.036*(1.-avance)+figura.w+.011*figura.z*mano);
	float borde=smoothstep(.198,.253,p.x)*(1.-smoothstep(.715,.765,p.y));
	float mascara=intervalo(pos.y,.374,.418,.746,.791)*(1.-smoothstep(.423,.473,pos.x))*borde;
	c.rgb=mix(c.rgb,texture(visitante,clamp(pos,vec2(0.),vec2(1.))).rgb,mascara*avance);
	c.rgb+=vec3(.17,.19,.15)*figura.z*disco(p-vec2(.41,.63),.0032);
	vec2 l=q-vec2(.713,.519);
	vec2 m=q-vec2(.621,.624);
	vec2 n=q-vec2(.533,.584);
	float faroles=disco(l,.0013)*luces.x+(disco(m,.00053)+disco(n,.00038))*luces.y;
	c.rgb+=vec3(.29,.19,.065)*faroles*(1.-luces.z);
	float apagar=disco(l,.0018)+disco(m,.001)+disco(n,.0009)+disco(q-vec2(.567,.614),.00051)+disco(q-vec2(.606,.639),.00028)+disco(q-vec2(.496,.5),.00057);
	// Solo se extinguen las zonas cálidas. Mantener las sombras de la fachada.
	float calor=smoothstep(.005,.084,c.r-c.b);
	c.rgb=mix(c.rgb,vec3(.094,.141,.124)+.04*c.rgb,luces.z*calor*min(1.,apagar*2.8));
	vec2 balcon=(q-vec2(.465,.288))*vec2(1.14,1.);
	c.rgb=mix(c.rgb,vec3(.56,.46,.19)*(.87+.13*sin(balcon.x*602.)),capa(balcon)*luces.w*.76);
	vec2 b=p-fondo.xy;
	float burbuja=pulso(dot(b,b)-.000074,.000065);
	c.rgb+=vec3(.42,.54,.49)*burbuja*intervalo(agua.w,.0,.1,.8,1.)*(.65-b.y*37.);
	float paso=smoothstep(.22,.61,fondo.z);
	float transeunte=capa((q-vec2(.512+paso*.121,.641+agua.x)) * 1.29);
	c.rgb*=1.-transeunte*intervalo(fondo.z,.22,.31,.53,.61)*.77;
	vec2 celda=(q+vec2(agua.x,reloj*.013))*vec2(11.,9.);
	vec2 polvo=fract(celda)-.16-.68*fract(floor(celda)*mat2(vec2(.57,.29),vec2(.33,.61)));
	c.rgb+=vec3(.18,.21,.17)*disco(polvo,.0025)*vidrio;
	COLOR=c*tinta;
}
