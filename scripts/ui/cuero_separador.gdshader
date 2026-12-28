shader_type canvas_item;
render_mode unshaded;
uniform float realce;
uniform float semilla;
uniform vec3 cuero : source_color;
uniform float altura;
float hash(vec2 p){
	return fract(52.982*fract(dot(p,vec2(.06711,.005837))));
}
float ruido(vec2 p){
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	vec2 i=floor(p);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=UV*vec2(216.,altura);
	vec2 q=p+vec2(semilla,17.);
	float grano=hash(floor(q));
	float veta=ruido(q*vec2(.32,.52));
	float mancha=ruido(q*.051);
	float lado=min(p.x,216.-p.x);
	float d=min(min(lado,p.y),.707*(lado+p.y-11.))+.88*(veta-.5)+.52*(grano-.5);
	float roce=(1.-smoothstep(0.,9.,d))*smoothstep(.27,.79,mancha*.52+veta*.33+grano*.25);
	vec3 piel=cuero*(.58+mancha*.44+veta*.26+realce*.34)+.084*(grano-.5);
	piel+=vec3(.55,.34,.145)*(roce*.86+.6*exp(-abs(d-1.)*2.));
	piel*=.64+.36*smoothstep(2.,5.,d);
	piel*=1.-.47*exp(-abs(d-9.)*1.6);
	piel*=1.-.72*smoothstep(altura-15.,altura,p.y);
	COLOR=vec4(piel,smoothstep(-.5,.55,d));
}
