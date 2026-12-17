shader_type canvas_item;
uniform vec2 gaze;
uniform float aperture;
uniform float clock;
uniform float hunger;
void fragment(){
	vec2 p=UV*2.-1.;
	vec2 q=vec2(p.x,p.y+.66*p.x);
	float radius=length(q*vec2(1.24,1.12));
	float wave=sin(clock*1.7+radius*8.-q.x*3.)*.018;
	vec2 sample_pos=p*(1.+wave);
	sample_pos-=gaze*(1.-smoothstep(.18,.59,length(q)));
	float lid=abs(q.y+.035*sin(q.x*8.+clock))+.84*q.x*q.x;
	float slit=1.-smoothstep(.34*aperture,.34*aperture+.14,lid);
	vec3 paint=texture(TEXTURE,vec2(.373,.254)+sample_pos*vec2(.176,.183)).rgb;
	vec3 shadow=paint*vec3(.28,.19,.29);
	vec3 iris=paint*vec3(1.45,1.22,1.025)+paint.r*vec3(.21,.075,.01)*hunger;
	float rim=1.-smoothstep(.48,.99,radius+wave);
	COLOR=vec4(mix(shadow,iris,slit),rim*COLOR.a);
}
