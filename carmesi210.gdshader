shader_type canvas_item;
uniform sampler2D screen_texture:hint_screen_texture,filter_linear,repeat_disable;
uniform float strength=0.;
void fragment(){
 vec3 c=texture(screen_texture,SCREEN_UV).rgb;
 float l=dot(c,vec3(.30,.58,.12));
 float halo=1.-smoothstep(.03,.42,length((UV-vec2(.755,.412))*vec2(1.65,1.)));
 vec3 red=vec3(l*1.16+.06,l*.29,l*.32)+vec3(.45,.036,.015)*halo*(.92+.08*sin(TIME*2.4));
 COLOR=vec4(mix(c,red,.86*strength),1.);
}
