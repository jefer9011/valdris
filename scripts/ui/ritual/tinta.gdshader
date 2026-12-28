shader_type canvas_item;
render_mode unshaded;
float speck(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 xy=UV*vec2(1584.,912.);
	float dust=speck(floor(xy));
	float wash=speck(floor(xy*.47))*.45+speck(floor(xy*.23))*.17;
	float grain=(dust+wash-.81)*.034;
	float halo=1.-smoothstep(0.,.6,length((UV-vec2(.41,.31))*vec2(1.4,1.)));
	float edge=1.-smoothstep(0.,.073,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	vec3 ink=vec3(.055,.050,.053)+vec3(.078,.048,.018)*halo+grain;
	COLOR=vec4(ink*(1.-.46*edge),1.)*COLOR;
}
