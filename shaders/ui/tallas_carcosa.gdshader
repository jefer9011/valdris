shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D pigmento:source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 recorte;
uniform int tipo;
uniform float atencion;
uniform float tiempo_fuego;
uniform float mordida = -1.;

float zona(vec2 p,vec2 centro,vec2 radio){
	vec2 d=(p-centro)/radio;
	return 1.-smoothstep(.24,1.,dot(d,d));
}
void vertex(){
	vec2 p=UV;
	if(tipo==3){
		// Los pecíolos nacen a la izquierda de la muñeca. La copa queda fija.
		VERTEX.x*=recorte.z/recorte.w/.835;
		float lado=1.-smoothstep(.36,.48,p.x);
		float hoja=lado*(1.-smoothstep(.37,.505,p.y)*smoothstep(.132,.207,p.x));
		float flor=smoothstep(.52,.65,p.x)*(1.-smoothstep(.34,.40,p.y));
		float vida=atencion;
		float brote=smoothstep(.01,.19,mordida)*(1.-smoothstep(.22,.68,mordida));
		VERTEX.y+=hoja*(.48-p.x)*(.42*vida-.165+.062*brote);
		VERTEX.x-=hoja*(.48-p.x)*.054*vida;
		VERTEX.y+=flor*(p.x-.55)*(.36*vida-.24+.047*brote);
		VERTEX.x+=flor*(p.y-.21)*(.24*vida-.18);
		VERTEX.y+=flor*(.21-p.y)*(.25*vida-.22);
		float punta=smoothstep(.44,.72,p.y)*(1.-smoothstep(.79,.90,p.y));
		float dedos=smoothstep(.315,.4,p.x)*(1.-smoothstep(.70,.764,p.x));
		float instante=max(mordida,0.);
		float contraccion=smoothstep(.03,.32,instante)*(1.-smoothstep(.64,1.14,instante));
		float raiz=dedos*punta*contraccion;
		VERTEX.x+=raiz*(.014*sin(p.x*33.+p.y*10.+instante*8.)+.009*sin(p.y*18.-instante*10.));
		VERTEX.y+=raiz*(.021+.017*sin(32.*p.x+instante*9.));
		VERTEX.z+=raiz*.065;
	}

}
#include "res://shaders/ui/telon_carcosa.gdshaderinc"

