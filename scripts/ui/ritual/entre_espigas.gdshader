shader_type canvas_item;
render_mode unshaded;

// La cabeza queda quieta. El extremo deshilachado recibe la misma ráfaga
// que los tallos de espigas.gdshader. El viento viene ya calculado por la escena.
uniform vec4 aire; // tiempo, visibilidad, viento, noche
uniform float mies;
uniform vec2 corte;
uniform vec3 ocre;
uniform sampler2D bruma : filter_linear, repeat_enable;

void fragment() {
	vec2 p = UV;
	float veleta = smoothstep(.29,.92,p.y);
	float hilo = texture(bruma,fract(vec2(p.x*1.4,p.y*.55-aire.x*.043))).a;
	p.x -= veleta * (.052*aire.z + .025*(hilo-.31));
	vec2 uv = vec2(.483,.343)+clamp(p,.0,1.)*vec2(.182,.285);
	vec3 tela = texture(TEXTURE,uv).rgb;
	// Separar las hebras ocres del cielo frío que las rodea en la carta.
	float oro = max(0.,tela.r-.83*tela.b);
	float capa = smoothstep(.023,.118,oro);
	float capucha = 1.-smoothstep(.62,1.,length((p-vec2(.412,.264))*vec2(8.6,7.)));
	float silueta = max(capa,capucha);
	float grano = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
	float roce = texture(bruma,fract(vec2((p.x-.09*aire.z)*5.,p.y*.72))).a;
	float borde = corte.x + mies*(.113*roce+.058*aire.z);
	float bajo = 1.-smoothstep(borde-corte.y,borde,UV.y);
	float velo = smoothstep(.08,.17,p.y)*smoothstep(.0,.16,p.x)*(1.-smoothstep(.84,1.,p.x));
	float luz = smoothstep(.035,.63,oro);
	vec3 pano = mix(vec3(.109,.075,.056),ocre,luz);
	pano = mix(pano,pano*vec3(.68,.66,.72),aire.w);
	float alfa = silueta*velo*bajo*aire.y*(.76+.26*grano+.19*hilo);
	COLOR = vec4(pano,alfa);
}
