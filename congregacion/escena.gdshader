shader_type canvas_item;
uniform float t;
uniform float fuerza;
uniform float fase;
uniform float apertura;
uniform float conjuro;
uniform float golpe;
uniform float alzar;
uniform float ceniza=0.;
float grano(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float fibra(vec2 p){
	vec2 k=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(grano(k),grano(k+vec2(1.,0.)),f.x),mix(grano(k+vec2(0.,1.)),grano(k+1.),f.x),f.y);
}
varying vec2 lienzo;
void vertex(){
	vec2 p=VERTEX;
	float x=p.x/887.,y=p.y/887.;
	float capa=smoothstep(.72,.96,x);
	float aire=sin(14.*x-2.6*t+3.*y)+.43*sin(26.*x-4.*t+11.*y);
	float respiracion=sin(t*1.85);
	// El tejido vuela por encima de las manos. La silueta inferior permanece íntegra.
	float hombros=1.-smoothstep(.41,.78,y);
	float alto=1.-smoothstep(.19,.53,y);
	vec2 delta=vec2(4.*respiracion-18.*fuerza+10.*conjuro-12.*golpe,6.*cos(t*2.)+15.*fuerza-9.*conjuro+14.*golpe);
	VERTEX+=hombros*delta+vec2(8.,7.)*aire*capa*(1.-smoothstep(.65,.9,y));
	VERTEX.y+=fase*198.*max(0.,1.-y/.68)+alto*(3.8*aire+52.*apertura);
	VERTEX.x+=alto*8.*sin(t*2.26+13.*y)*fase;
	// Un solo atlas visible. Los antebrazos comparten la misma trayectoria de apoyo.
	float brazo=smoothstep(.39,.62,y);
	float derecha=smoothstep(.23,.44,x)*(1.-smoothstep(.73,.87,x));
	float izquierda=1.-smoothstep(.13,.25,x);
	float mano=smoothstep(.6,.84,y);
	float turno=sin(1.8*t);
	float apoyo=pow(max(0.,turno),4.)*izquierda+pow(max(0.,-turno),4.)*derecha;
	VERTEX.x+=brazo*(derecha*mix(45.,94.,mano)+izquierda*5.)*apertura;
	VERTEX.y+=brazo*derecha*apertura*mix(-42.,16.,mano);
	VERTEX.y-=brazo*mano*(apoyo*9.+13.*(conjuro*derecha+golpe*izquierda));
	if(ceniza>0.){
		float suelto=smoothstep(.06,.72,ceniza)*(1.-smoothstep(.6,.98,y));
		VERTEX+=vec2(37.*sin(x*24.+t*3.+y*9.),-98.-42.*aire)*suelto;
	}
	lienzo=(VERTEX-vec2(0.,fase*14.))/887.;
}
void fragment(){
	float cambio=apertura+fase;
	if (cambio>.0 && cambio<1.){
		float borde=1.31-cambio*1.69+.042*sin(lienzo.x*17.+lienzo.y*9.)+.024*cos(lienzo.x*31.-lienzo.y*23.);
		float frente=lienzo.y-borde;
		float mascara=smoothstep(-.118,.118,frente);
		COLOR.a*=fase>.5 ? mascara : 1.-mascara;
		float sombra=exp(-abs(frente)*9.);
		COLOR.rgb*=1.-sombra*.74;
		COLOR.rgb+=vec3(.65,.33,.045)*max(0.,sin(lienzo.x*55.+t))*exp(-abs(frente-.053)*129.);
	}
	COLOR.rgb*=1.+.026*sin(UV.x*42.+UV.y*24.-t*2.6)+fuerza*.105;
	if(ceniza>0.){
		// El tejido cede primero junto al hueco y se separa siguiendo la trama.
		vec2 p=lienzo-vec2(.35,.55);
		float veta=fibra(lienzo*vec2(9.,14.));
		float hilo=fibra(lienzo*vec2(33.,94.)+veta*4.);
		float polvo=grano(floor(lienzo*440.));
		float radio=length(p*vec2(.94,1.1));
		float umbral=radio+.17*veta+.097*hilo+.035*polvo+.1*smoothstep(.62,.98,lienzo.y);
		float borde=umbral-1.38*ceniza;
		COLOR.a*=smoothstep(-.016,.008,borde);
		COLOR.rgb*=.2+.8*smoothstep(.016,.126,borde);
		COLOR.rgb+=vec3(1.45,.77,.19)*(1.-smoothstep(.0,.025,abs(borde)))*(.38+hilo);
	}
}
