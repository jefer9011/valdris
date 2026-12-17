shader_type canvas_item;
uniform float reloj;
uniform float fase;
uniform int protegidas;
void fragment(){
	if (abs(1./TEXTURE_PIXEL_SIZE.x-1774.)<.5 && abs(1./TEXTURE_PIXEL_SIZE.y-887.)<.5){
		vec2 hoja=UV*vec2(4.,2.);
		int i=int(hoja.x)+4*int(hoja.y);
		float densidad=dot(COLOR.rgb,vec3(.29,.58,.13));
		float blanco=smoothstep(.062,.82,densidad);
		vec3 porcelana=vec3(.95,.966,1.)*(.049+.91*pow(blanco,.48))+.055*densidad;
		COLOR.rgb=mix(COLOR.rgb,porcelana,fase);
		if ((protegidas & (1<<i))!=0){
			vec2 xy=fract(hoja);
			float l=dot(COLOR.rgb,vec3(.29,.58,.13));
			float luz=smoothstep(.11,.59,l);
			float eje=xy.x+.37*xy.y+.08*sin(8.*xy.y+1.7*l)+.21*l;
			float paso=1.84*fract(.28*reloj+.173*float(i))-.16;
			float brillo=exp(-abs(eje-paso)*12.)+.43*exp(-abs(eje-paso+.104)*40.);
			vec3 pan=vec3(1.0,.68,.22)*l*1.15;
			COLOR.rgb=mix(COLOR.rgb,pan,.48*(1.-fase))+vec3(.132,.062,.008)*luz*(1.-fase);
			COLOR.rgb+=vec3(1.,.78,.32)*brillo*luz*.87;
			COLOR.rgb=mix(COLOR.rgb,vec3(1.,.737,.28),fase*brillo*.73*luz);
		}
	}
}
