shader_type canvas_item;
// Tiempo local respecto al impacto, sentido del tajo, avance y opacidad.
uniform vec4 corte;
float grano(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float velo(vec2 p){
	vec2 i=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(grano(i),grano(i+vec2(1.,0.)),u.x),
		mix(grano(i+vec2(0.,1.)),grano(i+1.),u.x),u.y);
}
void fragment(){
	float t=corte.x;
	float dir=corte.y;
	float vuelo=corte.z;
	float fuga=smoothstep(.0,.21,t);
	vec2 p=(UV-vec2(.21,.5))*vec2(560.,460.);
	float y=p.y*dir/(102.+66.*vuelo+18.*fuga);
	vec2 v=vec2(p.x*.012-t*5.,y*2.9+dir*1.7+t*2.);
	float n=velo(v)-.5;
	float viento=velo(v*2.45+n*1.9)-.5;
	float filo=(109.+27.*vuelo)*y*y+47.*y+18.*n+8.*viento;
	float x=p.x-filo;
	float w=1.-smoothstep(.26,1.04,abs(y+.08)+.09*viento);
	float cola=smoothstep(-14.,100.,x);
	vec2 hilo=vec2(.014*x-t*7.,y*11.+n*3.8+viento*1.4+x*.013);
	float gas=velo(hilo)*.64+velo(hilo*2.6)*.36;
	float rizo=x+(gas-.5)*(9.+cola*110.+fuga*74.);
	float borde=abs(rizo);
	float niebla=(1.-smoothstep(0.,46.+143.*step(0.,x),borde))*smoothstep(.16,.74,gas);
	float ascua=1.-smoothstep(0.,(13.+gas*31.)*w+1.,borde);
	float brillo=1.-smoothstep(.2,1.+w*5.4,abs(x+viento*5.));
	float hebra=(1.-smoothstep(0.,3.,abs(rizo-18.-n*24.)))*smoothstep(.35,.8,gas);
	float cuerpo=(ascua*.83+brillo+hebra)*(1.-fuga);
	float alfa=w*clamp(niebla*1.24+cuerpo,0.,1.)*corte.w;
	vec3 c=mix(vec3(.049,.008,.04),vec3(.53,.036,.055),gas*gas+ascua*.44);
	c=mix(c,vec3(.99,.26,.074),ascua*gas*(1.-fuga));
	c=mix(c,vec3(1.,.88,.58),clamp(brillo*.95+hebra*.65,0.,1.)*(1.-fuga));
	COLOR=vec4(c,alfa);
}
