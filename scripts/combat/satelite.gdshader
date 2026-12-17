shader_type canvas_item;
uniform vec2 gaze;
varying vec4 ink;
void vertex(){ink=COLOR;}
void fragment(){
	vec2 local=fract(UV*vec2(3.,1.));
	float aperture=1.-smoothstep(.07,.19,length(local-vec2(.49,.515)));
	COLOR=texture(TEXTURE,UV-gaze*vec2(.019,.027)*aperture)*ink;
}
