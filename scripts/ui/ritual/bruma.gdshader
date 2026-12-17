shader_type canvas_item;
render_mode unshaded;
uniform sampler2D clouds : repeat_enable, filter_linear;
uniform float seed_offset;
void fragment(){
	vec2 p=UV*2.-1.;
	float t=TIME*.012;
	vec2 q=p*vec2(.47,.28)+seed_offset;
	float curl=texture(clouds,q+vec2(t,-t)).r-.5;
	float veil=texture(clouds,1.8*q+vec2(-t,curl*.58)).r;
	float haze=texture(clouds,3.6*q+vec2(veil*.32,-t)).r;
	float falloff=1.-smoothstep(.04,.98,dot(p,p));
	float swirl=1.-smoothstep(.08,.8,abs(p.y+curl*.8+.22*p.x*p.x));
	float ink=falloff*swirl*(.42+.52*veil+.19*haze);
	COLOR=vec4(mix(vec3(.009,.007,.016),vec3(.105,.093,.128),veil*haze),ink*COLOR.a);
}
