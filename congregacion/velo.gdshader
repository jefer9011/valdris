shader_type canvas_item;
uniform float pulso;
uniform float reloj;
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.113,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float ruido(vec2 p){
	vec2 b=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(b),hash(b+vec2(1,0)),f.x),mix(hash(b+vec2(0,1)),hash(b+1.),f.x),f.y);
}
void fragment(){
	vec2 p=(UV-vec2(.452,.515))*vec2(1.85,2.);
	vec2 v=p*4.+vec2(.6,2.)*reloj;
	float r=ruido(v)+.48*ruido(v*2.12-reloj)+.21*ruido(v*5.7);
	float d=length(p)+.36*(r-.8)+.05*sin(p.y*13.+reloj*5.);
	float a=1.-smoothstep(.91,1.23,d+1.85*(1.-pulso));
	float w=exp(-abs(d+1.85*(1.-pulso)-1.06)*41.);
	vec3 ink=vec3(.016,.009,.017)+vec3(.056,.026,.028)*r;
	float borde=smoothstep(0.,.12,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	COLOR=vec4(ink+vec3(.57,.27,.047)*w*r*r,borde*a*pulso*.29);
}
