shader_type canvas_item;
render_mode unshaded;
uniform vec2 pulso;
varying float borde;
varying float radio;

void vertex() {
	float x = INSTANCE_CUSTOM.x;
	float h = INSTANCE_CUSTOM.y;
	float viento = sin(pulso.x*2.1-x*.006)+.42*sin(pulso.x*3.4-x*.012);
	float curva = INSTANCE_CUSTOM.z + viento*h*.21;
	float tramo = VERTEX.x;
	float fin = step(1.5,VERTEX.y);
	float lado = mod(VERTEX.y,2.)*2.-1.;
	vec2 a;
	vec2 b;
	COLOR.rgb = mix(COLOR.rgb,vec3(.502,.416,.4),pulso.y*.76);
	if (tramo<6.) {
		float u=tramo/6.;
		float v=(tramo+1.)/6.;
		a=vec2(curva*u*u,-h*u);
		b=vec2(curva*v*v,-h*v);
		COLOR.rgb*=.62;
		COLOR.a*=.08+.72*mix(u,v,fin);
		radio=.5;
	} else {
		vec2 dir=normalize(vec2(curva*.77,-h*.47));
		vec2 lateral=vec2(dir.y,-dir.x);
		float k=mod(tramo-6.,9.);
		float escala=min(1.,h*.009);
		a=vec2(curva,-h)-dir*k*3.65*escala;
		b=a+(dir*5.+lateral*(mod(k,2.)*7.2-3.6))*escala;
		radio=1.075*escala;
		if (tramo>=15.) {
			a=b;
			b+=dir*(13.-k*.75)*escala;
			radio=.325;
		}
	}
	vec2 tangente=normalize(b-a);
	borde=lado*(radio+.75);
	VERTEX=mix(a,b,fin)+borde*vec2(-tangente.y,tangente.x);
}

void fragment() {
	float pixel=max(fwidth(borde),.45);
	COLOR.a*=clamp((radio-abs(borde))/pixel+.5,0.,min(1.,2.*radio/pixel));
}
