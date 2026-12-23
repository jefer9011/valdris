shader_type canvas_item;
uniform float lean;
uniform float time;
void fragment(){
 vec2 p=UV*vec2(1.,1.05);
 vec3 c=texture(TEXTURE,p).rgb;
 float lamp=sin(time*4.1)*.06+sin(time*8.5+.62)*.037+sin(time*2.7)*.09;
 float halo=1.-smoothstep(.01,.24,length((p-vec2(.951,.225))*vec2(1.77,1.)));
 float wash=1.-smoothstep(.01,.26,abs(p.x-.066-p.y*.56));
 float rays=sin((p.x-.56*p.y)*87.+time*.31)*.012+.02;
 c*=mix(vec3(.66,.71,.78),vec3(.97,.96,.91),wash);
 c+=vec3(.64,.72,.81)*rays*wash*(1.-smoothstep(.15,.6,p.y));
 c+=vec3(1.,.52,.16)*halo*(.05+lamp)*(.4+c.r);
 c+=vec3(.8,.34,.11)*smoothstep(.54,.64,p.y)*(1.-smoothstep(.64,.76,p.y))*c.r*max(0.,lamp+.18)*smoothstep(.74,.98,p.x);
 c*=1.-.59*smoothstep(.67,.94,p.y);
 COLOR=vec4(c,1.);
}
