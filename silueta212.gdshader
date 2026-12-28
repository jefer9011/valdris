shader_type canvas_item;
uniform float time_s;
uniform float balance;
uniform float outline;
uniform float phase;
uniform float hit;
uniform float breath;
uniform float thrust;
uniform float shield;
uniform bool steel=false;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec2 dim=vec2(1024.,1536.);
 vec2 p=UV*dim;
 float t=time_s;
 float mask=1.;
 if(steel){
  // La guarda es más alta que la hoja. El contacto de la frente está en (374,106).
  mask=1.-step(p.x<134.?157.:106.5,p.y);
 }else{
  // El mismo negativo del cartel. Excluir el filo, el suelo y la pequeña Clea.
  mask=step(106.5,p.y)*step(p.y,1340.)*step(145.,p.x);
  mask*=1.-step(1110.,p.y)*step(540.,p.x);
  float moving=smoothstep(398.,800.,p.x);
  float lane=(p.y-297.+moving*148.)/(24.+58.*moving);
  float w=moving*smoothstep(113.,151.,p.y)*(1.-smoothstep(419.,483.,p.y));
  float pulse=sin(t*1.69-lane*.81-moving*1.2)*13.+sin(t*2.51-.65*lane)*5.;
  p.y+=w*(breath*pulse-32.*thrust+30.*shield);
  p.x+=w*(breath*5.*sin(t*1.34-.64*lane)+shield*28.);
  p.y+=moving*smoothstep(436.,525.,p.y)*(1.-smoothstep(700.,850.,p.y))*(breath*10.*sin(t*1.54)+thrust*22.);
 }
 vec4 paper=texture(TEXTURE,p/dim);
 float alpha=1.-smoothstep(.25,.75,paper.r);
 float boundary=1340.*(1.-phase);
 float whorl=(sin(p.x*.04+t*3.)+cos(p.x*.052-t*2.))*18.;
 float reveal=smoothstep(boundary-23.,boundary+2.,p.y+whorl);
 vec3 pigment=paper.rgb*.57;
 float highlight=1.-smoothstep(.26,.44,abs(paper.r-.48));
 pigment+=vec3(.25,.036,.02)*highlight*(outline+hit);
 if(steel){
  float gleam=exp(-abs(p.x-1150.*fract(t*.225))*.057);
  pigment+=vec3(.92,.65,.31)*gleam*.8;
 }
 COLOR=vec4(pigment,mask*alpha*reveal)*tint;
}
