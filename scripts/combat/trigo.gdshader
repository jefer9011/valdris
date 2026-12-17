shader_type canvas_item;
uniform sampler2D night : source_color, filter_linear_mipmap;
uniform vec3 pulse;
uniform vec2 gaze;
void fragment(){
 vec2 p=UV;
 p.y+=0.155*smoothstep(.27,.54,p.y)*(1.-smoothstep(.48,1.,p.y));
 vec2 delta=p*vec2(1920.,1080.)-vec2(703.,284.);
 delta.y+=delta.x*.39;
 float w=1.-smoothstep(.58,1.,length(delta/vec2(190.,100.)));
 vec3 abyss=texture(night,p-gaze*w/vec2(1920.,1080.)).rgb;
 float lid=smoothstep(-4.,6.,abs(delta.y)-pulse.z*110.*max(0.,1.-pow(abs(delta.x)/193.,2.)));
 float cover=lid*(1.-smoothstep(.86,1.12,length(delta/vec2(190.,100.))))*(1.-smoothstep(.84,1.,pulse.z));
 abyss=mix(abyss,texture(night,p+vec2(.20,-.045)).rgb*.51,cover);
 COLOR=vec4(mix(texture(TEXTURE,p).rgb,abyss,pulse.y)*(1.-.69*smoothstep(.5,.84,UV.y)),1.);
}
