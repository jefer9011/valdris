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
void fragment(){
	vec4 src=texture(TEXTURE,UV);
	if(all(equal(vec2(textureSize(TEXTURE,0)),extent))){
		vec2 tile=grid.xy;
		vec2 p=UV*extent/tile-cells.xy;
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
		if(rot>0.){
			float l=dot(src.rgb,vec3(.299,.587,.114));
			vec3 cold=mix(vec3(.023,.012,.052),vec3(.49,.66,.59),smoothstep(.045,.61,l));
			cold=mix(cold,vec3(.96,.93,.53),smoothstep(.56,1.,l));
			float rust=smoothstep(.09,.23,src.r-src.g)*smoothstep(.035,.13,src.g-src.b)*(1.-smoothstep(.40,.62,l));
			cold=mix(cold,vec3(.69,.109,.076)*(.38+l),rust);
			src.rgb=mix(src.rgb,cold,rot);
			if(rescoldo.x>0.){
				// El ocre de la pintura delimita las fibras encendidas.
				float brasa=rust*smoothstep(.30,.59,l);
				float pulso=.5+.5*sin(rescoldo.y*3.4+p.y*9.+l*4.);
				src.rgb*=1.-.19*rescoldo.x*(1.-rust);
				src.rgb+=vec3(.68,.30,.066)*brasa*rescoldo.x*(.37+.59*pulso);
			}
		}
	}
	COLOR=src*ink;
}
