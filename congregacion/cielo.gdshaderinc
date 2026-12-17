// Estratos de ceniza suspendida. Coordenadas continuas incluso al cruzar el eje polar.
float grano(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.113,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float bruma(vec2 x){
	vec2 f=fract(x),i=floor(x);
	f=f*f*(3.-2.*f);
	return mix(mix(grano(i),grano(i+vec2(1,0)),f.x),mix(grano(i+vec2(0,1)),grano(i+1.),f.x),f.y);
}
float polvo(vec2 p){
	float n=0.;
	float g=.52;
	for(int i=0;i<5;i++){
		n+=g*bruma(p);
		p=mat2(vec2(1.67,1.24),vec2(-1.24,1.67))*p+17.4;
		g*=.51;
	}
	return n;
}
vec2 rotar(vec2 p,float a){
	return p*cos(a)+vec2(-p.y,p.x)*sin(a);
}
float astros(vec2 p,float t){
	vec2 id=floor(p);
	float h=grano(id);
	vec2 c=fract(p)-.25-.5*vec2(grano(id+12.),grano(id-5.));
	return smoothstep(.83,1.,h)*exp(-length(c)*16.)*(.75+.25*sin(h*221.+t*1.4));
}
vec4 cielo(vec2 p,float t,float detalle) {
	float r=length(p);
	if(r>1.29){return vec4(0.);}
	vec2 v=rotar(p,.105*t-r*2.8);
	float n=polvo(v*3.3+vec2(.038*t,4.));
	float h=polvo(v*7.1+vec2(3.*n,1.6*n-.09*t));
	float velo=smoothstep(.32,.84,r+.23*n)*(1.-smoothstep(.9,1.32,r+.11*h));
	float gas=smoothstep(.27,.82,.46*n+.54*h)*velo;
	float brasa=abs(r-.92+(h-.5)*.37);
	float oro=exp(-brasa*17.)*smoothstep(.24,.65,n);
	float filo=abs(r-.943+.009*(n-.5));
	float borde=exp(-filo*135.)*(.68+.42*h)+.24*exp(-filo*28.);
	float estrellas=(astros(rotar(p,t*.045)*31.,t)+.47*astros(rotar(p,t*.022)*58.,t))*smoothstep(.28,.68,r);
	vec3 col=vec3(.006,.003,.014)+mix(vec3(.105,.108,.255),vec3(.49,.325,.426),h)*gas;
	col+=vec3(.37,.48,.69)*velo*smoothstep(.55,.82,h);
	col+=vec3(1.,.62,.24)*(borde+.42*oro)+vec3(1.,.88,.69)*estrellas*detalle;
	float alfa=max(1.-smoothstep(.9,1.105,r),min(1.,2.3*gas+oro+estrellas)*velo);
	return vec4(col,alfa);
}
