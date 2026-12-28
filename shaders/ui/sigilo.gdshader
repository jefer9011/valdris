shader_type canvas_item;
uniform float lado_icono = 220.;
uniform float foco = 0.;
uniform float gesto = 0.;
uniform float rotura = 0.;
varying vec4 tint;

void vertex(){
	tint = COLOR;
	// Dejar espacio al extremo de la lengua y a las dos mitades del lacre.
	VERTEX += (UV-.5)*.82*lado_icono;
	UV = (UV-.5)*1.82+.5;
}

void fragment(){
	float t = gesto*foco;
	float tirar = smoothstep(.06,.39,t)*(1.-smoothstep(.39,.65,t));
	tirar += .42*smoothstep(.56,.70,t)*(1.-smoothstep(.70,.98,t));
	float abrir = smoothstep(.04,.81,rotura);
	vec2 p = UV;
	float linea = p.x-.44+.19*(p.y-.49)+.014*sin(p.y*74.)+.006*sin(p.y*173.);
	float lado = sign(linea);
	float corte = smoothstep(.04,.55,rotura);
	float hueco = corte*(.018+.095*abrir);
	p.x -= lado*hueco;
	p.y -= lado*.045*abrir;
	// La raíz queda prendida a la aguja. La punta se recoge antes de soltar el hilo.
	vec2 eje = vec2(.655,.806);
	float libre = smoothstep(.61,.76,p.x)*smoothstep(.665,.755,p.y);
	float a = libre*(.43*tirar - .82*abrir);
	p = eje + mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(p-eje);
	float hilo = 1.-smoothstep(.014,.13,abs(p.x-.148-.50*p.y));
	p.x += .013*tirar*hilo*sin(p.y*26.)*smoothstep(.634,.735,p.y);
	vec2 sello = (p-vec2(.444,.489))/vec2(.181,.183);
	float borde = smoothstep(.36,.95,sello.x+sello.y)*(1.-smoothstep(.88,1.2,length(sello)));
	float tension = tirar*borde;
	p += vec2(.006,.012)*tension;
	vec4 c = texture(TEXTURE,clamp(p,vec2(0.),vec2(1.)));
	if (any(lessThan(p,vec2(0.))) || any(greaterThan(p,vec2(1.))) || abs(linea)<hueco) c.a=0.;
	c.rgb *= 1.+.25*tension;
	c.a *= 1.-smoothstep(.59,1.,rotura);
	COLOR = c*tint;
}
