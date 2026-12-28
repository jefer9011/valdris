shader_type canvas_item;

uniform float foco : hint_range(0.0, 1.0) = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	// Las tres mechas en la ilustración original. La derecha arde hacia abajo.
	vec2 p = UV * 1254.0;
	bool derecha = p.x > 850.0;
	vec2 mecha = derecha ? vec2(1077., 907.) : (p.x < 390. ? vec2(166.,360.) : vec2(631.,111.));
	float sentido = derecha ? 1. : -1.;
	vec2 local = p - mecha;
	float altura = local.y * sentido;
	float t = TIME * (7.1 + mecha.x * .002) + mecha.x;
	float pulso = .56*sin(t) + .29*sin(1.73*t) + .15*sin(3.37*t);
	float punta = smoothstep(0.,105.,altura) * (1. - smoothstep(26.,62.,abs(local.x)));
	float temblor = 12.*sin(t*.81) + 4.*sin(t*2.1);
	vec2 delta = vec2(temblor, sentido * (10.*pulso - 4.)) * punta * foco;
	vec4 tinta = texture(TEXTURE, UV - delta/1254.);
	vec2 d = local - vec2(temblor*.4, sentido*45.);
	float luz = exp(-dot(d,d)/5500.) * foco;
	tinta.rgb *= 1. + luz*(.23 + .32*pulso);
	float halo = luz*(.23 + .13*pulso)*(1. - tinta.a);
	tinta.rgb = mix(tinta.rgb, vec3(1.,.55,.13), halo/max(.001, tinta.a+halo));
	tinta.a += halo;
	COLOR = tinta*tint;
}
