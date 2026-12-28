shader_type canvas_item;
render_mode unshaded;

// El telón debe poder cubrir el cambio de escena aun con la GPU en frío.
// A cierre 1 todos los píxeles son opacos. A 0 no queda ni el filo.
uniform sampler2D lamina : source_color, filter_linear, repeat_disable;
uniform sampler2D bruma : filter_linear, repeat_enable;
uniform vec4 zona = vec4(0.,0.,1.,1.);
uniform vec2 centro;
uniform float amplitud;
uniform float cierre;
uniform float reloj;
uniform float sangre;
uniform float folio;
uniform float regreso;
uniform float pulso;
uniform vec2 portal=vec2(-1.);
uniform bool abriendo=false;

float neblina(vec2 p) {
	return texture(bruma,fract(p)).a;
}

void fragment() {
	vec2 p = UV - .5;
	float ratio = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 plano = p * vec2(ratio, 1.);
	float grano = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
	float humo = neblina(UV*vec2(.95,.78)+vec2(.031*reloj,.14));
	float sombra = neblina(UV*vec2(1.55,2.16)-vec2(.019*reloj,.28));
	float hilo = neblina(UV*vec2(31.,.85)+vec2(.012*reloj,0.));
	float raspa = neblina(UV*vec2(1.2,37.)+vec2(.015*reloj,0.));
	float papel = (humo-.30)*.19 + (sombra-.3)*.11 + (grano-.5)*.028;
	// La boca del arco se cierra de lado. Un tajo oblicuo y una línea de
	// agua comparten los pigmentos, con tiempos y recorridos distintos.
	float eje = p.x + .065*p.y - .107 + .075*regreso;
	float arco = abs(eje)*1.39 + .28*p.y*p.y + .145*hilo;
	float herida = abs(p.y+.345*p.x-.025)*1.36 + .205*raspa;
	float orilla = .5-p.y + .13*raspa + .037*p.x;
	float trazo = mix(mix(arco,herida,sangre),orilla,folio);
	float borde = trazo + papel + cierre*1.82 - 1.47;
	// Tinta desde la boca de la talla. El segundo paño abre sobre la estampa.
	if(portal.x>=0.){
		vec2 escala=vec2(ratio,1.);
		float alcance=length(max(portal,1.-portal)*escala);
		float distancia=length((UV-portal)*escala)/alcance;
		float expansion=cierre*1.26-distancia-.048+papel*.64;
		float pliegue=abs(UV.x-.315+.044*p.y+.037*(hilo-.5));
		float abertura=pliegue-.96*(1.-cierre)+.17+papel*.43;
		borde=abriendo ? abertura : expansion;
	}
	float tapa = mix(smoothstep(-.12,.02,borde),smoothstep(-.015,.014,borde),.58);
	if(portal.x>=0.){
		tapa=mix(tapa,1.,smoothstep(.87,.99,cierre));
		if(abriendo) tapa*=smoothstep(0.,.23,cierre);
	}
	float filo = (1.-smoothstep(.0,.012,abs(borde-.016))) * (.17+.83*grano);
	float polvo = smoothstep(.74,.99,grano)*(1.-smoothstep(.02,.12,abs(borde-.02)));
	float aparicion = smoothstep(.36,.96,cierre);
	float nivel = .175 + .034*folio + .107*sangre;
	float agua = smoothstep(nivel-.002,nivel+.002,p.y);
	float onda = neblina(vec2(UV.x*.87+.15*reloj,p.y*44.-.36*reloj));
	vec2 toma = plano;
	toma.y = mix(p.y,2.*nivel-p.y+(onda-.3)*.124,agua);
	toma.x += agua*(onda-.35)*.056;
	toma *= amplitud*(1.03-.05*aparicion-.014*pulso);
	vec2 dim = vec2(textureSize(lamina,0))*zona.zw;
	vec2 uv = centro + toma*vec2(dim.y/dim.x,1.);
	vec2 margen = min(uv,1.-uv);
	float valido = smoothstep(0.,.078,min(margen.x,margen.y));
	vec3 tinta = texture(lamina,zona.xy+zona.zw*clamp(uv,.001,.999)).rgb;
	float luz = dot(tinta,vec3(.32,.56,.12));
	float radio = dot(plano*vec2(1.,1.58),plano*vec2(1.,1.58));
	float reserva = 1.-smoothstep(.025,.59,radio + .9*papel);
	reserva *= 1.-regreso*folio*.88;
	float barniz = smoothstep(.047,.58,luz + papel*.24);
	vec3 oro = mix(vec3(.82,.695,.395),vec3(.79,.175,.085),sangre);
	vec3 fondo = vec3(.023,.021,.022)+vec3(.047,.037,.021)*(humo+sombra*.6+grano*.28);
	vec3 estampa = mix(oro*(barniz*.69+luz*.46),tinta,.22+folio*.15);
	estampa *= valido*reserva*(1.-agua*(.91-.55*onda));
	float costura = (1.-smoothstep(.0002,.0015,abs(p.y-nivel)))*reserva;
	vec3 col = fondo + aparicion*(estampa+oro*costura*(.08+.45*onda));
	if(portal.x>=0.) oro*=.49;
	col += oro*(filo*.83+polvo*.27+.09*(1.-smoothstep(.01,.09,abs(borde))));
	COLOR = vec4(col,tapa*smoothstep(0.,.12,cierre));
}
