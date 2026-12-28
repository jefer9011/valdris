shader_type canvas_item;
render_mode unshaded;
uniform float reloj;
uniform float golpe;
void fragment() {
	vec2 p = UV*vec2(1224.,176.);
	float x = 448.+p.x;
	float q = 104.*log(1.+UV.y*2.12);
	float a = smoothstep(18.,229.,p.x)*smoothstep(0.,14.,p.y)*(1.-smoothstep(168.,176.,p.y));
	float r = sin(q*.5-reloj*1.91+x*.018+sin(x*.029+q*.04));
	float l = sin(q*.94-reloj*2.44-x*.028);
	float s = cos(q*.17+reloj*1.66+x*.012);
	vec2 shift = a*(.26+UV.y)*vec2(2.65*r+1.65*l+2.55*s,.83*r+.44*l-1.38*s);
	float luz = a*(1.65*r+1.9*s+10.*smoothstep(1.33,1.96,l+r));
	float f = length((p-vec2(770.,56.))*vec2(1.,5.))-golpe*135.;
	float onda = a*exp(-.00092*f*f-golpe*.71)*(1.-smoothstep(2.3,2.6,golpe));
	shift.y += onda*3.*sin(.27*f);
	luz += onda*25.*cos(.27*f);
	vec2 uv = clamp(UV+shift*TEXTURE_PIXEL_SIZE, vec2(0.),vec2(1.));
	COLOR = vec4(texture(TEXTURE,uv).rgb+luz*vec3(1.,.89,.53)/255.,1.);
}
