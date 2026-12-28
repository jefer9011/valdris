shader_type canvas_item;
uniform float foco = 0.;
uniform float gesto = 0.;
uniform float fuego = 1.;
varying vec4 tint;
void vertex(){ tint=COLOR; }

void fragment(){
	vec2 p=UV;
	float t=gesto;
	float soplo=foco*smoothstep(0.,.43,t)*exp(-1.8*max(0.,t-.88));
	p += vec2(.003*sin(44.*t),.004*sin(36.*t))*soplo;
	// Los puntos de suspensión son fijos y los dos tramos tienen longitudes distintas.
	float izq=1.-smoothstep(.204-.16*p.y,.221-.16*p.y,p.x);
	float der=smoothstep(.858,.917,p.x);
	float impulso=foco*exp(-1.26*t);
	p.x -= izq*smoothstep(.184,.405,p.y)*(1.-smoothstep(.40,.44,p.y))*.024*sin(10.2*t)*impulso;
	p.x -= der*smoothstep(.36,.76,p.y)*.058*sin(7.6*t)*impulso;
	vec4 c=texture(TEXTURE,p);
	vec2 d=(p-vec2(.377,.488))*vec2(.83,1.23);
	float zona=1.-smoothstep(.109,.285,length(d));
	float grieta=smoothstep(.06,.41,c.r-c.b)*zona;
	float calor=(.92+.08*sin(TIME*3.5)+soplo*(.94+.15*sin(t*17.)+.11*sin(t*29.)))*fuego;
	// Conservar la textura del hueso al retirar el reflejo naranja.
	vec2 veta=p-vec2(.39,.484);
	float ascuas=1.-smoothstep(.074,.135,length(vec2(.69*veta.x,veta.y+.21*veta.x)));
	vec3 carbon=vec3(1.,.88,.74)*dot(c.rgb,vec3(.3,.6,.1))*mix(.85,.40,ascuas);
	c.rgb=mix(c.rgb,carbon,(1.-min(1.,fuego))*zona);
	c.rgb+=vec3(1.,.44,.08)*grieta*(calor-min(1.,fuego))*.53;
	// Las motas se desprenden de la grieta y se enfrían antes de llegar al arco.
	float polvo=0.;
	for(int i=0;i<12;i++){
		float k=float(i);
		float u=clamp((t-.24-k*.092)*(.77+.16*cos(k*4.)),0.,1.);
		vec2 origen=vec2(.389+.077*sin(5.*k),.462-.36*u);
		origen.x+=u*(.13+.044*sin(u*8.+k));
		float r=length(p-origen);
		polvo+=(1.-smoothstep(.002,.008+.002*sin(k),r))*sin(3.14159*u)*foco;
	}
	float chispa=clamp(polvo,0.,1.);
	c.rgb=mix(c.rgb,vec3(1.,.69,.31),chispa/max(.001,c.a+chispa*(1.-c.a)));
	c.a+=chispa*(1.-c.a);
	COLOR=c*tint;
}
