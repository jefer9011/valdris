shader_type canvas_item;
varying vec4 tint;
void vertex(){ tint=COLOR; }
void fragment(){
	vec2 p=UV;
	// Lleva el borde de la nave por encima de los apoyos sin inclinar las columnas.
	p.y+=.19*smoothstep(.05,.50,UV.y)*(1.-smoothstep(.50,1.,UV.y));
	vec4 stone=texture(TEXTURE,p)*tint;
	stone.rgb*=1.-.46*smoothstep(.58,.88,UV.y);
	COLOR=stone;
}
