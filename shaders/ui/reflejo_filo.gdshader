shader_type canvas_item;
render_mode unshaded;
uniform sampler2D pantalla : hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D metal : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D lamina : source_color,filter_linear,repeat_disable;
uniform vec3 origen;
uniform bool pintado;
uniform bool abriendo=false;
uniform float cierre;
uniform float reloj;
uniform float pulso;

float veta(vec2 p){
	return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));
}

// Ruido continuo en las coordenadas de la hoja. Las fibras siguen al ojo.
float semilla(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

float grana(vec2 p){
	vec2 a=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(semilla(a),semilla(a+vec2(1.,0.)),f.x),
		mix(semilla(a+vec2(0.,1.)),semilla(a+vec2(1.)),f.x),f.y);
}

float relieve(vec2 p){
	return .54*grana(p)+.28*grana(p*2.13)+.13*grana(p*4.39)+.05*grana(p*8.7);
}

float nervio(vec2 p,float fase,float aa){
	float senda=sin(p.x*.47+fase)*1.35+sin(p.x*1.92+fase)*.31+
		.31*(relieve(p*vec2(2.1,.2))-.5)+.29*sin(p.x*.88+fase);
	float dist=abs(p.y-senda);
	return (1.-smoothstep(.0,.045+aa,dist))*.67+exp(-dist*5.)*.33;
}

// A escala de primer plano, el acero y el borde de los párpados tienen
// su propio relieve. El grabado original se conserva en el plano general.
vec3 grabado(vec3 base,vec2 q,float borde,float aa,float detalle){
	vec2 p=vec2(q.x,q.y-.21*q.x+1.45);
	float lado=sign(p.y);
	float m=relieve(q*.68);
	float raspa=grana(p*vec2(.57,13.)+m*.64);
	float poro=grana(mat2(vec2(.81,.586),vec2(-.586,.81))*q*15.);
	float surco=borde+.38*(m-.5)+.045*(poro-.5);
	float lomo=surco-1.15-.23*sin(.62*p.x);
	float pliegue=lomo-2.4-.68*sin(.36*p.x+lado);
	float peso=1.-smoothstep(6.,12.,surco);
	vec3 acero=mix(base,vec3(.36,.267,.206)*(.56+m),.44*peso);
	acero*=.77+.37*raspa+.16*(poro-.5);
	acero*=1.-.48*exp(-abs(pliegue)*2.)*peso;
	acero+=vec3(.35,.26,.17)*exp(-abs(pliegue-.3)*4.)*peso*(.27+m);
	acero*=1.-.91*exp(-abs(surco)*1.17);
	acero+=vec3(.66,.52,.35)*exp(-abs(lomo)*3.5)*(.35+m)*(.64-.32*lado);
	acero+=vec3(.41,.29,.16)*exp(-abs(surco-.34)*7.)*(.28+raspa);
	vec3 hueso=mix(vec3(.26,.143,.087),vec3(.87,.68,.46),.35+.6*m);
	hueso*=.966+.074*poro;
	float vena=nervio(p,.7,aa)+.65*nervio(p+vec2(0.,2.6),3.4,aa)+.55*nervio(p-vec2(0.,2.1),1.7,aa);
	hueso*=1.-vec3(.23,.54,.6)*vena*smoothstep(9.,18.,abs(p.x));
	hueso*=smoothstep(-.05,5.3,-surco)*.92+.08;
	hueso*=.67+.33*smoothstep(-5.,2.,p.y);
	hueso+=vec3(.53,.39,.28)*exp(-abs(surco+.43)*6.)*smoothstep(.2,3.,p.y)*(.36+m);
	float zona=(1.-smoothstep(19.,29.,abs(p.x)))*(1.-smoothstep(12.,17.,abs(p.y)));
	return mix(base,mix(hueso,acero,smoothstep(-.14-aa,.1+aa,surco)),detalle*zona);
}

