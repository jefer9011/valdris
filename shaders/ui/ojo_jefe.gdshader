shader_type canvas_item;
render_mode unshaded;
uniform float atencion=0.;
uniform float alarma=0.;
uniform float reloj=0.;
uniform float llanto=0.;
varying vec4 tinta;
void vertex(){tinta=COLOR;}

void fragment(){
	vec2 uv=UV;
	float x=uv.x-.502;
	float y=uv.y-.454;
	float fuerza=1.-smoothstep(.04,.48,abs(x));
	// Levantar primero el párpado superior y retener la comisura.
	float abrir=.86+.105*atencion+alarma*(y<0.?.44:.28);
	float peso=fuerza*(1.-smoothstep(.19,.415,abs(y)));
	vec2 q=uv;
	q.y=mix(uv.y,.454+y/abrir,peso);
	vec4 base=texture(TEXTURE,q);
	float centro=.451+.036*pow(abs(x)*2.,1.4);
	float alto=.212*(1.-pow(min(1.,abs(x)/.414),1.64));
	float dentro=1.-smoothstep(alto-.015,alto+.009,abs(q.y-centro));
	dentro*=1.-smoothstep(.22,.32,abs(x));
	// Prolongar las venas laterales por la esclerótica, incluso sin iris.
	vec2 vena=vec2(.777+.042*sin(24.*x+7.*q.y)+.011*cos(47.*q.y),.466+.46*(q.y-.45)+.012*sin(38.*x));
	vec3 rojo=texture(TEXTURE,vena).rgb;
	float globo=1.-smoothstep(.01,.253,length(vec2(x,q.y-centro)));
	vec3 blanco=mix(vec3(.36,.033,.024),vec3(.91,.71,.52),globo)*(.55+.76*rojo.r);
	blanco+=.21*rojo;
	blanco+=vec3(.41,.29,.20)*exp(-length((q-vec2(.554,.36))*vec2(.58,1.))*44.);
	// Entrada desde la cuenca y dos movimientos cortos de fijación.
	float mirar=smoothstep(.04,1.,atencion);
	float ciclo=mod(reloj,4.8);
	float lado=.056*(smoothstep(.91,1.04,ciclo)-smoothstep(1.65,1.79,ciclo))-.06*(smoothstep(2.54,2.69,ciclo)-smoothstep(3.26,3.38,ciclo));
	vec2 pos=vec2(.502+lado*(1.-alarma),.451-.436*(1.-mirar)+.025*sin(atencion*PI)*atencion);
	vec2 iris=(q-pos)/( .85+.12*alarma );
	float radio=length(iris);
	vec2 muestra=iris;
	// Redistribución monótona para estrechar la pupila sin plegar las fibras.
	float presion=.32+.21*sin(4.2*reloj)+.38*alarma;
	muestra.x*=1.+presion*pow(max(0.,1.-abs(iris.x)/.215),3.);
	vec3 fuego=texture(TEXTURE,vec2(.502,.451)+muestra).rgb;
	fuego*=.93+.23*alarma;
	float pupila=(1.-smoothstep(.008,.018,abs(iris.x)+.015*pow(abs(iris.y)/.19,2.)));
	fuego=mix(fuego,vec3(.022,.004,.001),pupila*.9);
	float disco=1.-smoothstep(.198,.217,radio);
	vec3 esfera=mix(blanco,fuego,disco);
	esfera*=.35+.65*smoothstep(-.005,.067,alto-abs(q.y-centro));
	base.rgb=mix(base.rgb,esfera,dentro);
	if(abs(x)<.053 && q.y>.749)base.a=0.;
	// El hilo de sangre se estrecha antes de soltarse.
	float gota=smoothstep(.0,.34,llanto)*(1.-smoothstep(.82,1.,llanto));
	float cae=pow(smoothstep(.59,1.,llanto),2.);
	float raiz=.706+.05*alarma;
	float extremo=raiz+.048+.078*smoothstep(.0,.61,llanto);
	float r=.039*gota;
	vec2 sangre=vec2(x+.004,uv.y-extremo-.225*cae);
	float cuello=.017*gota*(1.-smoothstep(.58,.76,llanto));
	float tallo=max(abs(sangre.x+.004*sin(uv.y*54.))-cuello,max(raiz-uv.y,uv.y-extremo));
	float dist=min(length(sangre*vec2(1.,.80))-r,tallo);
	float mancha=(1.-smoothstep(-.004,.006,dist))*smoothstep(.01,.12,gota);
	vec3 carmin=vec3(.89,.024,.019)*(.43+.57*smoothstep(-.03,.023,sangre.x));
	carmin+=vec3(1.,.69,.56)*exp(-length(sangre-vec2(.012,-.014))*104.);
	base.rgb=mix(base.rgb,carmin,mancha);
	base.a=max(base.a,mancha);
	COLOR=base*tinta;
}
