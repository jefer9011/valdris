shader_type canvas_item;
render_mode unshaded;
// 256 estados de una malla de 42 × 40 vértices. RGB guarda dx, dy y luz.
uniform sampler2D viento : filter_linear, repeat_disable;
uniform float estado;

vec3 leer(vec2 uv, float cuadro) {
	vec2 tile = vec2(mod(cuadro, 16.0), floor(cuadro / 16.0));
	vec2 p = (tile + (uv * vec2(41.,39.) + 0.5) / vec2(42.,40.)) / 16.;
	return texture(viento, p).rgb * 255. - 128.;
}

void fragment() {
	float k = floor(estado);
	vec3 v = mix(leer(UV,k), leer(UV,mod(k+1.,256.)), fract(estado));
	vec2 q = UV - (v.xy / vec2(7.,3.8)) * TEXTURE_PIXEL_SIZE;
	vec4 hebra = texture(TEXTURE, clamp(q, vec2(0.), vec2(1.)));
	COLOR = vec4(hebra.rgb * (1. + v.z / 500.), hebra.a);
}
