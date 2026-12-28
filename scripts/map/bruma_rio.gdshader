shader_type canvas_item;
uniform float clock = 0.;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(113.1,331.7)))*14627.39);
}
float mist(vec2 p) {
	vec2 i=floor(p);
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
// La luz se calcula en la lámina, no en la hoja completa del atlas.
uniform int scene_id = 0;
uniform vec2 region = vec2(0.,1.);
uniform float echo = 0.;

float pool(vec2 p, vec2 center, vec2 radius) {
	vec2 d=(p-center)/radius;
	return exp(-dot(d,d));
}
float ember(float t){
	return .12*sin(2.4*t)+.07*sin(4.3*t)+.036*sin(10.1*t);
}
void fragment(){
	vec2 uv=vec2((UV.x-region.x)/region.y,UV.y);
	float t=clock<0.?TIME:clock;
	vec3 base=COLOR.rgb;
	float light=0.;
	vec3 gold=vec3(1.,.78,.42);
	float flicker=ember(t);
	if(scene_id>=8 && scene_id<=11 || scene_id==4){
		vec2 p=uv*vec2(3.,11.)-vec2(t*.09,.14*sin(t*.31));
		float n=mist(p)*.62+mist(p*2.3+t*.06)*.28+mist(p*5.)*.10;
		float a=scene_id==9?smoothstep(.54,.97,uv.y)*.13:(1.-smoothstep(.26,.52,uv.y))*.36;
		if(scene_id==4) a=.35*(1.-smoothstep(.42,.84,uv.y));
		base=mix(base,vec3(.62,.71,.82),smoothstep(.28,.85,n)*a);
	}
	if(scene_id==0){ // El Callador
		float sweep=.4+.25*sin(t*1.32);
		light=.52*pool(uv,vec2(sweep,.41),vec2(.058,.09))+.15*sin(t*1.5)*pool(uv,vec2(.5,.68),vec2(.41,.16));
	}else if(scene_id==1){ // Plañideras
		float folds=sin(uv.x*42.+uv.y*5.+1.6*t+sin(9.*uv.y-t));
		light=.21*folds*smoothstep(.32,.88,uv.y)+.35*pool(uv,vec2(.5+.34*sin(.91*t),.21),vec2(.12,.17));
	}else if(scene_id==2){ // Trigal
		float wind=sin(15.*uv.x+9.*uv.y-2.6*t+.7*sin(19.*uv.y-t));
		light=.21*wind*smoothstep(.53,.86,uv.x+uv.y*.58);
	}else if(scene_id==3){ // Aldea en el bronce
		light=.23*sin(t*1.7)*pool(uv,vec2(.20,.16),vec2(.35,.34));
		light+=.44*pool(uv,vec2(.56+.18*sin(uv.y*17.),fract(t*.19)),vec2(.23,.085))*smoothstep(.02,.13,base.r-base.b);
	}else if(scene_id==4){ // Pozo
		float d=length((uv-vec2(.244,.67))*vec2(1.,2.2));
		light=.22*cos(61.*d-3.*t)*exp(-6.*d);
	}else if(scene_id==5){ // Cortina del mercader
		float curtain=pool(uv,vec2(.22,.19),vec2(.25,.21));
		light=(.07+1.8*flicker-.41*pool(uv,vec2(.26+.145*sin(t*1.25),.20),vec2(.055,.26)))*curtain;
		base+=gold*.075*curtain*(.65+.34*sin(t*1.8));
	}else if(scene_id==6){ // Huesos
		vec2 spot=vec2(.17,.45);
		float a=fract(t*.18);
		if(a>.33)spot=vec2(.34,.36);
		if(a>.66)spot=vec2(.78,.83);
		light=.59*pow(sin(9.424778*a),2.)*pool(uv,spot,vec2(.145,.095));
	}else if(scene_id==7){ // Luz de candilejas
		float cut=uv.x+.52*uv.y;
		light=.44*exp(-65.*pow(abs(cut-1.17-.23*sin(t*.87)),2.))-.16;
	}else if(scene_id==8){ // Barca
		light=(.32*sin(uv.y*226.-3.8*t)+.25+echo)*pool(uv,vec2(.69,.82),vec2(.09,.081));
	}else if(scene_id==9){ // Encaje
		light=(.28*sin(uv.x*14.+uv.y*17.-t*2.)+.12)*smoothstep(.67,1.,uv.y+.28*uv.x);
	}else if(scene_id==10){ // Campanario
		light=(.2+echo)*pool(uv,vec2(.78,.60),vec2(.23,.14))+.21*sin(uv.x*13.+t)*pool(uv,vec2(.19,.16),vec2(.24,.31));
	}else if(scene_id==11){ // Aula sumergida
		float shaft=uv.x+.54*uv.y+.038*sin(3.*uv.y+t);
		float ray=pow(.5+.5*cos(shaft*31.),5.);
		base+=vec3(.052,.105,.116)*ray*(1.-uv.y)*pool(uv,vec2(.60,.23),vec2(.41,.47));
		light=(.16+.31*sin(uv.y*56.+sin(uv.x*14.+t)+t*2.)+echo)*pool(uv,vec2(.58,.64),vec2(.42,.12));
	}else if(scene_id==12){ // Espiga del diezmo
		light=.48*pool(uv,vec2(.62+.21*sin(t),.21-.13*sin(t)),vec2(.15,.12));
	}else if(scene_id==13){ // Ofrenda
		light=(.24+flicker+.26*sin(30.*uv.y+2.*t+4.*uv.x))*pool(uv,vec2(.48,.66),vec2(.39,.22));
	}
	COLOR.rgb=base*(1.+light*gold);
}
