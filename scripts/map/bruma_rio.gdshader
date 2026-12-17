shader_type canvas_item;
uniform float clock = 0.;
uniform bool veil = false;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(113.1,331.7)))*14627.39);
}
float mist(vec2 p) {
	vec2 i=floor(p);
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 p=UV*vec2(3.,11.)-vec2(clock*.09,.14*sin(clock*.31));
	float n=mist(p)*.62+mist(p*2.3+clock*.06)*.28+mist(p*5.)*.10;
	float a=veil?smoothstep(.54,.97,UV.y)*.13:(1.-smoothstep(.26,.52,UV.y))*.36;
	COLOR.rgb=mix(COLOR.rgb,vec3(.62,.71,.82),smoothstep(.28,.85,n)*a);
}
