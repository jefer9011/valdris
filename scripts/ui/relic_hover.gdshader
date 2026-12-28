shader_type canvas_item;
render_mode unshaded;
uniform float aspect_y = 1.386;
uniform vec2 tilt = vec2(0.);
uniform bool lit = true;
uniform bool hand_glow = false;
uniform float lift = 0.;
uniform float light = 1.;
varying vec4 tint;
void vertex(){ tint=COLOR; }
void fragment(){
	vec2 aspect=vec2(1.,aspect_y);
	vec2 p=(UV-.5)*aspect*1.32;
	vec2 a=tilt*vec2(.235,.185);
	vec2 s=sin(a), c=cos(a);
	vec3 right=vec3(c.x,0.,s.x);
	vec3 down=vec3(-s.x*s.y,c.y,c.x*s.y);
	vec3 normal=cross(right,down);
	vec3 eye=vec3(0.,0.,3.45);
	vec3 ray=vec3(p+vec2(0.,.009*lift),-3.45);
	vec3 hit=eye-ray*(dot(eye,normal)/dot(ray,normal));
	vec2 uv=vec2(dot(hit,right),dot(hit,down))/aspect/(1.+.035*lift)+.5;
	vec2 delta=abs(uv-.5)-.5;
	float d=max(delta.x,delta.y*aspect.y);
	vec4 ink=texture(TEXTURE,clamp(uv,vec2(.001),vec2(.999)));
	float edge=1.-smoothstep(-.002,.001,d);
	float rim=1.-smoothstep(.001,.012,abs(d));
	vec2 v=uv-.5-tilt*.42;
	float gleam=exp(-7.*dot(v,v));
	float foil=exp(-45.*pow(abs(v.x+.38*v.y),2.));
	ink.rgb*=light;
	if (lit) ink.rgb+=lift*vec3(1.,.78,.39)*(.29*rim+.085*gleam+.048*foil*(1.-smoothstep(.42,.75,uv.y)));
	vec2 shade=abs(uv-.5-vec2(-tilt.x*.02,.017+.018*lift))-.49;
	float shadow=(.46+.36*lift)*(1.-smoothstep(-.02,.085,max(shade.x,shade.y*aspect.y)));
	vec4 face=vec4(ink.rgb*edge,max(edge*ink.a,shadow));
	if (hand_glow && lit && lift>0.0) {
		// Distancia en el plano de la carta para que la luz siga su inclinación.
		vec2 q=delta*aspect+vec2(.045);
		float dist=length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0)-.045;
		float outside=max(0.0,dist);
		float bloom=exp(-outside*35.0)*(1.0-smoothstep(.078,.115,outside));
		float line=1.0-smoothstep(.001,.008,abs(dist));
		float intensity=lift*(.56*bloom+.35*line)*smoothstep(-.008,.001,dist);
		vec3 gold=mix(vec3(.95,.53,.12),vec3(1.0,.85,.44),.68*bloom+.32*line);
		face.rgb=mix(face.rgb,gold,intensity);
		face.a=max(face.a,intensity);
	}
	COLOR=tint*face;
}
