shader_type canvas_item;
uniform sampler2D escena : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void fragment() {
	vec3 fondo = textureLod(escena, SCREEN_UV, 3.65).rgb;
	float sombra = 0.67 + 0.09 * smoothstep(0.24, 0.5, abs(UV.x - 0.5));
	COLOR = vec4(mix(fondo, vec3(0.055, 0.038, 0.053), sombra), COLOR.a);
}
