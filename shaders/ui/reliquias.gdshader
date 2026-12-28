shader_type canvas_item;
uniform int pieza;
uniform float foco=0.;
uniform float gesto=0.;
uniform bool combate=false;
varying vec4 tinta;
void vertex(){tinta=COLOR;}
float campana(float t,float centro,float ancho){
	float d=(t-centro)/ancho;
	return exp(-d*d);
}
vec2 gira(vec2 p,vec2 eje,float a){
	return eje+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(p-eje);
}
void fragment(){
	vec2 p=UV;
	float t=gesto;
	float u=foco*smoothstep(.0,.08,t)*(1.-smoothstep(.78,1.,t));
	float onda=sin(t*13.)*u;
	float latido=campana(t,.28,.10)+campana(t,.625,.093);
	float luz=0.;
	vec3 color=vec3(1.,.69,.32);
	if(pieza==0){
		// El nudillo cede, la aguja atraviesa el hilo y el encaje se tensa.
		float punto=u*(combate ? campana(t,.37,.15) : latido);
		float aguja=1.-smoothstep(.017,.093,abs(p.y-.50));
		p=gira(p,vec2(.417,.465),-.082*punto*(1.-smoothstep(.22,.49,p.y)));
		p.x+=aguja*.046*punto;
		p.y+=.019*punto*smoothstep(.59,.88,p.y);
		p.x+=.009*onda*smoothstep(.69,.94,p.y);
		luz=punto*campana(p.y,.746,.047)*campana(p.x,.46,.08);
		color=vec3(1.,.13,.07);
	}else if(pieza==1){
		p.x+=.024*onda*campana(p.x,.586,.12)*smoothstep(.4,.67,p.y);
		p.y-=.022*u*campana(t,.29,.04);
	}else if(pieza==2 || pieza==3){
		p.x+=.018*u*sin(p.y*10.+t*16.)*(1.-smoothstep(.01,.64,p.y));
		color=vec3(1.,.32,.04);
		luz=u*(.7+.26*sin(t*23.))*(pieza==2 ? 1.-smoothstep(.0,.36,p.y) : campana(p.x,.713,.092)*campana(p.y,.27,.106));
	}else if(pieza==4){
		p=gira(p,vec2(.48,.51),.12*onda);
		p.x+=.017*u*sin(11.*p.y+t*8.)*smoothstep(.6,.89,p.y);
	}else if(pieza==5){
		float ojo=length((p-vec2(.55,.344))*vec2(1.,1.5));
		p.x+=.032*onda*(1.-smoothstep(.04,.12,ojo));
		color=vec3(.33,.68,.95);
		luz=u*campana(ojo,.048,.032);
	}else if(pieza==6){
		p=gira(p,vec2(.51,.12),.16*onda);
		p.x+=.09*onda*smoothstep(.78,.96,p.y);
	}else if(pieza==8){
		p.x-=.042*u*campana(p.y,.49,.072);
	}else if(pieza==9){
		p.x+=.015*onda*sin(p.y*12.)*smoothstep(.50,.87,p.y);
	}else if(pieza==10){
		luz=u*campana(p.x,.48,.14)*campana(p.y,.39,.18);
	}else if(pieza==12){
		luz=u*campana(p.x,.406,.073)*campana(p.y,.545,.053);
	}else if(pieza==13 || pieza==15){
		p.x+=.012*sin(p.y*7.+t*8.)*u;
		color=pieza==15 ? vec3(.96,.12,.06) : color;
		luz=pieza==15 ? u*latido*campana(p.x,.5,.19) : 0.;
	}else if(pieza==16){
		p.x+=.023*onda*(1.-smoothstep(.02,.82,p.y));
	}else if(pieza==17){
		luz=u*campana(p.x,.48,.22)*campana(p.y,.29,.16);
	}else if(pieza==18){
		p.y+=.016*u*sin(t*12.+p.x*9.)*campana(p.y,.45,.18);
		color=vec3(.89,.18,.10);
	}
	vec4 c=texture(TEXTURE,p);
	if(any(lessThan(p,vec2(0.)))||any(greaterThan(p,vec2(1.))))c.a=0.;
	float brillo=campana(p.x+.31*p.y,1.62*t-.11,.088)*u;
	c.rgb+=color*(.31*brillo+.48*luz+float(combate)*.26*u);
	COLOR=c*tinta;
}
