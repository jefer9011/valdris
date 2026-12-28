shader_type canvas_item;
uniform int pieza;
uniform float foco;
uniform float gesto;
uniform bool combate;
varying vec4 tinta;
varying vec4 cierre;
varying vec4 gesto_mano;

float pulso(float t,float centro,float ancho){
	return 1.-smoothstep(0.,ancho,abs(t-centro));
}
float doblar(float t,float inicio){
	return smoothstep(inicio,inicio+.21,t)*(1.-smoothstep(.66+inicio*.2,1.,t));
}
void vertex(){
	tinta=COLOR;
	float t=gesto;
	float reposo=1.-foco*pulso(t,.5,.58);
	float a=mod(TIME,17.3);
	float b=mod(TIME,23.7);
	float boca=foco*(pulso(t,.39,.17)+.69*pulso(t,.60,.105))+reposo*(.5*pulso(b,14.,.41)+.24*pulso(b,14.5,.23));
	float dedo=foco*(doblar(t,.045)+.19*pulso(t,.43,.08))+reposo*.20*pulso(a,7.4,.31);
	cierre=foco*vec4(doblar(t,.30),doblar(t,.08),doblar(t,.20),doblar(t,.01));
	cierre+=reposo*.21*vec4(pulso(a,3.,.34),pulso(b,9.,.35),pulso(a,12.7,.32),pulso(b,14.3,.55));
	gesto_mano=vec4(dedo,boca,foco*doblar(t,.36)+reposo*.22*pulso(a,6.,.35),foco*sin(t*15.)*pulso(t,.52,.5));
}
void fragment(){
	vec2 p=UV;
	float labios=0.;
	float hueco=0.;
	if(pieza==19){
		// Flexión del extremo y tensión del hilo bajo la falange.
		float flex=gesto_mano.x*smoothstep(.37,.74,p.x)*(1.-smoothstep(.38,.52,p.y));
		vec2 d=p-vec2(.66,.125);
		p+=vec2(d.y,-d.x)*flex*.40;
		p.x+=.032*gesto_mano.x*smoothstep(.35,.52,p.x)*smoothstep(.45,.72,p.y);
	}else{
		// Cada falange gira hacia la palma con su propio desfase.
		vec2 d=p-vec2(.471,.61);
		float eje=d.x/max(.11,-d.y);
		float v=mix(cierre.x,cierre.y,smoothstep(-.47,-.28,eje));
		v=mix(v,cierre.z,smoothstep(-.075,.04,eje));
		v=mix(v,cierre.w,smoothstep(.31,.44,eje));
		v=mix(v,gesto_mano.z,smoothstep(.74,.93,eje));
		float altura=.395+.125*smoothstep(.53,.8,eje);
		float flex=v*smoothstep(.0,.195,altura-p.y)*smoothstep(-.94,-.65,eje);
		p+=vec2(d.x*.28,(p.y-altura)*.48)*flex;
		p.x-=.024*flex;
		float anillo=pulso(p.x,.605,.068)*pulso(p.y,.278,.060);
		p+=vec2(.004,-.009)*anillo*cierre.w;
		float pulgar=(1.-smoothstep(.09,.29,p.x))*smoothstep(.41,.51,p.y);
		p.y-=.045*pulgar*cierre.x;
		p.x-=.054*pulgar*cierre.x;
		p.x+=.021*gesto_mano.w*smoothstep(.81,.96,p.y)*smoothstep(.65,.78,p.x);
		vec2 m=p-vec2(.490,.547);
		m.y+=.045*m.x;
		float perfil=1.-smoothstep(.052,.105,abs(m.x));
		float abrir=gesto_mano.y*perfil;
		p.y-=.013*abrir*smoothstep(.0,.012,abs(m.y))*sign(m.y)*pulso(m.y,0.,.074);
		labios=1.-smoothstep(.62,1.,length(m*vec2(9.8,24.)));
		hueco=1.-smoothstep(.0,.004,abs(m.y)-.010*abrir);
		hueco*=perfil*smoothstep(.0,.22,abrir);
	}
	vec4 c=texture(TEXTURE,clamp(p,vec2(0.),vec2(1.)));
	c.rgb*=mix(vec3(1.),vec3(.73,.59,.64),labios);
	c.rgb=mix(c.rgb,vec3(.065,.018,.016),hueco);
	if(any(lessThan(p,vec2(0.)))||any(greaterThan(p,vec2(1.))))c.a=0.;
	COLOR=c*tinta;
}
