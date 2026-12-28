shader_type canvas_item;
uniform float cierre;
uniform sampler2D paisaje : source_color,filter_linear;
float sal(vec2 p){
	vec3 k=fract(p.xyx*.1031);
	k+=dot(k,k.yzx+33.33);
	return fract((k.x+k.y)*k.z);
}
float fibra(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(sal(i),sal(i+vec2(1,0)),f.x),mix(sal(i+vec2(0,1)),sal(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=UV;
	float eje=mix(1.13,-.095,cierre)+.012*(p.x-.5)+.002*fibra(vec2(p.x*32.,0.));
	float y=p.y-eje;
	float r=.033+.02*cierre;
	float h=y/r;
	float grano=sal(floor(FRAGCOORD.xy))-.5;
	float veta=fibra(p*vec2(125.,290.))-.5;
	float mancha=fibra(p*5.)*.58+fibra(p*19.)*.27+fibra(p*56.)*.15;
	float borde=min(p.x,1.-p.x)+veta*.001;
	float tinta=dot(texture(paisaje,p).rgb,vec3(.3,.55,.15));
	float luz=.39+.34*mancha+.13*veta+.08*grano+.71*tinta;
	luz*=.57+.43*smoothstep(0.,.13,borde+.048*(mancha-.5));
	luz-=.19*float(abs(borde-.026)<.0015 || abs(borde-.031)<.0006);
	luz*=1.-.62*exp(-abs(h-1.)*2.1);
	float opacidad=1.;
	if(h < -1.){
		luz=.04;
		opacidad=.73*exp((h+1.)*1.86);
	}else if(h<1.){
		float giro=asin(h)+cierre*19.;
		luz=.28+.68*sqrt(1.-h*h)-h*.17+.13*veta+.07*grano;
		luz-=.15*pow(max(0.,cos(giro+.06*sin(p.x*22.))),46.);
		if(borde<.026){
			luz*=.5+.28*cos(borde*1260.)+.4*pow(1.-abs(h+.23)*.55,8.);
		}
	}
	COLOR=vec4(vec3(.69,.505,.31)*luz,opacidad*smoothstep(0.,.035,cierre));
}
