shader_type canvas_item;
render_mode unshaded;
uniform sampler2D pantalla : hint_screen_texture,filter_linear,repeat_disable;
uniform vec3 origen;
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

// Ascua alargada, con deriva independiente en cada corriente.
float ascua(vec2 p,float t,float escala){
	vec2 g=p*vec2(23.,11.)*escala;
	g.y+=t*8.*escala;
	g.x+=.4*sin(g.y*.63+t*2.);
	vec2 id=floor(g);
	float r=sal(id);
	vec2 d=fract(g)-.2-.6*vec2(sal(id+41.),sal(id-13.));
	float l=length(d);
	return step(.42,r)*(.6+.4*sin(t*14.+r*50.))*(1.-smoothstep(.009,.066*r+.013,l)+.22*exp(-14.*l));
}

float trazo(vec2 p,vec2 a,vec2 b){
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}

// Sellos rotos en la corriente de aire.
float sello(vec2 p,float tipo){
	float d=trazo(p,vec2(.04,-.93),vec2(-.03,.95));
	float aro=abs(length(p)-.49);
	if(tipo<.35){
		d=min(d,max(aro,-p.y-.16));
		d=min(d,trazo(p,vec2(-.37,-.54),vec2(.32,-.65)));
	}else if(tipo<.68){
		d=min(d,trazo(abs(p),vec2(.02,.32),vec2(.44,.73)));
		d=min(d,abs(length(p)-.21));
	}else{
		d=min(d,max(aro,p.x-.35));
		d=min(d,trazo(p,vec2(-.48,.53),vec2(.56,-.56)));
	}
	d=min(d,length(p-vec2(.01,-.95))-.055);
	return 1.-smoothstep(.014,.055,d)+.27*exp(-9.*d);
}

void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 ratio=vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	vec2 p=uv*ratio;
	float t=cierre;
	float viaje=abriendo?1.+.47*(1.-t):t;
	float fuerza=smoothstep(0.,.08,t)*(1.-smoothstep(.39,.82,t));
	vec2 sacudida=vec2(sin(reloj*83.)+.42*sin(reloj*131.),sin(reloj*69.)+.5*cos(reloj*105.));
	vec2 toma=uv;
	if(!abriendo){
		toma=mix(uv,origen.xy,.135*smoothstep(0.,.68,t))+.0037*fuerza*sacudida/ratio;
	}
	vec2 q=p*vec2(7.,3.)+vec2(0.,reloj*2.9);
	float humo=polvo(q);
	q.x+=1.35*humo+.38*polvo(q*2.7);
	float ruido=.38*humo+.32*polvo(q*2.3)+.19*polvo(q*5.2)+.08*polvo(q*11.)+.03*polvo(q*28.);
	float grano=sal(floor(FRAGCOORD.xy)+floor(reloj*17.));
	// El frente quema el mapa de abajo arriba. El rescoldo deja ver la batalla.
	float borde=uv.y+1.81*viaje-1.34+(ruido-.5)*.82+.06*abs(uv.x-.5);
	float lengua=polvo(q*vec2(4.4,1.6)+vec2(ruido*5.,reloj));
	float mecha=borde+.14*(lengua-.5);
	float fuego=exp(-abs(mecha)*9.)*(.19+.86*lengua+.32*ruido);
	fuego*=.61+.39*smoothstep(-.12,.04,borde);
	float carbon=smoothstep(-.06,.105,borde);
	if(abriendo){
		carbon=smoothstep(-.16,.15,1.42*t-uv.y-.21+(ruido-.5)*.39);
		fuego+=.16*carbon*(1.-carbon);
	}
	float peso=smoothstep(0.,.12,t);
	carbon=mix(carbon,1.,smoothstep(.90,1.,t))*peso;
	vec3 fondo=texture(pantalla,toma+vec2((ruido-.5)*.029*fuego*peso,0.)).rgb;
	vec3 oro=vec3(1.,.71,.17);
	vec3 luz=vec3(1.,.92,.53);
	vec3 tinta=vec3(.016,.012,.009)+vec3(.082,.058,.019)*ruido*ruido;
	vec3 color=mix(fondo,tinta,carbon);
	float chispa=ascua(p,reloj,1.)+ascua(p+3.,reloj*.7,1.85);
	float calor=exp(-abs(borde)*3.7);
	color+=peso*(oro*(fuego*.76+calor*.12)+luz*fuego*fuego*.57)*(.74+.34*grano);
	color+=luz*chispa*peso*(.23+2.25*calor)*smoothstep(-.66,-.12,borde);
	float columna=floor(uv.x*7.);
	float azar=sal(vec2(columna,8.));
	vec2 centro=vec2((columna+.31+.38*azar+.07*sin(reloj*4.+columna))/7.,1.16+.51*sal(vec2(columna,2.))-viaje*1.53);
	vec2 d=(uv-centro)*ratio/(.046+.053*azar);
	float a=.61*(azar-.5)+.13*sin(columna+reloj*3.);
	d=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*d;
	float signo=sello(d+.036*(ruido-.5)+.014*(grano-.5),fract(columna*.42+.19));
	color+=luz*signo*(.26+.63*grano)*smoothstep(.15,.56,lengua+.16)*smoothstep(.1,.39,viaje)*(1.-smoothstep(.85,1.22,viaje));
	COLOR=vec4(color,1.);
}
