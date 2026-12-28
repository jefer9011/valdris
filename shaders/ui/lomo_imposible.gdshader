shader_type canvas_item;
uniform sampler2D vacio : source_color, filter_linear_mipmap, repeat_disable;
uniform int pieza;
uniform bool combate;
uniform float foco;
uniform float gesto;
uniform float reloj;
uniform float presion=1.;
varying vec4 tinta;
varying vec4 movimiento;
float pulso(float d,float a){
	return 1.-smoothstep(0.,a,abs(d));
}
void vertex(){
	tinta=COLOR;
	float aire=sin(reloj*1.91+.41*sin(reloj*.87))+.18*sin(reloj*3.82);
	float tiron=foco*smoothstep(0.,.16,gesto)*(1.-smoothstep(.41,1.,gesto));
	float cierre=combate ? foco*pulso(gesto-.38,.24) : 0.;
	movimiento=vec4(aire*.78+tiron*.76,tiron,cierre,sin(gesto*17.)*tiron);
}
void fragment(){
	vec2 p=UV;
	float pulso_lomo=pulso(gesto-.06-.39*p.y,.13)*foco;
	float lomo=pulso(p.x-.18,.134);
	p.x+=lomo*.022*pulso_lomo;
	p.y+=lomo*(p.y-.45)*.085*movimiento.y;
	p.x+=.029*movimiento.w*smoothstep(.76,.97,p.y)*(1.-smoothstep(.35,.49,p.x));
	p.x+=(p.x-.4)*(.092*movimiento.z+.017*movimiento.y);
	p.y+=.012*movimiento.z;
	float fuerza=abs(presion);
	float izq=1.-step(0.,presion);
	// La concavidad izquierda es más estrecha y su eje se inclina hacia el lomo.
	vec2 local=p-vec2(.299-.115*(p.y-.31),.308);
	vec2 cara=mix(p,vec2(.502,.22)+local*vec2(1.49,1.07),izq);
	vec2 d=cara-vec2(.498,.252);
	float velo=1.-smoothstep(.62,1.,length((d+vec2(.032,.0))*vec2(4.53,4.62)));
	float garganta=pulso(cara.x-.47,.16)*pulso(cara.y-.39,.23);
	float boca=pulso(cara.x-.602,.06)*pulso(cara.y-.225,.065);
	float aire=movimiento.x*fuerza;
	cara.y+=aire*(.013*garganta+.008*velo-.010*boca);
	cara.x-=aire*(.008*velo+.007*garganta);
	cara+=d*(1.-fuerza)*.19*velo;
	vec4 base=texture(vacio,clamp(p,vec2(0.),vec2(1.)));
	vec4 rostro=texture(TEXTURE,clamp(cara,vec2(0.),vec2(1.)));
	float mascara=mix(1.,velo,izq);
	vec4 c=mix(base,rostro,mascara*fuerza);
	c.rgb*=1.+.085*aire*(velo+garganta)-.19*boca*aire;
	if(any(lessThan(p,vec2(0.)))||any(greaterThan(p,vec2(1.))))c.a=0.;
	COLOR=c*tinta;
}
