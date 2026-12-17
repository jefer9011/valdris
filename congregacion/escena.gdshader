shader_type canvas_item;
uniform float t;
uniform float fuerza;
uniform float fase;
uniform float apertura;
uniform float conjuro;
uniform float golpe;
uniform float alzar;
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
}
