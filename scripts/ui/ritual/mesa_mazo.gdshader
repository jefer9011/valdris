shader_type canvas_item;
render_mode unshaded;
float mota(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.005837))));}
float veta(vec2 p){
	vec2 i=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(mota(i),mota(i+vec2(1,0)),f.x),mix(mota(i+vec2(0,1)),mota(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=UV*vec2(1832,982);
	float d=min(min(p.x,1832.-p.x),min(p.y,982.-p.y));
	float piel=.3*veta(p*.016)+.44*veta(p*vec2(.12,.3))+.26*mota(floor(p));
	vec3 c=mix(vec3(.103,.062,.054),vec3(.06,.045,.048),smoothstep(933.,959.,p.x));
	c+=.082*(piel-.5)+.028*(mota(floor(p*.88))-.5);
	c+=vec3(.11,.064,.018)*exp(-length((p-vec2(1150,530))/vec2(173,320)));
	c*=.44+.56*smoothstep(11.,93.,d);
	if(d<19.)c=vec3(.285,.124,.079)*(.43+piel);
	if(abs(d-7.)<.8 || abs(d-18.)<.8)c=vec3(.68,.46,.22)*(.54+piel);
	COLOR=vec4(c,1.);
}
