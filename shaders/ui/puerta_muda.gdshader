shader_type canvas_item;
uniform float foco = 0.;
uniform float gesto = 0.;
uniform float cierre = 0.;
varying vec4 tint;
void vertex(){tint=COLOR;}

float vocal(float t, float demora){
	float u=t-demora;
	return smoothstep(0.,.27,u)*(1.-smoothstep(2.08,2.68,u))*(.5+.5*sin(6.7*u-1.1));
}

void fragment(){
	vec2 p=UV*1254.;
	float t=gesto;
	float golpe=smoothstep(.20,.28,cierre);
	float canto=foco*(1.-golpe);
	float giro=.095*canto*smoothstep(.11,.55,t)*(1.-smoothstep(2.24,2.83,t));
	giro+=.026*canto*sin(14.*t)*exp(-1.4*t);
	giro+=.155*golpe+.042*sin(30.*(cierre-.28))*golpe*(1.-smoothstep(.28,.68,cierre));
	// Giro alrededor de la rotura. La cinta sigue al ojo de la llave.
	vec2 eje=vec2(542.,781.);
	float llave=smoothstep(544.,711.,p.x)*smoothstep(696.,811.,p.y);
	float a=giro*llave;
	vec2 q=eje+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(p-eje);
	q.x+=smoothstep(934.,1220.,q.y)*sin(8.*t-.006*q.y)*16.*canto*smoothstep(0.,.6,t)*(1.-smoothstep(2.55,3.27,t));
	float volumen=vocal(t,.01)*canto;
	vec2 labio=(q-vec2(550.,568.))/vec2(83.,76.);
	float zona=1.-smoothstep(.68,1.14,length(labio));
	q.y-=zona*(q.y-568.)*(.58*volumen-.24*canto);
	q.x+=zona*labio.x*8.*volumen;
	// Dos hileras de tres cantores, con entradas distintas para cada talla.
	vec2 bocas[6]=vec2[6](vec2(366.,407.),vec2(373.,566.),vec2(380.,722.),vec2(737.,364.),vec2(745.,533.),vec2(750.,679.));
	float demoras[6]=float[6](.08,.31,.17,.24,.05,.38);
	float aliento=0.;
	for(int i=0;i<6;i++){
		vec2 d=p-bocas[i];
		float v=vocal(t,demoras[i])*canto;
		float cara=1.-smoothstep(10.,41.,length(d));
		q.y-=cara*v*(4.+clamp(d.y,-7.,9.)*.69);
		aliento+=cara*v;
	}
	vec4 c=texture(TEXTURE,q/1254.);
	c.rgb*=1.+.54*aliento+.23*volumen*zona;
	// La hoja de hierro cae sobre el hueco de la cerradura.
	float borde=abs(p.x-550.)-mix(82.,51.,smoothstep(560.,683.,p.y));
	float hueco=(1.-smoothstep(-6.,3.,borde))*smoothstep(362.,465.,p.y)*(1.-smoothstep(707.,754.,p.y));
	float hoja=mix(342.,760.,golpe);
	c.rgb=mix(c.rgb,vec3(.073,.066,.075)+.28*exp(-abs(p.y-hoja)*.14),hueco*step(p.y,hoja));
	c.rgb+=vec3(.57,.48,.32)*sin(3.14159*golpe);
	COLOR=c*tint;
}
