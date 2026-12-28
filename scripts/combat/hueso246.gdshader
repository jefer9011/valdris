shader_type canvas_item;
uniform sampler2D flow : filter_linear, repeat_disable;
uniform sampler2D current_pose : source_color, filter_linear, repeat_disable;
uniform sampler2D other : source_color, filter_linear, repeat_disable;
uniform vec2 extent;
uniform vec4 cells;
uniform vec4 grid;
uniform float phase;
uniform float rot;
uniform vec2 rescoldo = vec2(0.);
uniform bool solid=false;
varying vec4 ink;
void vertex(){ ink=COLOR; }

// El margen de medio texel impide que el filo de otra pose entre en la silueta.
vec4 sample_pose(sampler2D atlas,vec2 cell,vec2 p,vec2 tile){
	vec2 dims=vec2(textureSize(atlas,0));
	vec2 base=cell*tile;
	vec2 at=clamp(tile*p,vec2(.5),tile-.5);
	vec4 s=texture(atlas,(base+at)/dims);
	// Reconstruir el trazo al ampliar las poses en una ventana UHD.
	if(s.a>.6){
		vec2 x=vec2(1.,0.),y=x.yx;
		vec2 lo=base+.5,hi=base+tile-.5;
		vec4 l=texture(atlas,clamp(base+at-x,lo,hi)/dims);
		vec4 r=texture(atlas,clamp(base+at+x,lo,hi)/dims);
		vec4 t=texture(atlas,clamp(base+at-y,lo,hi)/dims);
		vec4 b=texture(atlas,clamp(base+at+y,lo,hi)/dims);
		float inner=smoothstep(.65,.98,min(min(l.a,r.a),min(t.a,b.a)));
		vec3 mean=(l.rgb+r.rgb+t.rgb+b.rgb)*.25;
		s.rgb=clamp(s.rgb+clamp((s.rgb-mean)*.62,vec3(-.055),vec3(.055))*inner,vec3(0.),vec3(1.));
	}
	return s;
}
uniform vec4 rostros;
uniform float eco;
uniform float agonia=0.;
float ruido(vec2 p){
	vec2 i=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	vec4 v=fract(sin(dot(i,vec2(13.1,71.7))+vec4(0.,13.1,71.7,84.8))*1753.23);
	return mix(mix(v.x,v.y,u.x),mix(v.z,v.w,u.x),u.y);
}
// La misma tinta en el rostro y sus ecos, incluso al despertar.
vec3 paleta(vec3 color,float altura){
	if(rot>0.){
		float l=dot(color,vec3(.299,.587,.114));
		vec3 cold=mix(vec3(.023,.012,.052),vec3(.49,.66,.59),smoothstep(.045,.61,l));
		cold=mix(cold,vec3(.96,.93,.53),smoothstep(.56,1.,l));
		float rust=smoothstep(.09,.23,color.r-color.g)*smoothstep(.035,.13,color.g-color.b)*(1.-smoothstep(.40,.62,l));
		cold=mix(cold,vec3(.69,.109,.076)*(.38+l),rust);
		color=mix(color,cold,rot);
		if(rescoldo.x>0.){
		// El ocre de la pintura delimita las fibras encendidas.
		float brasa=rust*smoothstep(.30,.59,l);
		float pulso=.5+.5*sin(rescoldo.y*3.4+altura*9.+l*4.);
		color*=1.-.19*rescoldo.x*(1.-rust);
		color+=vec3(.68,.30,.066)*brasa*rescoldo.x*(.37+.59*pulso);
		}
	}
	return color;
}
vec4 espectro(vec4 base,vec4 cara,vec2 q,float peso){
	float mask=1.-smoothstep(.53,1.,length(q/vec2(10.,12.)));
	float k=peso*mask*cara.a;
	vec3 tinta=paleta(cara.rgb,(rostros.y+q.y)*6./grid.y);
	float alpha=k+base.a*(1.-k);
	return vec4((tinta*k+base.rgb*base.a*(1.-k))/max(.001,alpha),alpha);
}
void fragment(){
	vec4 src=texture(TEXTURE,UV);
	if(all(equal(vec2(textureSize(TEXTURE,0)),extent))){
		vec2 tile=grid.xy;
		vec2 p=UV*extent/tile-cells.xy;
		if(eco>.001){
			vec2 cara=p*tile/6.-mix(rostros.xy,rostros.zw,phase);
			float tension=1.-smoothstep(.48,1.,length(cara/vec2(12.,14.)));
			vec2 sesgo=vec2(1.35*sin(rescoldo.y*19.+cara.y*.23)-cara.y*.19,1.05*cos(rescoldo.y*15.+cara.x*.14));
			p+=sesgo*eco*tension*6./tile;
		}
		if(agonia>.18){
			vec2 cuello=vec2(.57,.355);
			vec2 q=(p-cuello)*tile/6.;
			float giro=.59*smoothstep(.27,.64,agonia)*(1.-smoothstep(9.,22.,length(q)));
			p=cuello+mat2(vec2(cos(giro),-sin(giro)),vec2(sin(giro),cos(giro)))*q*6./tile;
		}
		vec2 layout=vec2(4.,grid.w);
		vec2 field=vec2(textureSize(flow,0))/layout;
		vec2 uv=(vec2(cells.x,grid.z)+clamp(p,.5/field,1.-.5/field))/layout;
		vec4 vectors=(texture(flow,uv)*255.-128.)*.25;
		float t=phase;
		// Reducir la mezcla en cortes rápidos o con oclusiones de mano y velo.
		float miss=length(vectors.xy+vectors.zw);
		float trust=1.-smoothstep(1.5,8.,miss);
		float blend=mix(smoothstep(.40,.60,t),t,trust);
		vec2 a=p-t*vectors.xy/field;
		vec2 b=p-(1.-t)*vectors.zw/field;
		vec4 left=sample_pose(current_pose,cells.xy,a,tile);
		vec4 right=sample_pose(other,cells.zw,b,tile);
		float alpha=mix(left.a,right.a,blend);
		src=vec4(mix(left.rgb*left.a,right.rgb*right.a,blend)/max(alpha,.001),alpha);
		src.rgb=paleta(src.rgb,p.y);
		vec2 escala=tile/6.;
		vec2 local=p*escala;
		vec2 q=local-mix(rostros.xy,rostros.zw,t);
		if(eco>.001 && abs(q.y)<19. && abs(q.x)<32.){
			float tiempo=rescoldo.y;
			// Pierden densidad antes de replegarse. El segundo eco sale más tarde.
			float deriva=sin(tiempo*10.+q.y*.13);
			float izq=smoothstep(.0,.76,eco);
			float der=smoothstep(.18,.98,eco);
			vec2 uno=q+vec2(11.+deriva*1.8+q.y*.12,3.+sin(tiempo*8.)*2.5)*izq;
			vec2 dos=q-vec2(9.-deriva*1.6-q.y*.15,3.+cos(tiempo*9.)*2.)*der;
			vec4 antes=texture(current_pose,(cells.xy+(rostros.xy+dos)/escala)*tile/extent);
			vec4 luego=texture(other,(cells.zw+(rostros.zw+uno)/escala)*tile/vec2(textureSize(other,0)));
			src=espectro(src,antes,dos,smoothstep(.31,1.,eco)*.32);
			src=espectro(src,luego,uno,smoothstep(.08,.95,eco)*.46);
		}
		if(rescoldo.x>.001 && src.a<.98){
			vec2 v=local*vec2(.19,.09)+vec2(-.7,2.9)*rescoldo.y;
			float n=ruido(v)*.64+ruido(v*2.6)*.36;
			vec2 d=vec2((n-.58)*14.,n*15.)*rescoldo.x;
			float bruma=0.;
			for(int i=1;i<=3;i++){
				vec2 delta=d*(float(i)*.48)/escala;
				float izq=texture(current_pose,(cells.xy+clamp(a+delta,.005,.995))*tile/extent).a;
				float der=texture(other,(cells.zw+clamp(b+delta,.005,.995))*tile/vec2(textureSize(other,0))).a;
				bruma+=mix(izq,der,blend)*.31;
			}
			float k=bruma*rescoldo.x*(1.-src.a);
			vec3 humo=mix(vec3(.033,.003,.013),vec3(.83,.039,.016),smoothstep(.39,.88,n));
			src=vec4((src.rgb*src.a+humo*k)/max(src.a+k,.001),src.a+k);
		}
		if(agonia>.13){
			float humo=ruido(local*vec2(.33,.085)+vec2(0.,agonia*6.));
			float polvo=ruido(local*1.4+agonia);
			float frente=1.18-(agonia-.13)*.89;
			float resto=frente-p.y+(humo-.5)*.33+(polvo-.5)*.14;
			src.rgb=mix(vec3(.95,.19,.024)*(.3+polvo),src.rgb,smoothstep(-.01,.095,resto));
			src.a*=smoothstep(-.08,.025,resto)*(1.-smoothstep(1.27,1.53,agonia));
		}
	}
	COLOR=src*ink;
}