void fragment(){
	float t=abriendo?1.:cierre;
	float paso=abriendo?1.-cierre:0.;
	float ratio=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
	// Pasamos del ojo del visor al detalle del grabado en la misma proyección.
	vec2 eje=mix(origen.xy,vec2(.5),smoothstep(0.,.58,t));
	float avance=smoothstep(0.,.94,t);
	float fin=min(1.,ratio/1.63)/41.;
	float escala=origen.z*pow(fin/origen.z,avance);
	vec2 mapa=origen.xy+(UV-eje)*origen.z/escala;
	float dilata=smoothstep(.0,.84,paso);
	vec2 q=(UV-eje)*vec2(1.,1./ratio)/(escala*(1.+2.46*dilata));
	vec3 mundo=textureLod(pantalla,mapa,0.).rgb;
	mundo*=1.-smoothstep(.06,.38,t)*smoothstep(61.,129.,q.y);
	vec2 pixel=1./vec2(textureSize(metal,0));
	vec4 acero=textureLod(metal,(vec2(200.,246.)+clamp(q,vec2(-93.,-236.),vec2(453.,200.)))*pixel,0.);
	float ancho=1.-smoothstep(90.,94.,-q.x);
	float sombra=1.-smoothstep(.23,.64,t);
	vec3 base=mix(mundo,acero.rgb*vec3(1.13,1.07,1.),acero.a*ancho*smoothstep(.16,.42,t));
	base*=mix(.15,1.,max(sombra,1.-smoothstep(13.,48.,length(q))));
	// Córnea convexa. El reborde de bronce queda bajo ambos párpados.
	vec2 d=q/10.;
	float radio=length(d);
	float ang=atan(d.y,d.x+.000001);
	float borde=abs(q.y-.21*q.x+1.45)-10.*(1.-pow(abs(q.x)/23.,1.57));
	float aa=max(.003,fwidth(q.x));
	float detalle=smoothstep(.32,.68,t);
	base=grabado(base,q,borde,aa,detalle);
	float ojo=(1.-smoothstep(-.22-aa,.02+aa,borde))*smoothstep(.18,.43,t);
	float ruido=veta(floor(FRAGCOORD.xy))-.5;
	// Hebras radiales y criptas sin bandas discretas ni costura angular.
	vec2 eje_iris=d/max(.0001,radio);
	float torsion=.025*sin(ang*9.+radio*5.)+.009*sin(ang*32.-radio*7.);
	vec2 fibras=mat2(vec2(cos(torsion),sin(torsion)),vec2(-sin(torsion),cos(torsion)))*eje_iris;
	float gruesa=relieve(fibras*(13.+radio*1.7));
	float media=relieve(fibras*(41.+radio*3.)+gruesa);
	float fina=grana(fibras*(148.+radio*5.)+media*1.43);
	float textura=relieve(d*56.);
	float filamento=(media-.5)*.91+(fina-.5)*.42+(textura-.5)*.44;
	float variacion=gruesa*.93+.37+filamento*smoothstep(.04,.21,1./(1.+aa*29.));
	float r=radio+.028*(media-.5)+.014*(textura-.5);
	float aro=smoothstep(.38,.65,r)*(1.-smoothstep(.79,.993,r));
	vec3 iris=vec3(.026,.014,.012)+vec3(.63,.337,.127)*aro*variacion;
	iris+=vec3(.43,.24,.085)*exp(-abs(r-.879)*59.)*(.17+media);
	iris+=vec3(.41,.27,.095)*smoothstep(.69,.87,fina)*aro*gruesa;
	iris*=1.-.42*exp(-abs(r-.71-.075*(gruesa-.5))*53.);
	iris=mix(iris,base,smoothstep(.969-aa*.06,1.022+aa*.06,mix(radio,r,.32)));
	// La escena se curva en el iris y se endereza al atravesar la pupila.

	vec2 lente=d*(1.+.36*radio*radio);
	vec2 uv=.5+lente*vec2(.425,.59)+vec2(-.038,.02)*(1.-dilata);
	uv=mix(uv,UV,dilata);
	vec3 reflejo=texture(lamina,clamp(uv,.001,.999)).rgb;
	if(!pintado){
		reflejo=abriendo?textureLod(pantalla,clamp(uv,.001,.999),0.).rgb:vec3(.018,.014,.011);
	}
	float apertura=smoothstep(.42,.94,t);
	float pupila=mix(.41,.83,apertura)+.19*dilata;
	float cristal=(1.-smoothstep(pupila-.18,pupila+.06,radio))*apertura;
	// La periferia de la lente se pierde en el limbo antes del borde del lienzo.
	vec2 margen=min(uv,1.-uv);
	float reserva=mix(smoothstep(-.001,.084,min(margen.x,margen.y)),1.,smoothstep(.74,1.,dilata));
	vec3 paisaje=reflejo*reserva*mix(vec3(1.09,.97,.82),vec3(1.),dilata);
	iris=mix(iris,paisaje,cristal);
	float brillo=exp(-length((d-vec2(.32,-.36))*vec2(12.,23.)));
	brillo+=.5*exp(-length((d-vec2(.49,-.27))*vec2(31.,35.)));
	brillo+=.16*exp(-abs(radio-.81)*32.)*smoothstep(.43,.78,d.y);
	iris+=vec3(.98,.85,.6)*brillo*(1.-dilata);
	iris*=mix(.23,1.,smoothstep(-.91,-.41,d.y-.2*d.x));
	vec3 col=mix(base,iris,ojo);
	col=mix(col,paisaje,smoothstep(.61,.99,dilata));
	col+=ruido*.036*avance;
	COLOR=vec4(col,1.-smoothstep(.45,1.,paso));
}
