shader_type canvas_item;
uniform vec2 shoulder;
uniform vec4 motion;
uniform float loss;
varying vec3 tinta;
void vertex(){
 tinta=COLOR.rgb;
 float t=motion.x;
 float neck=(1.-smoothstep(.10,.36,UV.x))*(1.-smoothstep(.68,.87,UV.y));
 float hip=smoothstep(.49,.71,UV.x);
 float stance=1.-smoothstep(.52,.94,UV.y);
 vec2 joint=vec2(-173.,-280.);
 float angle=neck*(.055*sin(t*1.6)+.22*motion.y-.20*motion.z+.28*motion.w);
 VERTEX=joint+mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*(VERTEX-joint);
 VERTEX+=shoulder*mix(1.,.22,hip)*mix(stance,1.,neck);
 // One lead paw steps through a low arc while the far forefoot holds.
 float paw=(1.-smoothstep(.241,.332,UV.x))*smoothstep(.54,.94,UV.y);
 VERTEX.x-=motion.z*57.*paw;
 VERTEX.y-=paw*(sin(3.14159*motion.z)*33.+max(motion.y,0.)*6.);
 float rear=smoothstep(.47,.63,UV.x)*(1.-smoothstep(.73,.8,UV.x));
 VERTEX.x-=rear*(1.-stance)*sin(3.14159*UV.y)*motion.z*22.;
 VERTEX.y+=smoothstep(.77,.97,UV.x)*(sin(t*2.1-UV.y*4.)*15.-motion.z*40.);
 VERTEX.x+=smoothstep(.45,.67,UV.y)*smoothstep(.58,.65,UV.x)*(1.-smoothstep(.73,.79,UV.x))*sin(t*3.+UV.x*8.)*4.;
}
void fragment(){
 vec4 c=texture(TEXTURE,UV);
 float d=sin(UV.x*120.+UV.y*18.)*.04+sin(UV.x*33.+UV.y*23.)*.07;
 c.a*=1.-smoothstep(UV.y+.11+d,UV.y+.25+d,loss*1.4);
 COLOR=vec4(c.rgb*tinta,c.a);
}
