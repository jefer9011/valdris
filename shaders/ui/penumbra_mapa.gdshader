shader_type canvas_item;
uniform vec2 destino;
varying vec2 local;
void vertex(){
	local=VERTEX;
}
void fragment(){
	vec2 d=(local-destino)*vec2(.91,1.);
	float sombra=smoothstep(70.,306.,length(d));
	float borde=smoothstep(240.,715.,length(d));
	COLOR=vec4(.013,.019,.024,COLOR.a*(.33*sombra+.12*borde));
}
