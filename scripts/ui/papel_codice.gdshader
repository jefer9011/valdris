shader_type canvas_item;
render_mode unshaded;
uniform sampler2D estampa : source_color, filter_linear;
uniform sampler2D anterior : source_color, filter_linear;
uniform bool grajo;
uniform bool era_grajo;
uniform float proporcion;
uniform float fundido = 1.;
uniform float revelar = 1.;
uniform float semilla;
uniform float semilla_previa;
uniform float revelado_previo = 1.;
uniform float aspecto = 0.67;
float grano(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.005837))));}
float fibra(vec2 p){
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	vec2 i=floor(p);
	return mix(mix(grano(i),grano(i+vec2(1,0)),f.x),mix(grano(i+vec2(0,1)),grano(i+vec2(1,1)),f.x),f.y);
}
vec3 impresion(vec3 arte, vec2 p, vec2 q, float n, float veta, float avance, float origen){
		float luz=dot(arte,vec3(.299,.587,.114));
		float tinta=smoothstep(.08,.79,luz+.085*(n-.5)+.035*sin(p.y*2.2+p.x*.7));
		vec3 lamina=vec3(.059,.037,.034)+tinta*vec3(.91,.70,.42)+.19*arte;
		if(avance<1.){
			vec2 z=p+vec2(origen*31.,origen*17.);
			float veta_tinta=.49*fibra(z*.012)+.26*fibra(z*.032)+.15*fibra(z*.085)+.07*veta+.03*n;
			float mancha=veta_tinta+.28*(.41-length(q))+.12*cos(q.x*12.+q.y*6.+origen);
			float nivel=.44+avance*.84;
			float borde_tinta=smoothstep(nivel-.025,nivel+.022,mancha);
			float costra=exp(-abs(mancha-nivel)*86.);
			vec3 negro=vec3(.018,.012,.016)+.017*veta+.012*n;
			lamina=mix(lamina,negro,borde_tinta)+costra*vec3(.12,.074,.034);
		}
		return lamina;
}
void fragment(){
	vec2 p=UV*vec2(1540.,846.);
	float x=abs(p.x-770.);
	float borde=min(770.-x,min(p.y,846.-p.y));
	float n=grano(floor(p));
	float veta=fibra(p*.29);
	float nube=fibra(p*.013)*.6+fibra(p*.039)*.4;
	float d=borde+nube*5.+veta;
	vec3 color=vec3(.119,.087,.078)+vec3(.075,.055,.039)*(nube-.5)+.044*(n-.5)+.025*(veta-.5);
	if(p.x<770.){
		vec2 q=(p-vec2(388,408))/vec2(684,484);
		vec2 uv=q*min(vec2(1.),vec2(1.413/aspecto,aspecto/1.413))+.5;
		if(grajo) uv.y-=.15;
		vec3 lamina=impresion(texture(estampa,uv).rgb,p,q,n,veta,revelar,semilla);
		if(fundido<1.){
			vec2 viejo=q*min(vec2(1.),vec2(1.413/proporcion,proporcion/1.413))+.5;
			if(era_grajo) viejo.y-=.15;
			float tinta_nueva=smoothstep(.0,.65,fundido*1.35-.45*nube-.24*length(q));
			lamina=mix(impresion(texture(anterior,viejo).rgb,p,q,n,veta,revelado_previo,semilla_previa),lamina,tinta_nueva);
		}
		float mascara=1.-smoothstep(.30,.52,length(q*vec2(.91,1.))+.18*(nube-.5)+.04*(veta-.5));
		color=mix(color,lamina,mascara);
	}
	color*=.59+.41*smoothstep(0.,95.,borde);
	if(d<26.)color=vec3(.39,.27,.16)*(.75+.24*sin(d*3.3)+n*.18);
	if(borde<12.)color=vec3(.235,.092,.068)*(.55+n*.36+veta*.32);
	if(abs(borde-7.)<.8)color=vec3(.58,.38,.19);
	color*=.22+.78*smoothstep(0.,48.,x);
	color+=vec3(.076,.054,.031)*exp(-abs(x-27.)*.065);
	COLOR=vec4(color,1.);
}
