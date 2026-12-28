shader_type canvas_item;
render_mode unshaded;
uniform float semilla;
uniform float calor;
float borde(float a){
	return .812+.05*sin(3.*a+semilla)+.043*cos(a*5.-semilla)+.028*sin(8.*a)+.012*cos(17.*a+semilla);
}
float relieve(vec2 p){
	float r=length(p);
	float d=borde(atan(p.y,p.x)) - r;
	float labio=smoothstep(.55,.71,r)*smoothstep(-.02,.09,d);
	return .055*smoothstep(0.,.035,d)+.102*labio+.042*exp(-abs(r-.525)*78.)+.014*exp(-abs(r-.46)*105.)+.009*sin(atan(p.y,p.x)*29.)*labio;
}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	float a=atan(p.y,p.x);
	float d=borde(a)-r;
	float h=relieve(p);
	vec3 normal=normalize(vec3(h-relieve(p+vec2(.019,0)),h-relieve(p+vec2(0,.019)),.019));
	float luz=dot(normal,normalize(vec3(-.52,-.74,.56)));
	float grano=fract(52.982*fract(dot(floor(UV*92.),vec2(.06711,.005837))));
	vec3 c=vec3(.45,.04,.025)*(.47+max(-.35,luz))+vec3(.07,.012,.008);
	c+=vec3(.65,.34,.17)*pow(max(0.,luz),8.);
	c+=vec3(.22,.042,.008)*calor+.041*(grano-.5);
	c*=1.-.45*smoothstep(.48,.55,r)*(1.-smoothstep(.56,.66,r));
	float tinta=smoothstep(-.016,.015,d);
	vec2 sombra=p-vec2(.047,.09);
	float o=.8*smoothstep(-.08,.06,borde(atan(sombra.y,sombra.x))-length(sombra));
	COLOR=vec4(mix(vec3(.026,.006,.002),c,tinta),max(o,tinta));
}
