shader_type canvas_item;
render_mode unshaded;
uniform sampler2D escena : hint_screen_texture, filter_linear, repeat_disable;
uniform float t=0.;
void fragment(){
	float s=t*.86;
	float golpe=smoothstep(.0,.09,t)*(1.-smoothstep(.16,.97,t));
	vec2 sacudida=vec2(sin(s*87.)+.38*cos(s*118.),.73*cos(s*97.)+.48*sin(s*53.));
	vec2 uv=(SCREEN_UV-.5)*(1.-.024*golpe)+.5;
	uv+=golpe*sacudida*vec2(.0048,.0078);
	vec3 fondo=texture(escena,uv).rgb;
	float borde=smoothstep(.15,.69,length(SCREEN_UV-.5));
	COLOR=vec4(fondo*(1.-.57*borde*golpe)+vec3(.087,.004,.0)*golpe*borde,1.);
}
