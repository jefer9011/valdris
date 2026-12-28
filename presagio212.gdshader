shader_type canvas_item;
uniform float seconds;
uniform bool rest;
void fragment(){
 vec2 dim=vec2(1024.,1536.);
 vec2 p=UV*dim;
 float t=seconds*(rest?.53:1.);
 float x=p.x,y=p.y;
 float sway=sin(t*1.62)*6.+sin(t*.91)*3.;
 float head=1.-smoothstep(230.,840.,y);
 p.x-=sway*head*(1.-smoothstep(460.,650.,x));
 // El filo gira alrededor del único punto que toca la frente.
 if(y<174.){
  float a=.031*sin(t*1.72-.36)+.007*sin(t*3.45);
  vec2 d=vec2(x-sway-374.,y-106.);
  vec2 r=vec2(d.x*cos(a)+d.y*sin(a),-d.x*sin(a)+d.y*cos(a))+vec2(374.,106.);
  bool handle=p.x>75. && p.x<120. && y>52. && y<153.;
  if(handle || (y>90. && y<108.) || (p.x<60. && y>84. && y<123.))p.y=46.;
  bool in_hilt=r.x<140. && r.y>50. && r.y<154.;
  if(in_hilt || (r.y>89. && r.y<107.))p=r;
 }
 // Cada banda sigue el eje de un brazo. Las puntas se retrasan.
 if(x>376. && y>112. && y<506.){
  float u=clamp((x-376.)/430.,0.,1.);
  float lane=(y-298.+u*151.)/(18.+u*58.);
  float d=floor(lane+.5);
  float w=smoothstep(.0,.84,u);
  float mask=smoothstep(112.,147.,y)*(1.-smoothstep(435.,506.,y));
  float move=sin(t*1.71-.72*d-1.1*u)*11.+sin(t*2.4-.86*d-3.*u)*4.;
  p.y-=move*w*mask*(1.-smoothstep(.26,.52,abs(lane-d)));
  p.x-=4.*sin(t*1.5-.9*lane)*w*mask;
 }
 if(y>400. && y<798. && x>472.){
  p.y+=sin(t*1.54-.74)*10.*smoothstep(520.,815.,x)*smoothstep(413.,496.,y);
 }
 if(y>1280. && x<850.)p.y+=4.*sin(t*2.+x*.015)*smoothstep(310.,510.,x)*(1.-smoothstep(720.,850.,x))*smoothstep(1280.,1360.,y);
 vec4 paper=texture(TEXTURE,clamp(p/dim,vec2(.001),vec2(.999)));
 float glint=exp(-pow(abs(p.x-1000.*fract(t*.146))*.035,2.))*exp(-abs(p.y-100.)*.65);
 COLOR=vec4(paper.rgb+vec3(1.,.64,.25)*glint,paper.a);
}
