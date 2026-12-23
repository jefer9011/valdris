shader_type canvas_item;
uniform sampler2D painting : source_color, filter_linear_mipmap;
uniform vec2 gaze;
uniform float aperture;
uniform float clock;
uniform float hunger;
uniform float blink;
uniform float salt;
uniform float shock;

float hash(vec2 p) {
 vec3 p3=fract(p.xyx*vec3(.1031,.103,.0973));
 p3+=dot(p3,p3.yzx+33.33);
 return fract((p3.x+p3.y)*p3.z);
}
float cloud(vec2 p){
 vec2 f=fract(p);
 vec2 k=floor(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(k),hash(k+vec2(1,0)),f.x),mix(hash(k+vec2(0,1)),hash(k+vec2(1)),f.x),f.y);
}
// Pequeñas ventanas al iris pintado del trigal. Cada párpado tiene su propio reloj.
vec3 watch(vec2 uv, float phase, float lid, vec3 base){
 float slow=clock*(.76+.13*sin(phase))+phase;
 float close=smoothstep(.965,1.,sin(slow));
 float open=lid*(1.-close)*(1.-.56*shock)*smoothstep(.29,.94,aperture);
 vec2 pupil=uv-(gaze*.19+.066*vec2(sin(slow),cos(slow*1.8)));
 vec2 at=vec2(.372,.255)+vec2(.091*pupil.x,.084*pupil.y-.062*pupil.x);
 vec3 old=texture(painting,at).rgb;
 float d=abs(uv.y+.05*sin(uv.x*4.+phase))+.76*uv.x*uv.x;
 float light=(1.-smoothstep(.56*open,.56*open+.09,d))*smoothstep(.01,.25,open);
 // El iris mantiene el grano de la pintura y gira detrás del desgarro.
 vec2 orb=pupil*vec2(1.1,1.0);
 float rad=length(orb);
 float angle=atan(orb.y,orb.x+.00001);
 float fiber=cloud(vec2(31.*angle,rad*4.+phase));
 vec3 burn=vec3(.92,.56,.155)*(.55+.4*fiber+.21*sin(angle*43.+rad*11.));
 vec3 iris=mix(old*vec3(1.15,1.,.87),burn+old*.6,1.-smoothstep(.33,.44,rad));
 float cut=abs(orb.x+.075*orb.y)+.63*orb.y*orb.y;
 iris=mix(vec3(.014,.006,.017),iris,smoothstep(.064,.11,cut));
 iris+=vec3(1.,.87,.54)*(1.-smoothstep(.012,.069,length(orb+vec2(.105,.17))));
 return mix(base,iris,light);
}
void fragment() {
 vec2 p=UV*2.-1.;
 float t=clock*.16;
 float x=p.x;
 float drift=.06*sin(x*5.+t+salt)+.045*sin(x*10.-t)+.14*x*x*cos(salt);
 float y=p.y-drift;
 float mist=cloud(vec2(x*4.+salt-t,y*3.+t))*.55+cloud(vec2(x*10.-t,y*6.+salt))*.3+cloud(p*29.+t)*.15;
 float edge=cloud(vec2(x*15.+t,salt+sign(y)*4.+t))-.5;
 float taper=max(0.,1.-abs(x)/(.06+.84*aperture));
 float h=pow(taper,.68)*(.46+.075*sin(7.*x+salt+t)+.17*edge)*aperture;
 float d=abs(y)+.12*abs(x)-h;
 float fog=1.-smoothstep(-.08,.46,d+.29*(mist-.48));
 float crack=1.-smoothstep(-.052,.069,d);
 float rim=(1.-smoothstep(.004,.035,abs(d+.012)))*smoothstep(.16,.68,mist)*sqrt(taper);
 vec3 outside=vec3(.102,.062,.112)*(.45+mist);
 vec3 inside=vec3(.015,.007,.027)+vec3(.084,.03,.087)*mist*mist;
 float side=salt>6. && salt<10. ? -1. : 1.;
 vec3 v=watch(vec2((x+side*.09)/(.30+.04*sin(salt)),y/.66),salt,blink,inside);
 v=watch(vec2((x-side*.34)/.154,(y+.075)/.32),salt+4.,.83*smoothstep(.24,.69,hunger),v);
 v=watch(vec2((x+.474)/.111,(y-.046)/.24),salt+1.9,(salt>6.?0.:.78)*smoothstep(.65,.99,hunger),v);
 vec3 ink=mix(outside,v,crack)+rim*vec3(.61,.32,.12);
 float fade=(1.-smoothstep(.78,1.,abs(x)))*(1.-smoothstep(.72,1.,abs(p.y)));
 COLOR=vec4(ink,COLOR.a*fade*aperture*max(crack,fog*.83));
}
