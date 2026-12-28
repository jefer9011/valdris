shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float reloj=0.;
uniform float atencion=0.;
varying vec3 local;
varying float grupo;
void vertex(){
	local=VERTEX;
	grupo=round(COLOR.a*10.);
	float t=reloj;
	if(grupo==1.){
		VERTEX.z+=atencion*.053;
	}else if(grupo==2.){
		float h=max(0.,VERTEX.y+.44);
		VERTEX.x+=.092*h*sin(6.*t+local.y*4.+local.z*6.);
		VERTEX.y+=h*(.067*sin(8.*t+local.x*4.)+.09*atencion);
	}else if(grupo==3.){
		VERTEX.x+=max(0.,VERTEX.y)*(.058+.037*atencion)*sin(t*2.3+local.z*3.);
	}
}
void fragment(){
	vec3 n=normalize(NORMAL);
	if(n.z<0.)n=-n;
	float t=reloj;
	float grano=fract(sin(dot(floor(local*77.),vec3(13.32,34.52,17.61)))*1945.1);
	float luz=max(0.,dot(n,normalize(vec3(-.48,.74,.5))));
	float filo=max(0.,dot(n,normalize(vec3(.75,.38,-.12))));
	float tono=.29+.78*luz+.49*filo+.11*atencion;
	tono+=.15*(grano-.52)+.11*sin(74.*local.x+61.*local.y+grano*2.)*(1.-luz);
	vec3 pigmento=COLOR.rgb*tono;
	if(grupo==1.)pigmento+=vec3(.41,.38,.28)*atencion*smoothstep(.72,1.,sin(local.x*3.-t*4.));
	if(grupo==2.){
		float brasa=.5+.5*sin(local.x*7.+local.z*3.+t*6.);
		pigmento=vec3(1.,.15+.74*(1.-smoothstep(-.6,1.3,local.y))+.17*brasa,.03+.18*brasa);
		pigmento+=vec3(.0,.22,.41)*(1.-smoothstep(.12,.48,length(local.xz)))*(1.-smoothstep(.32,.95,local.y));
	}
	if(grupo==4.)pigmento=COLOR.rgb*(.95+.16*sin(6.*t)+atencion*.38);
	if(grupo==5.){
		vec2 q=(local.xy-vec2(0.,-.08))*vec2(1.54,1.);
		float r=length(q);
		float ang=atan(q.y,q.x);
		float nube=.5+.5*sin(3.*ang+9.*r-t*2.2+sin(5.*ang+t));
		float veta=smoothstep(.37,.95,nube)*smoothstep(.18,.88,r);
		pigmento=mix(vec3(.018,.061,.078),vec3(.32,.87,.79),.7*veta+.24*r);
		pigmento+=vec3(.56,.61,.57)*smoothstep(.82,.97,r)*(.45+.55*nube);
		pigmento+=vec3(.98,.83,.45)*(.51+atencion*.44)*(1.-smoothstep(.012,.052,abs(q.x)))*(1.-smoothstep(.0,.62,abs(q.y)));
	}
	ALBEDO=pow(max(pigmento,vec3(.0)),vec3(2.2));
}
