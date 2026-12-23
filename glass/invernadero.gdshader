shader_type canvas_item;
uniform float seconds;
uniform float omen;
uniform float surge;
uniform vec3 light;
uniform float shock;
uniform float night;
uniform float charge;
uniform sampler2D spirits : filter_linear, repeat_disable;
uniform float release_time=-1.;
uniform vec3 left_pose;
uniform vec3 centre_pose;
uniform vec3 right_pose;
uniform vec3 left_tail;
uniform vec3 centre_tail;
uniform vec3 right_tail;
float shadow(vec2 uv){
 vec2 pt=uv*vec2(1672.,941.);
 if(pt.x<416. || pt.x>1268. || pt.y>511.) return 0.;
 bool left=pt.x<658.;
 bool right=pt.x>1028.;
 float mid=left?525.:(right?1145.:839.);
 float side=left?102.:(right?95.:161.);
 float f=clamp((release_time-(left?.04:(right?.19:.35)))/.93,0.,1.);
 float mask=(1.-smoothstep(side-23.,side,abs(pt.x-mid)))*smoothstep(55.,117.,pt.y)*(1.-smoothstep(363.,505.,pt.y));
 vec3 pose=left?left_pose:(right?right_pose:centre_pose);
 vec3 trail=left?left_tail:(right?right_tail:centre_tail);
 vec2 q=vec2((pt.x-mid)/side,(pt.y-(left?108.:(right?65.:79.)))/399.);
 float sweep=sin(f*3.14159);
 float run=smoothstep(.2,1.,f);
 float vein=sin(pt.x*.164+sin(pt.x*.046)*4.)+.48*sin(pt.x*.38);
 float gust=sin(q.y*6.+f*6.)+.34*sin(q.y*13.-f*11.);
 float weight=smoothstep(.2,.82,q.y);
 vec3 bend=mix(pose,trail,weight);
 float hood=1.-smoothstep(.19,.63,q.y);
 float depth=bend.y;
 if(left){
  q.x+=bend.x*.117*hood+trail.z*weight*.044;
  q.y+=hood*(.042*depth+.055*q.x*bend.z);
 }else if(right){
  q.x+=bend.z*(q.y-.13)*.18+weight*.086*bend.x;
  q.y+=.046*bend.y*weight;
 }else{
  q.x+=bend.x*.084*hood+.047*bend.z*sin(q.y*5.);
  q.y+=.041*hood*(depth+q.x*bend.z);
  q.x*=1.-.088*depth*(1.-weight);
 }
 if(right){
  float press=omen*(.16+.055*sin(seconds*3.));
  q.x*=1.-press;
  q.y+=press*.36-smoothstep(0.,1.,surge)*.19;
 }
 q.x+=sweep*(.33*gust+.016*vein);
 q.y+=(right?-1.:1.)*(run*(.97+.23*vein)+.065*sweep*vein);
 float atlas_x=left?237.:(right?1270.:746.);
 float span=left?208.:(right?189.:298.);
 vec2 loc=vec2((atlas_x+span*clamp(q.x,-1.,1.))/1536.,clamp(q.y,0.,1.));
 vec2 d=vec2(.001,.0016);
 float pigment=texture(spirits,loc).r*.56+.22*(texture(spirits,loc+d).r+texture(spirits,loc-d).r);
 mask*=1.-smoothstep(.88,1.,abs(q.x));
 mask*=smoothstep(.0,.062,q.y)*(1.-smoothstep(.81,1.,q.y));
 return mask*(1.-pigment)*(.81+.115*depth+.21*sweep)*(1.-smoothstep(.72,1.,f));
}
void fragment(){
 vec2 p=UV;
 float t=seconds;
 float water=smoothstep(.594,.65,p.y)*(1.-smoothstep(.75,.89,p.y));
 float wave=sin(p.y*385.+3.*sin(p.x*43.+t)+t*1.7)+.5*sin(p.y*631.-t*2.8+p.x*52.);
 vec2 offset=vec2(.0017,.0011)*wave*water*(1.+shock*2.);
 vec3 c=texture(TEXTURE,p+offset).rgb;
 float x=p.x;
 float pane=smoothstep(.25,.28,x)*(1.-smoothstep(.74,.77,x));
 float glow=mix(mix(light.x,light.y,smoothstep(.35,.44,x)),light.z,smoothstep(.56,.67,x));
 glow=smoothstep(0.,1.,glow+glow*(1.-glow)*(.54-p.y)*1.2);
 float inlay=pane*smoothstep(.035,.16,p.y)*(1.-smoothstep(.55,.61,p.y));
 float ray=.5+.5*sin(26.*x+9.*p.y+t*.5+sin(t*.61+x*15.));
 float beam=pow(ray,5.)*(.3+.7*ray);
 c*=vec3(.84,.91,.99)*(.77+.16*pane);
 c*=1.-inlay*(.52-.38*glow)*smoothstep(.02,.36,c.g);
 c+=inlay*(beam*.16+charge*.2+shock*.18)*glow*vec3(.54,.84,.92)*c.g;
 float halo=1.-smoothstep(.0,.115,length((p-vec2(.679,.265))*vec2(1.85,1.)));
 c+=vec3(.51,.31,.13)*halo*omen*(.58+.2*sin(seconds*3.));
 float ink=shadow(p);
 c*=1.-ink*vec3(.74,.68,.63)*smoothstep(.065,.29,c.g);
 if(water>0.){
  vec2 mirror=vec2(p.x+offset.x*4.,clamp(.56-(p.y-.595)*3.+offset.y*10.,.01,.57));
  vec3 reflected=texture(TEXTURE,mirror).rgb;
  c+=water*pane*(.17+.08*wave)*reflected*glow*(1.-shadow(mirror)*.83);
  c*=1.-water*(1.-glow)*.38;
 }
 c*=1.-.43*night;
 COLOR=vec4(c,1.);
}
