shader_type canvas_item;
uniform bool quemar=false;
render_mode unshaded;
uniform float cierre;
uniform float reloj;
uniform bool abriendo=false;

float sal(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float polvo(vec2 p){
	vec2 i=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(sal(i),sal(i+vec2(1.,0.)),u.x),mix(sal(i+vec2(0.,1.)),sal(i+1.),u.x),u.y);
}

uniform vec2 origen;

// Corrientes oblicuas. Los copos cercanos cruzan antes y desenfocan.
float brasas(vec2 p,float escala,float velocidad){
	vec2 g=(p+vec2(-.51,.72)*velocidad*reloj)*escala;
	vec2 id=floor(g);
	float r=sal(id);
	vec2 d=fract(g)-.5-.51*(vec2(sal(id+8.),sal(id-7.))-.5);
	d.x+=.077*sin(reloj*3.+r*39.);
	d.y+=.06*cos(reloj*2.+r*66.);
	d=vec2(dot(d,vec2(.8,.6)),dot(d,vec2(-.6,.8))*.48);
	float l=length(d)/(.43+r);
	return smoothstep(.44,.86,r)*(.65+.35*sin(reloj*5.+r*15.))*(1.-smoothstep(.006,.031,l)+.31*exp(-l*18.));
}

void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 aspect=vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	vec2 p=uv*aspect;
	float t=cierre;
	float tiempo=abriendo?1.+.58*(1.-t):t;
	float aire=smoothstep(0.,.3,t);
	vec2 deriva=vec2(-.21,.32)*reloj;
	vec2 q=(p+deriva)*2.45;
	float base=polvo(q);
	q+=vec2(polvo(q+4.7),base)*1.38;
	float nube=.46*base+.3*polvo(q*2.)+.16*polvo(q*4.)+.08*polvo(q*9.);
	float diagonal=uv.y-.42*uv.x;
	float paso=diagonal+2.31*tiempo-1.39;
	float velo=paso+.83*(nube-.5);
	float opacidad=smoothstep(-.24,.22,velo);
	if(abriendo){
		opacidad=1.-smoothstep(-.37,.36,diagonal+2.32*(1.-t)-1.48+.91*(nube-.5));
	}
	opacidad=mix(opacidad,1.,smoothstep(.91,1.,t))*aire;
	vec2 b=(p+deriva*1.43)*vec2(6.,2.4);
	b.x+=1.65*polvo(b)+.52*polvo(b*2.1);
	float ondula=.61*polvo(b*1.9)+.28*polvo(b*4.)+.11*polvo(b*7.);
	float llama=paso+.67*(ondula-.5)+.35*(nube-.5);
	float calor=exp(-abs(llama)*4.3)*(.45+ondula)*aire;
	float lengua=smoothstep(-.105,.06,llama)*(1.-smoothstep(.065,.37,llama))*ondula*aire;
	float chispa=brasas(p,13.,.51)+brasas(p+17.,7.,.78)+.56*brasas(p+6.,3.7,1.);
	float foco=exp(-length((uv-origen)*aspect)*6.)*sin(3.14159*t)*float(!abriendo);
	float luz=aire*chispa*(.27+.8*exp(-abs(velo)*1.6))+.33*foco;
	vec3 humo=mix(vec3(.083,.048,.039),vec3(.47,.286,.173),smoothstep(.13,.95,nube));
	humo+=vec3(.19,.07,.02)*uv.y*t;
	humo+=.028*(sal(floor(FRAGCOORD.xy))-.5);
	vec3 fuego=vec3(1.,.387,.095)*calor+vec3(1.,.73,.29)*lengua;
	float a=max(opacidad,clamp(calor+lengua+luz,0.,1.));
	vec3 mezcla=humo*opacidad+fuego+luz*vec3(1.,.69,.32);
	COLOR=vec4(mezcla/max(.001,a),a);
	if(abriendo && quemar){
		float progreso=1.-t;
		float rugoso=.19*(polvo(p*7.)-.5)+.081*(polvo(p*22.)-.5)+.031*(polvo(p*72.)-.5);
		float frente=length((uv-vec2(.48,.53))*aspect)+rugoso-mix(-.08,1.28,progreso);
		float carbon=smoothstep(.003,.092,frente);
		float ascua=exp(-abs(frente)*105.)*(.68+.58*ondula);
		float rescoldo=exp(-abs(frente-.022)*29.)*ondula;
		vec3 papel=humo*(.22+.78*carbon)+vec3(1.,.64,.22)*ascua+vec3(.93,.24,.036)*rescoldo;
		float motas=chispa*exp(-abs(frente)*3.)*aire;
		float op=max(smoothstep(-.012,.001,frente),motas);
		COLOR=mix(COLOR,vec4(papel+vec3(1.,.57,.21)*motas,op*aire),smoothstep(0.,.08,progreso));
	}
}
