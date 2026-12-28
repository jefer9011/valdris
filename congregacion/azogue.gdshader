shader_type canvas_item;
uniform float reloj;
uniform float fase;
uniform int protegidas;
uniform int fisuras;
uniform float respuesta[7];
uniform float voces[7];
uniform sampler2D vetas : filter_linear, repeat_disable;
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
			// El mapa guarda núcleo, bisel y distancia de avance ponderada por el bisel.
		float pulso=respuesta[clamp(i,0,6)];
		if (pulso<0.0){
			vec2 cara=fract(hoja);
			float onda=abs(length((cara-vec2(.36,.54))*vec2(1.,1.18))-1.24*(1.+pulso));
			COLOR.rgb+=vec3(.64,.76,.83)*exp(-14.*onda)*pulso*pulso*blanco;
		}
		float carga=voces[clamp(i,0,6)];
		bool rota=(fisuras & (1<<i))!=0;
		if ((carga>0.0 || rota) && COLOR.a>.05 && i<7){
			vec2 d=TEXTURE_PIXEL_SIZE*1.42;
			vec3 centro=texture(vetas,UV).rgb;
			vec3 arriba=texture(vetas,UV-d).rgb;
			vec3 abajo=texture(vetas,UV+d).rgb;
			vec3 m=(centro*2.+arriba+abajo+texture(vetas,UV+vec2(d.x,-d.y)).rgb+texture(vetas,UV+vec2(-d.x,d.y)).rgb)/6.;
			float tramo=7.*m.b/max(m.g,.001);
			bool golpe=tramo>6.;
			float frente=carga-tramo;
			float visible=golpe ? float(rota) : smoothstep(-.035,.035,frente);
			float soporte=smoothstep(.018,.108,densidad)*smoothstep(.18,.95,COLOR.a);
			float grano=fract(sin(dot(floor(UV/TEXTURE_PIXEL_SIZE),vec2(41.71,15.17)))*1289.41);
			float filo=abajo.r-arriba.r;
			float destello=pow(max(0.,cos(27.*UV.y+19.*UV.x-1.68*reloj)),9.);
			float chispa=golpe ? 0. : (1.-smoothstep(.0,.21,abs(frente)))*smoothstep(.0,.055,fract(carga))*(1.-smoothstep(.91,1.,fract(carga)));
			float relieve=clamp(.32+.62*densidad+.32*filo+.22*grano+.24*destello+.54*chispa,0.,1.25);
			vec3 metal=mix(vec3(.38,.155,.034),vec3(1.37,.94,.32),relieve);
			if (golpe){
				// Porcelana abierta con un bisel pálido, distinto del oro heredado.
				float destape=max(0.,pulso);
				float bisel=clamp(.44+filo*2.6,0.,1.);
				metal=mix(vec3(.032,.012,.009),vec3(1.18,.96,.73),bisel);
				metal+=vec3(1.8,1.22,.78)*destape*destape;
				m.r=min(1.,m.r*1.62);
				m.g=min(1.,m.g*1.38);
			}
			vec3 barro=COLOR.rgb*(1.-m.g*(.85+.12*filo));
			barro+=vec3(.22,.13,.05)*max(0.,-filo)*m.g;
			COLOR.rgb=mix(COLOR.rgb,mix(barro,metal,min(1.,m.r*1.5)),visible*soporte);
			COLOR.rgb+=vec3(1.,.58,.13)*m.g*chispa*soporte*.84;
		}
	}
}
