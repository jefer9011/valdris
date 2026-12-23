shader_type canvas_item;
void fragment() {
	float r = length(UV - vec2(0.5));
	COLOR.a *= 1.0 - smoothstep(0.5 - fwidth(r), 0.5, r);
}
