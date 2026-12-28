shader_type canvas_item;
uniform int pieza;
uniform float foco;
uniform float gesto;
uniform bool combate;
uniform float armada=0.;
uniform bool alivio=false;
uniform float reloj;
varying vec4 tinta;
varying vec4 ojo;
varying vec4 rueda;
float intervalo(float t,float a,float b,float c,float d){
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t));
}
void vertex(){
	tinta=COLOR;
	float t=reloj;
	float ciclo=mod(t,9.7);
	float cansancio=.54*intervalo(ciclo,2.6,4.32,4.39,4.51)+.32*intervalo(ciclo,7.6,8.43,8.52,8.64);
	float temblor=.032*sin(t*49.)*cansancio;
	float tiro=foco*intervalo(gesto,.086,.155,.39,1.);
	float soltar=alivio ? tiro : 0.;
	float tension=max(armada,alivio ? 0. : tiro);
	float cerrar=mix(cansancio+temblor,-.21,tension);
	cerrar=mix(cerrar,1.,alivio ? intervalo(gesto,.04,.21,.59,.94)*foco : 0.);
	ojo=vec4(cerrar,tension,.026*armada+.006*sin(t*1.43)*(1.-armada),.023*cansancio);
	float angulo=.79*tension-.52*soltar-.055*cansancio;
	rueda=vec4(cos(angulo),sin(angulo),.011*sin(t*1.8)+.024*tiro,.012*tiro);
}
void fragment(){
	vec2 p=UV;
	vec2 eje=vec2(.806,.738);
	vec2 d=p-eje;
	// Separar el trinquete del puente fijo y de los dos tensores.
	float puente=intervalo(d.y,-.042,-.028,.029,.041)*(1.-smoothstep(-.07,-.045,d.x));
	float radio=length(d);
	vec2 alambre=p;
	float tramo=intervalo(p.x,.40,.47,.74,.80)*intervalo(p.y,.46,.56,.81,.88);
	alambre.y+=tramo*rueda.w*(1.-smoothstep(.72,.75,p.y)*2.);
	alambre.x+=rueda.z*(1.-smoothstep(.09,.36,p.x))*(1.-smoothstep(.10,.34,p.y));
	vec2 q=alambre;
	// La piel cubre el iris. El globo se mueve independientemente del borde de las pestañas.
	float x=p.x;
	float arco=intervalo(x,.16,.255,.378,.46);
	float arriba=.588+1.48*(x-.353)*(x-.353)+.043*(1.-smoothstep(.17,.337,x));
	float abajo=.716-1.8*(x-.318)*(x-.318);
	float cierre=ojo.x*arco;
	float alto=arriba+(abajo-arriba)*.80*cierre;
	float bajo=abajo-(abajo-arriba)*.24*cierre;
	float piel=clamp((p.y-.513)/max(.01,alto-.513),0.,1.)*clamp((.807-p.y)/max(.01,.807-bajo),0.,1.);
	float mucosa=arco*smoothstep(.0,.025,bajo-alto)*smoothstep(alto,alto+.009,p.y)*(1.-smoothstep(bajo-.01,bajo,p.y));
	vec2 iris=p-vec2(.323,.613)-vec2(ojo.z,-ojo.w);
	float pupila=1.-smoothstep(.018,.065,length(iris));
	vec2 globo=p+vec2(-ojo.z, ojo.w)+iris*.58*pupila*ojo.y;
	globo.y=clamp(globo.y,arriba+.006,max(arriba+.006,abajo-.008));
	q.y-=mix(alto-arriba,bajo-abajo,smoothstep(alto-.002,max(alto+.003,bajo),p.y))*piel;
	q=mix(q,globo,mucosa);
	vec4 c=texture(TEXTURE,clamp(q,vec2(0.),vec2(1.)));
	float borde=1.-smoothstep(.001,.009,abs(p.y-alto));
	c.rgb*=1.-.61*borde*arco*max(cierre,0.);
	c.rgb+=vec3(.19,.129,.054)*ojo.y*mucosa*(1.-pupila);
	// Girar solo las púas. El eje queda debajo de los cables.
	vec2 r=mat2(vec2(rueda.x,-rueda.y),vec2(rueda.y,rueda.x))*d;
	vec2 uv=eje+r;
	vec4 metal=texture(TEXTURE,clamp(uv,vec2(0.),vec2(1.)));
	// Conservar los cables sobre los dientes incluso cuando cruzan el radio.
	float corte=(1.-smoothstep(-.119,-.11,r.x))*(1.-smoothstep(.032,.043,r.y));
	float brazo=(1.-smoothstep(-.093,-.062,r.x))*intervalo(r.y,-.043,-.031,.028,.044);
	float cable=(1.-smoothstep(.009,.014,abs(r.y-.546*r.x-.018)))*(1.-smoothstep(-.08,-.055,r.x));
	metal.a*=1.-max(corte,max(brazo,cable));
	if(any(lessThan(uv,vec2(0.)))||any(greaterThan(uv,vec2(1.))))metal.a=0.;
	float zona=smoothstep(.046,.062,radio)*(1.-smoothstep(.207,.218,radio));
	float hilo=(1.-smoothstep(.006,.011,abs(alambre.y-eje.y-.546*d.x-.018)))*(1.-smoothstep(-.068,-.048,d.x));
	float fijo=max(hilo,max(puente,(1.-smoothstep(-.119,-.11,d.x))*(1.-smoothstep(.032,.043,d.y))));
	vec4 fondo=mix(c,metal,zona);
	float sobre=fijo*c.a;
	fondo.rgb=mix(fondo.rgb,c.rgb,sobre);
	fondo.a=max(fondo.a,sobre);
	c=fondo;
	if(any(lessThan(q,vec2(0.)))||any(greaterThan(q,vec2(1.))))c.a=0.;
	COLOR=c*tinta;
}
