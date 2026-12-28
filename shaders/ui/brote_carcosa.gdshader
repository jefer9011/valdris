shader_type canvas_item;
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

varying vec3 especie;
varying float edad;
uniform vec2 tamano;
void vertex(){
	especie=COLOR.rgb;
	float hoja=step(.6,especie.b);
	edad=(cierre-especie.r)/mix(max(.01,especie.b),.19,hoja);
	if(especie.b>.6 && especie.b<.9){
		float giro=sin(reloj*3.+especie.g*20.);
		VERTEX.x+=(giro*11.+(1.-smoothstep(0.,1.32,edad))*42.*sin(especie.g*47.))*UV.y*UV.y;
		VERTEX.y+=giro*UV.y*6.;
	}
	if(abriendo && especie.b>.1 && especie.b<.9){
		vec2 centro=origen*tamano;
		VERTEX+=(VERTEX-centro)*(.13+.38*especie.g)*(1.-cierre);
	}
}
float polen(vec2 p,float z){
	vec2 q=p*z+vec2(-.06,.12)*reloj*z;
	q.x+=.24*sin(q.y*.85+reloj);
	vec2 id=floor(q);
	vec2 d=fract(q)-.22-.56*vec2(sal(id),sal(id+4.));
	float r=length(d);
	return (.6+.4*sin(4.*reloj+sal(id-5.)*44.))*(1.-smoothstep(.006,.03,r)+.32*exp(-r*17.));
}
void fragment(){
	vec2 p=SCREEN_UV*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	float grano=sal(floor(FRAGCOORD.xy));
	if(especie.b<.1){
		float n=polvo(p*6.+reloj*.21);
		float sombra=smoothstep(.07,.94,cierre+.19*(n-.5));
		COLOR=vec4(vec3(.033,.034,.017)+n*.041,max(sombra,smoothstep(.88,.99,cierre)));
	}else if(especie.b>.9){
		float bruma=polvo(p*3.+vec2(-.3,.44)*reloj);
		float motas=polen(p,16.)+.65*polen(p+2.,7.)+.42*polen(p,3.);
		float aire=smoothstep(.01,.46,cierre);
		float centro=exp(-length(SCREEN_UV-origen)*5.);
		COLOR=vec4(1.,.81,.39,aire*(.14*bruma*bruma+.12*centro+motas*(.46+bruma)*1.19));
	}else{
		float x=abs(UV.x*2.-1.);
		float t=UV.y;
		float hoja=step(.6,especie.b);
		float avance=abriendo?1.:edad;
		float ancho=smoothstep(-.01,.36,avance-t*.71+.055);
		float salida=abriendo?smoothstep(.09,.64,cierre-.34*especie.g):1.;
		float filo=ancho-x-.07*hoja*fract(17.*t+x*.6);
		if(filo<0. || avance<t || salida<=0.)discard;
		float v=especie.g;
		float veta=polvo(vec2(UV.x*17.,t*5.)+v*25.);
		float relieve=.4+.51*(1.-x)+.21*sin(UV.x*6.)+.41*(veta-.5)+.33*(grano-.5);
		vec3 color;
		if(hoja>.5){
			float vena=abs(fract((t-.24*x+.09*x*x)*10.+.09*veta)-.5);
			float red=(1.-smoothstep(.0,.065,vena))*(1.-x)*.38+.62*(1.-smoothstep(.01,.048,x));
			vec3 verde=mix(vec3(.14,.172,.089),vec3(.51,.46,.21),v);
			if(v>.941)verde=vec3(.49,.105,.071);
			color=verde*relieve+vec3(.63,.51,.27)*(red+.16*(1.-smoothstep(.0,.04,filo)));
		}else{
			float fibra=sin(53.*UV.x+veta*7.+t*37.);
			color=mix(vec3(.22,.129,.08),vec3(.62,.405,.21),v)*(relieve+.12*fibra);
		}
		COLOR=vec4(color*(.54+.77*especie.r),salida*smoothstep(.0,.048,filo));
	}
}
