shader_type canvas_item;
render_mode unshaded;
uniform sampler2D anterior : filter_linear, repeat_disable;
uniform sampler2D siguiente : filter_linear, repeat_disable;
uniform float avance=0.;
uniform float sentido=1.;
uniform bool movil=false;
uniform bool tapa=false;
uniform bool hojas=false;
uniform vec2 tam;
varying float relieve;
varying float luz;
varying float giro;

void vertex(){
	float u=UV.x;
	float v=UV.y;
	float alza=sin(PI*avance);
	// La punta inferior inicia el giro. El pliego conserva la longitud de su arco.
	float ang=PI*avance+alza*(v-.48)*(tapa ? .025 : .32);
	float curva=.001+alza*(tapa ? .035 : .81);
	float inicio=ang-curva*.5;
	float local=inicio+curva*u;
	float x=(sin(local)-sin(inicio))/curva;
	float z=(cos(inicio)-cos(local))/curva;
	float perspectiva=1.+.12*z;
	vec2 hoja=vec2(.5+sentido*.5*x*perspectiva,.5+(v-.5)*perspectiva-.032*z);
	VERTEX=mix(UV,hoja,float(movil))*tam;
	relieve=z;
	luz=cos(local);
	giro=alza;
}

float mota(vec2 p){
	return fract(52.982*fract(dot(p,vec2(.06711,.005837))));
}
float piel(vec2 p){
	vec2 i=floor(p);
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(mota(i),mota(i+vec2(1,0)),f.x),mix(mota(i+vec2(0,1)),mota(i+vec2(1,1)),f.x),f.y);
}

void fragment(){
	vec2 frente=vec2(.5+.5*sentido*UV.x,UV.y);
	vec2 dorso=vec2(1.-frente.x,UV.y);
	float reves=step(luz,0.);
	float lado=step(0.,(UV.x-.5)*sentido);
	vec4 a=texture(anterior,mix(UV,frente,float(movil)));
	vec4 b=texture(siguiente,mix(UV,dorso,float(movil)));
	vec4 tinta=mix(a,b,mix(lado,reves,float(movil)));
	float lomo=mix(abs(UV.x-.5)*2.,UV.x,float(movil));
	float sombra=1.-giro*(.27+.48*exp(-lomo*6.));
	float brillo=1.-.38*giro*(1.-abs(luz))+.10*relieve;
	vec3 papel=vec3(.056,.042,.044)+giro*vec3(.082,.054,.022);
	vec3 tono=tinta.rgb+papel*(1.-tinta.a);
	float canto=1.-smoothstep(.001,.005,min(1.-UV.x,min(UV.y,1.-UV.y)));
	tono*=mix(sombra,brillo,float(movil));
	tono+=float(movil)*giro*(vec3(.16,.103,.048)*pow(max(0.,1.-abs(luz-.38)),5.)+canto*vec3(.61,.43,.20));
	float opacidad=1.;
	if(tapa||hojas){
		if(!movil)opacidad=lado;
		if(hojas)tono=vec3(.32,.23,.135)*brillo+vec3(.34,.24,.11)*canto;
		if(tapa && movil && reves<.5){
			vec2 fibra=frente*tam;
			float grano=mota(floor(fibra));
			float veta=piel(fibra*vec2(.21,.34))-.5;
			float desgaste=piel(fibra*.021)-.5;
			float metal=smoothstep(.28,.54,tinta.r);
			float reflejo=1.-smoothstep(.0,.21,abs(UV.x+.22*UV.y-.14-avance*2.3));
			tono+=(grano-.5)*.081+veta*.062+desgaste*.054;
			tono*=.92+.08*UV.y+.14*reflejo;
			tono+=vec3(1.,.84,.49)*metal*reflejo*.29;
			tono*=1.-.22*smoothstep(.28,.71,length(UV-.5));
		}
		if(!movil || reves>.5)tono=mix(tono,vec3(.026,.022,.028),.65*(1.-tinta.a)*(1.-giro));
	}
	COLOR=vec4(tono,opacidad*COLOR.a);
}
