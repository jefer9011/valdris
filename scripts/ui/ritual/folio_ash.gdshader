shader_type canvas_item;
render_mode unshaded;
uniform float consumed = 0.0;
varying vec4 tint;
void vertex(){tint = COLOR;}
float grain(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x+a.y)*a.z);
}
float ink(vec2 uv) {
	vec2 p=floor(uv), f=fract(uv);
	f=f*f*(3.0-2.0*f);
	return mix(mix(grain(p),grain(p+vec2(1.,0.)),f.x),
		mix(grain(p+vec2(0.,1.)),grain(p+1.),f.x),f.y);
}
void fragment(){
	vec4 paper = texture(TEXTURE,UV);
	vec2 st=UV*vec2(1.,1.4);
	float n=ink(st*5.)*.16+ink(st*18.)*.075+ink(st*63.)*.033;
	float front=UV.y*.86+(1.-UV.x)*.14+n-consumed*1.28;
	float live=smoothstep(-.002,.007,front);
	float ember=1.-smoothstep(.0,.045,abs(front));
	float coal=smoothstep(.02,.14,front);
	vec3 soot=mix(vec3(.12,.042,.086),paper.rgb,coal);
	vec3 rim=mix(vec3(.84,.34,.105),vec3(1.,.91,.57),ember*ember);
	COLOR=tint*vec4(soot+rim*ember,paper.a*live);
}
