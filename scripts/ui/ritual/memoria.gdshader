shader_type canvas_item;
// Reloj local, intensidad del estado y acento de la acción.
uniform vec3 pulse;
uniform int room;
uniform vec4 verdict : source_color;
varying vec4 tint;
void vertex(){tint=COLOR;}
float pool(vec2 d){return exp(-dot(d,d));}
void fragment(){
	vec2 p=UV;
	float t=pulse.x;
	float state=pulse.y;
	float beat=pulse.z;
	float floorline=room==1?.625:(room==0?.556:.567);
	// Cada pintura tiene un horizonte propio. Alinear sin deformar los apoyos.
	p.y+= (floorline-.46)*smoothstep(-.06,.46,p.y)*(1.-smoothstep(.47,1.,p.y));
	vec3 light=vec3(0.);
	float exposure=.84;
	float water=smoothstep(floorline,floorline+.08,p.y);
	if(room==0 || room==4){
		float phase=p.y*332.+t*2.+sin(42.*p.x+t*.7);
		float swell=sin(phase)*.48+sin(phase*.53+t+24.*p.x)*.52;
		p.x+=swell*water*(room==4?.004:.0016);
		p.y+=water*.0013*sin(phase*1.3);
		if(room==4){
			float shine=(1.-state)*(.11+.036*sin(t*2.)+beat*.17);
			light+=verdict.rgb*shine*pool((p-vec2(.493,.503))/vec2(.18,.14));
			light+=verdict.rgb*shine*water*(.54+.42*swell)*pool((p-vec2(.48,.65))/vec2(.11,.26));
			exposure=.92-.14*state;
		}else{
			// Vaho plateado detrás de la jauría.
			light+=vec3(.083,.108,.143)*pool((p-vec2(.68+.08*sin(t*.54),.464))/vec2(.39,.142));
			exposure=.76;
		}
	}else if(room==1){
		float mirror=pool((p-vec2(.511,.273))/vec2(.058,.211));
		float ray=p.x+.34*p.y-.594-.033*sin(t*1.3);
		light+=vec3(1.,.78,.37)*mirror*(.094+state*.27+beat*.18)*exp(-abs(ray)*35.);
		light+=vec3(.23,.142,.044)*water*pool((p-vec2(.51,.701))/vec2(.095,.21))*(.47+state);
	}else if(room==2){
		float stage=pool((p-vec2(.482,.561))/vec2(.34,.36));
		light+=vec3(.26,.022,.013)*stage*(.17+state*(.65+.28*sin(5.*t))+beat*.44);
		float row=pool((p-vec2(.50,.558))/vec2(.39,.012));
		light+=vec3(.17,.079,.032)*row*(.6+.35*sin(5.*t));
		exposure=.81;
	}else if(room==3){
		float crack=pool((p-vec2(.42,.401))/vec2(.052,.38));
		light+=vec3(.58,.39,.81)*crack*(.081+.052*sin(t*1.6)+state*.17+beat*.24);
		light+=vec3(.96,.59,.25)*pool((p-vec2(.552,.34))/vec2(.048,.091))*(.096+.041*sin(8.*t));
		exposure=.79;
	}
	vec4 ink=texture(TEXTURE,p);
	ink.rgb=(ink.rgb*exposure+light)*(1.-.63*smoothstep(.567,.83,UV.y));
	if(room==5){
		ink=texture(TEXTURE,UV);
		ink.a*=1.-smoothstep(.225,.40,UV.y);
	}
	COLOR=ink*tint;
}
