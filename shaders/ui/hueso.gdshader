shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 lugar;
uniform int parte;
uniform float luz;
float polvo(vec3 p){
	vec3 q=fract(p*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void vertex(){lugar=VERTEX;}
void fragment(){
	vec3 n=normalize(NORMAL);
	if(parte==2 && n.z<0.) n=-n;
	vec3 l=normalize(vec3(-.39,.82,.52));
	float dif=max(dot(n,l),0.);
	float borde=max(dot(n,normalize(vec3(.9,.44,-.53))),0.);
	float grano=polvo(floor(lugar*108.))-.5;
	float veta=polvo(floor(lugar*28.))-.5;
	float tono=.155+dif*1.09+.31*borde+.156*luz;
	if(parte<2){
		float costra=.5+.5*sin(lugar.x*14.+sin(lugar.y*23.)+sin(lugar.z*17.)+veta*2.);
		tono*=.73+.27*costra;
	}
	vec3 c=COLOR.rgb*tono*(1.+.46*grano+.28*veta);
	if(parte==3){
		float filo=pow(max(dot(n,normalize(l+VIEW)),0.),19.);
		c+=vec3(1.,.85,.61)*filo*.72;
	}
	if(parte>=4)c=COLOR.rgb*(1.15+luz*.32);
	ALBEDO=c;
}
