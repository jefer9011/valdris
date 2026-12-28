shader_type canvas_item;

uniform sampler2D recuerdo : source_color, filter_linear_mipmap, repeat_disable;
uniform float paso : hint_range(0.,1.) = 0.;
uniform float foco : hint_range(0.,1.) = 0.;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 original = texture(TEXTURE,UV);
	// Solo se restaura el relieve dañado. El pelo y el segundo perfil no se sustituyen.
	vec2 zona = (UV - vec2(.239,.46)) / vec2(.155,.233);
	float cara = 1. - smoothstep(.70,1.,length(zona));
	float eje = UV.x + .24*(UV.y-.46);
	float distancia = mix(-.54,1.32,paso) - eje;
	float memoria = smoothstep(-.18,.02,distancia)*(1.-smoothstep(.31,.61,distancia));
	vec3 metal = mix(original.rgb,texture(recuerdo,UV).rgb,cara*memoria*foco);
	// El destello viaja sobre el oro y deja atrás la efigie por un instante.
	float brillo = exp(-distancia*distancia*115.);
	float oro = 1.-smoothstep(.25,.5,metal.r-metal.g*1.65);
	metal += vec3(1.,.84,.52)*brillo*oro*foco*(.04+.45*metal.g);
	COLOR = vec4(metal,original.a)*tint;
}