void fragment(){
	vec2 p=UV;
	vec2 texel=1./vec2(textureSize(pigmento,0));
	vec2 coord=(recorte.xy+p*recorte.zw)*texel;
	// El hueco entre los tres penitentes se recorta sobre el atlas.
	float hueco=0.;
	float llama=0.;
	float t=tiempo_fuego;
	if(tipo==2){
		float x=abs(p.x-.505);
		float perfil=.422+.138*pow(clamp(x/.074,0.,1.),2.);
		perfil+=.036*smoothstep(.07,.137,x);
		float costado=.12+.068*(1.-smoothstep(.21,.32,p.y));
		hueco=(1.-smoothstep(costado-.006,costado+.002,x))*(1.-smoothstep(perfil-.01,perfil,p.y));
		float pulso=.55+.27*sin(10.*t)+.18*sin(17.3*t);
		float fuerza=smoothstep(.0,.12,mordida)*(1.-smoothstep(.72,1.16,mordida));
		llama=atencion*(.65+.15*pulso+.32*fuerza);
		float punta=hueco*(1.-smoothstep(.24,.5,p.y))*atencion;
		coord.x+=punta*.015*sin(7.*t+p.y*19.)*recorte.z*texel.x;
		coord.y-=punta*(.11*(1.-fuerza)+.034*sin(9.*t))*recorte.w*texel.y;
	}
	vec4 c=texture(pigmento,coord);
	if(tipo==1){
		// En estos huecos se superponen las piezas articuladas del visor.
		vec2 q=p*recorte.zw;
		if((abs(q.x-133.)<31. && q.y>115. && q.y<255.) ||
			(abs(q.x-196.)<32. && q.y>max(147.,145.+.74*(q.x-196.)) && q.y<281.) ||
			(abs(q.x-581.)<31. && q.y>max(153.,168.-.52*(q.x-545.)) && q.y<279.) ||
			(abs(q.x-630.)<25. && q.y>max(126.,139.-.82*(q.x-608.)) && q.y<225.)){
			c.a=0.;
		}
		// Interior de la garganta y lino en sombra detrás del mentón.
		float ancho=abs(q.x-(428.+.12*(q.y-200.)));
		float boca=(1.-smoothstep(46.,59.,ancho))*smoothstep(181.,210.,q.y)*(1.-smoothstep(369.,382.,q.y));
		vec3 pliegue=textureLod(pigmento,(recorte.xy+vec2(369.-.63*(q.x-378.),q.y-6.))*texel,1.).rgb;
		vec3 sombra=mix(vec3(.008,.004,.003),pliegue*.24,smoothstep(304.,389.,q.y));
		c.rgb=mix(c.rgb,sombra,boca);
		c.rgb*=1.-.67*boca*(1.-smoothstep(31.,48.,ancho));

	}
	if(tipo==0){
		// Fondo inmóvil tras el cuchillo y la mandíbula articulados.
		vec2 q=p*recorte.zw;
		float borde=213.+.183*q.x;
		float corte=smoothstep(borde-6.,borde+1.,q.y);
		// La abertura sigue la curva interior de los dientes hasta la peana.
		float hueco_boca=smoothstep(228.,241.,q.y)*(1.-smoothstep(291.,308.,q.y));
		float labio=146.+61.*hueco_boca;
		if(q.y>210. && q.y<279. && q.x<147.) c.a=0.;
		c.a*=1.-hueco_boca*(1.-smoothstep(labio-6.,labio+5.,q.x));
		float rama=1.-smoothstep(291.,302.,q.x+.57*(q.y-225.));
		float menton=1.-smoothstep(346.,352.,q.y+.41*max(0.,q.x-172.));
		float hueso=rama*menton*smoothstep(125.,130.,q.x)*smoothstep(277.,284.,q.y);
		float acero=corte*(1.-smoothstep(251.,260.,q.y-.21*q.x))*(1.-smoothstep(397.,403.,q.x));
		vec3 fondo=textureLod(pigmento,(recorte.xy+vec2(236.+(q.x-165.)*.72,352.+.69*(q.y-330.)))*texel,1.).rgb;
		vec3 sombra=mix(vec3(.003,.0015,.001),fondo*.57,smoothstep(284.,313.,q.y));
		c.rgb=mix(c.rgb,sombra,max(hueso,acero));
		c.rgb*=1.+vec3(.49,.37,.22)*atencion*zona(p,vec2(.47,.22),vec2(.32,.31));
	}
	if(tipo==3){
		float mano=smoothstep(.27,.49,p.y);
		float hojas=(1.-smoothstep(.44,.52,p.x))*(1.-mano);
		float petalo=smoothstep(.57,.66,p.x)*(1.-mano);
		float gris=dot(c.rgb,vec3(.33,.54,.13));
		vec3 seca=gris*vec3(.88,.64,.40)*.58+c.rgb*.20;
		vec3 viva=c.rgb*(1.+vec3(-.18,.27,-.21)*hojas+vec3(.28,.02,.02)*petalo);
		c.rgb=mix(c.rgb,mix(seca,viva,atencion),max(hojas,petalo));
		float polen=zona(p,vec2(.807,.192),vec2(.063,.054));
		c.rgb+=vec3(.37,.21,.032)*polen*atencion*smoothstep(.03,.28,c.r);
	}
	if(tipo!=0){
		float cenit=zona(p,vec2(.45,.28),vec2(.57,.54));
		if(tipo==3) cenit*=.32;
		if(tipo==1) cenit*=.29;
		if(tipo==4) cenit*=.54;
		c.rgb*=1.+vec3(.76,.52,.21)*atencion*cenit;
		c.rgb+=vec3(.031,.015,.004)*atencion*cenit;
	}
	if(tipo==2){
		float fuego=zona(p,vec2(.505,.404),vec2(.205,.258));
		float rescoldo=smoothstep(.08,.46,c.r-c.g*1.45);
		float gris=dot(c.rgb,vec3(.26,.66,.08));
		vec3 frio=mix(c.rgb*.81,gris*vec3(.33,.305,.28),rescoldo);
		vec3 vivo=c.rgb*(.84+fuego*.42)+vec3(.93,.216,.014)*fuego*.244;
		c.rgb=mix(frio,vivo,llama);
		c.a*=mix(1.,clamp(llama*1.19,0.,1.),hueco);
	}
	if(tipo==4){
		c.rgb=telon(p*recorte.zw,texel,c.rgb,vec3(.001,.0007,.0006),0.,mordida);
	}
	ALBEDO=c.rgb*(.93+.31*atencion);
	ALPHA=c.a;
}
