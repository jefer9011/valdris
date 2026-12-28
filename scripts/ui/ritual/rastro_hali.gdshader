shader_type canvas_item;
render_mode unshaded;

// La lámina se disuelve en la misma bruma que cubre el cambio de sala.
uniform sampler2D niebla : filter_linear, repeat_enable;
uniform vec4 recorte;
uniform float agua;
uniform float instante;
uniform float fuerza;
uniform vec3 pigmento;

void fragment() {
	vec2 p = UV;
	float bruma = texture(niebla, fract(SCREEN_UV * vec2(1.55,2.16) + vec2(.019*instante,.28))).a;
	float ola = texture(niebla, fract(vec2(SCREEN_UV.x*.87+.15*instante,SCREEN_UV.y*44.-.36*instante))).a;
	float veta = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
	// Bajo el arco solo aparece el reflejo. Las crestas interrumpen el contorno.
	p.y = mix(p.y, 1.-p.y, agua);
	p.x += agua*(ola-.31)*.107;
	p.y += agua*(ola-.31)*.015;
	vec2 delta = (p-.5)*2.;
	float borde = 1.-smoothstep(.52,1.02,dot(delta,delta)+.10*bruma);
	vec3 muestra = texture(TEXTURE,recorte.xy+clamp(p,vec2(0.),vec2(1.))*recorte.zw).rgb;
	float oro = max(0.,muestra.r-.27*muestra.b);
	float tinta = smoothstep(.025,.85,oro);
	float rotura = mix(1.,.36+.64*smoothstep(.11,.51,ola),agua);
	float pulso = smoothstep(.0,.26,instante)*(1.-smoothstep(.45,1.,instante));
	float densidad = borde*rotura*pulso*fuerza*(.69+.24*veta+.26*bruma);
	COLOR = vec4(vec3(.035,.031,.021)+pigmento*tinta,densidad);
}
