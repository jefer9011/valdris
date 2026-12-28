shader_type canvas_item;
uniform float clock;
uniform float life;
uniform float force;
uniform float impulse;
uniform float ward;
float hash(vec2 p){
 vec3 v=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
 v+=dot(v,v.yzx+19.19);
 return fract((v.x+v.y)*v.z);
}
float value(vec2 p){
 vec2 i=floor(p),u=fract(p);
 u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),u.x),u.y);
}
float fog(vec2 p){
 float sum=0.,w=.53;
 for(int i=0;i<5;i++){
  sum+=value(p)*w;
  p=mat2(vec2(1.68,1.25),vec2(-1.25,1.68))*p+vec2(6.4,3.2);
  w*=.48;
 }
 return sum;
}
void fragment(){
 vec2 q=(UV-.5)*2.;
 float t=clock*.28;
 q.x+=.23*force;
 vec2 m=q*vec2(1.,.9);
 float r=length(m);
 float swirl=1.65*(1.-r)+.36*sin(t*1.7-r*4.)+.88*impulse;
 vec2 p=vec2(m.x*cos(swirl)-m.y*sin(swirl),m.x*sin(swirl)+m.y*cos(swirl));
 vec2 drift=vec2(t*.75,-t);
 float w=fog(p*3.+drift);
 float l=fog(p*4.3+vec2(w*2.7,t*.74)-drift*.35);
 float d=r+(w-.5)*.48+(l-.5)*.31;
 float band=smoothstep(.11,.42,d)*(1.-smoothstep(.52,.88+impulse*.1,d));
 float strand=pow(1.-abs(l-.48)*1.6,6.);
 float vein=smoothstep(.55,.85,w)*strand;
 vec3 ink=mix(vec3(.02,.009,.047),vec3(.245,.097,.28),strand*.8);
 ink+=vec3(.91,.49,.21)*vein*(.85+ward);
 ink+=vec3(.28,.035,.07)*impulse;
 float clip=(1.-smoothstep(.77,1.,abs(q.y)))*(1.-smoothstep(.78,1.,abs(UV.x*2.-1.)));
 COLOR=vec4(ink,clip*band*(.34+.53*strand+.17*ward)*life);
}
