shader_type canvas_item;

uniform float dash_count = 10.0;
uniform float dash_ratio = 0.5;

void fragment() {
	if (fract(UV.x * dash_count) > dash_ratio) {
		discard;
	}
	COLOR = texture(TEXTURE, UV) * COLOR;
}
