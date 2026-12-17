shader_type canvas_item;
void fragment() {
 float top = .92 * (1.0-smoothstep(0.0,.30,UV.y));
 float bottom = .96 * smoothstep(.38,.78,UV.y);
 COLOR=vec4(.025,.03,.02,max(top,bottom));
}
