shader_type canvas_item;
render_mode unshaded;
uniform sampler2D terciopelo:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D escenario:hint_screen_texture,filter_linear,repeat_disable;
uniform float cierre;
uniform float reloj;
uniform bool abriendo=false;

float grano(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float ruido(float x){
	return mix(grano(vec2(floor(x))),grano(vec2(floor(x)+1.)),smoothstep(0.,1.,fract(x)))-.5;
}
// Filo de luz blanca, estela de cobre y arañazos separados del corte.
vec3 hoja(float d,float u,float edad,float presion){
	float z=edad-u*.098;
	float curva=sin(3.14159*clamp(u,0.,1.));
	float luz=smoothstep(-.025,.003,z)*(1.-smoothstep(.023,.17,z));
	float r=abs(d)/(.30+curva*presion);
	float eco=abs(d+.045*curva+.004*sin(9.*u));
	float centro=exp(-r*162.)*4.1;
	float aureola=exp(-r*24.)*1.25+exp(-eco*570.)*.85;
	return luz*(centro*vec3(1.,.94,.81)+aureola*vec3(1.,.31,.054));
}

void fragment(){
	float t=abriendo?(1.-cierre)*1.46:0.;
	float a=t-.145;
	float b=t-.437;
	float choque=exp(-abs(a-.057)*21.)+1.35*exp(-abs(b-.063)*16.);
	vec2 uv=UV+choque*.009*vec2(sin(t*141.),sin(t*98.));
	float x=uv.x;
	float y=uv.y;
	float c=abriendo?1.:smoothstep(.62,.98,cierre);
	float peso=sin(c*3.14159);
	float borde=-.17+1.19*c+peso*(.51*pow(abs(x-.47)*2.,1.6)+.079*sin(9.*x+.8)+.023*sin(31.*x)-.19);
	float d=borde-y;
	float flecos=.008*ruido(x*90.)+.036*ruido(x*480.)+.073*pow(grano(vec2(floor(810.*x))),8.);
	vec2 q=vec2(x,y+1.02-borde);
	q.x+=.011*sin(y*7.+reloj*3.+x*21.)*peso;
	float alpha=smoothstep(-.003,.003,d+flecos);
	float h=sin(93.*x+sin(32.*x)*2.);
	float oro=exp(-abs(d-.025+.007*h)*498.)+exp(-abs(d+.007*h)*281.);
	vec3 luz=vec3(.61,.36,.13)*oro*(.76+.24*h);
	vec3 escena=vec3(0.);
	float roto=0.;
	if(abriendo){
		vec2 toma=.5+(uv-.5)*(1.-.039*choque);
		escena=texture(escenario,toma).rgb;
		// Dos barridos a contramano. La costura se abre desde el impacto.
		float desgarro=.016*ruido(x*41.)+.009*ruido(x*184.)+.006*ruido(x*631.);
		float d1=y-(1.09-1.02*x-.225*sin(3.57*x));
		float d2=y-(-.20+1.24*x+.196*sin(3.14159*x));
		float u1=a-x*.098;
		float u2=b-(1.-x)*.098;
		float avance=max(b-.047,0.);
		float fuga=avance*(.44+avance*1.37);
		float vertical=(sign(d1)+sign(d2))*.5;
		float lado=(sign(d1)-sign(d2))*.5;
		vec2 salto=vec2(lado*.99+.17*vertical,vertical*(vertical>0.?1.58:.87)+lado*.24);
		q-=salto*fuga;
		q.x+=sin(15.*y+avance*6.)*.027*fuga;
		q.y+=fuga*(x-.5)*(.5*lado-.49*vertical);
		float rasgado=desgarro*(1.+4.*min(.5,fuga));
		float labio1=abs(d1+rasgado)-.016*smoothstep(0.,.078,u1)-fuga*(1.05+.17*cos(8.*x));
		float labio2=abs(d2-rasgado)-.019*smoothstep(0.,.089,u2)-fuga*(.87+.39*sin(5.*x));
		float vano=min(mix(2.,labio1,smoothstep(-.02,.009,u1)),mix(2.,labio2,smoothstep(-.02,.009,u2)));
		roto=1.-smoothstep(-.002,.002,vano);
		luz=hoja(d1,x,a,1.)+hoja(-d2,1.-x,b,1.5);
		luz+=vec3(.98,.27,.06)*exp(-abs(vano)*135.)*(.40+.68*grano(FRAGCOORD.xy));
		float fogon=exp(-abs(a-.056)*40.)+.95*exp(-abs(b-.066)*32.);
		luz+=vec3(.40,.23,.12)*fogon;
	}
	vec3 tela=texture(terciopelo,q).rgb;
	tela*=1.06+.22*peso*h+.4*choque;
	vec3 color=mix(tela,escena,roto)+luz;
	if(abriendo)color=mix(color,escena,smoothstep(1.04,1.26,t));
	COLOR=vec4(color,abriendo?1.:alpha);
}
