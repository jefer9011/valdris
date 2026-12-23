shader_type canvas_item;
uniform sampler2D workshop : source_color, filter_linear_mipmap;
uniform float seconds;
uniform float swing;
uniform float shock;
uniform float charge;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
	vec4 src=texture(TEXTURE,UV);
	vec2 px=UV*vec2(1536.,1024.);
	if(TEXTURE_PIXEL_SIZE.x<0.001 && px.x>545. && px.x<965. && px.y>190. && px.y<490. && src.a>0.05){
		float y=(px.y-195.)/289.;
		float x=(px.x-688.-y*58.)/(42.+158.*sqrt(max(.0,y)));
		float facet=floor(x*5.+.5);
		float norm=(facet*.145+x*.27)+swing;
		float t=seconds*.93;
		vec2 coord=vec2(.45-norm*.47+.092*sin(t*.81),.17+y*.45+.06*sin(norm*3.+t*.7));
		vec3 scene=texture(workshop,clamp(coord,vec2(.01),vec2(.99))).rgb;
		float f=smoothstep(.025,.14,src.b-src.r+.085)*smoothstep(.18,.49,src.g);
		float band=abs(norm+.65*sin(t)+.18*y+.08*sin(y*5.));
		float shine=exp(-band*15.)+.75*exp(-abs(band-.12)*65.);
		float warm=exp(-abs(norm-.58*cos(t*.72)+.2*y)*12.);
		src.rgb+=f*(scene*.39+vec3(.34,.56,.63)*shine+vec3(.37,.19,.045)*warm+shock*.32+charge*.19);
		src.rgb*=1.-.12*f;
		if(tint.r<.5){
			float w=sin(px.y*.73+sin(px.x*.035+seconds*2.4)*1.1);
			src.a*=smoothstep(.1,.89,y)*(.46+.42*w);
		}
	}
	COLOR=src*tint;
}
