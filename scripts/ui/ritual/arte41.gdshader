shader_type canvas_item;
void fragment(){
 vec2 d=abs(UV-.5)*2.;
 COLOR.a*=(1.-smoothstep(.66,1.,d.x))*(1.-smoothstep(.66,1.,d.y))*(1.-smoothstep(.79,1.23,length(d)));
}
