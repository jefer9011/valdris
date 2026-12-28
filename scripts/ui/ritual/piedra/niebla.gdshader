shader_type canvas_item;
render_mode unshaded;
uniform sampler2D nube : filter_linear, repeat_enable;
uniform float reloj;
uniform float densidad = 1.;
uniform float impulso;

float capa(vec2 p, vec2 origen, vec2 tam) {
	vec2 q = (p - origen) / tam;
	return texture(nube,vec2(fract(q.x),clamp(q.y,0.002,0.998))).a;
}

void fragment() {
	vec2 p = UV * vec2(565.,330.);
	float alta = .65*capa(p, vec2(-reloj*8.8,-21.+7.*sin(.35*reloj)),vec2(640.,231.));
	float baja = (.48+.40*impulso)*capa(p,vec2(-reloj*17.,181.+6.*cos(.85*reloj)),vec2(735.,125.));
	COLOR = vec4(vec3(194.,190.,161.)/255.,texture(TEXTURE,UV).a*densidad*mix(alta,1.,baja));
}
