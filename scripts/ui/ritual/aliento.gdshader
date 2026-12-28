shader_type canvas_item;
render_mode unshaded;

// Coordenadas dentro de la lámina, también cuando es una celda del atlas.
uniform vec4 celda = vec4(0.,0.,1.,1.);
uniform vec4 torso;
uniform vec4 gesto;
uniform vec4 tela;
uniform vec2 aire;
uniform vec2 impulso;
uniform vec2 arrastre;
uniform float luz;

float peso(vec2 p, vec4 zona) {
	vec2 d = (p-zona.xy)/zona.zw;
	return 1.0-smoothstep(.09,1.,dot(d,d));
}

varying vec4 tinte;
void vertex() { tinte = COLOR; }
void fragment() {
	vec2 p = (UV-celda.xy)/celda.zw;
	vec2 borde = min(p,1.-p);
	float fijo = smoothstep(.0,.085,min(borde.x,borde.y));
	float pecho = peso(p,torso);
	float detalle = peso(p,gesto);
	float falda = peso(p,tela);
	vec2 delta = aire*pecho + impulso*detalle + arrastre*falda;
	vec2 margen = TEXTURE_PIXEL_SIZE*.5/celda.zw;
	vec2 q = clamp(p-delta*fijo,margen,1.-margen);
	vec4 tinta = texture(TEXTURE,celda.xy+q*celda.zw);
	tinta.rgb *= 1.+luz*detalle;
	COLOR = tinta*tinte;
}
