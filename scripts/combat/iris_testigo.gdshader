shader_type canvas_item;
// Región normalizada del atlas, independiente de su densidad de importación.
uniform vec2 mirada;
uniform vec2 neck_center;
uniform vec2 siguiente;
uniform float mezcla;
uniform float apertura=1.;
uniform float pulso;
uniform bool roto=false;
uniform bool transfer=false;
varying vec4 tinte;
void vertex(){ tinte=COLOR; }
void fragment(){
	vec4 color=texture(TEXTURE,UV);
	if(TEXTURE_PIXEL_SIZE.x<.001){
		vec2 tile=vec2(.25,.25*TEXTURE_PIXEL_SIZE.y/TEXTURE_PIXEL_SIZE.x);
		vec2 local=fract(UV/tile);
		vec2 shift=vec2(0.);
		if(!roto && !transfer){
			float dist=length(local*576.-neck_center);
			shift=mirada*vec2(5.,2.6)*(1.-smoothstep(6.,23.,dist))/576.;
		}
		color=mix(texture(TEXTURE,UV-shift*tile),texture(TEXTURE,(local+siguiente-shift)*tile),mezcla);
		// El portal no hereda la mirada que quedó grabada en cada fotograma.
		vec2 center=roto?vec2(242.,156.):vec2(249.,155.);
		vec2 p=local*576.-center;
		float w=length(p*vec2(1.,1.21));
		if(w<96. && !transfer){
			vec2 q=vec2(p.x,p.y+.11*p.x);
			float height=max(0.,23.*(1.-pow(min(abs(q.x)/52.,1.),1.8)));
			float lid=height*apertura;
			vec2 offset=vec2(0.,sign(q.y)*(height-lid)*(1.-smoothstep(23.,54.,abs(q.y))));
			vec4 paint=texture(TEXTURE,(local+offset/576.)*tile);
			if(height>.1){
				vec2 iris=q-mirada*vec2(22.,9.);
				iris.y-=iris.x*.11;
				iris/=1.+.03*sin(pulso*2.3);
				vec2 source=(roto?vec2(225.,159.):vec2(238.,157.))+iris;
				vec3 gold=texture(TEXTURE,source/576.*tile).rgb;
				float radius=length(iris);
				vec3 deep=vec3(.019,.009,.005)+vec3(.16,.065,.01)*exp(-.002*radius*radius);
				vec3 pupil=mix(gold,deep,smoothstep(16.,20.,radius));
				float edge=abs(q.y)-lid;
				paint.rgb=mix(paint.rgb,pupil,1.-smoothstep(-1.8,.3,edge));
				paint.rgb+=vec3(.32,.17,.04)*(1.-smoothstep(.1,1.65,abs(edge)))*(1.-apertura);
			}
			color=mix(paint,color,smoothstep(58.,96.,w));
		}
	}
	COLOR=color*tinte;
}
