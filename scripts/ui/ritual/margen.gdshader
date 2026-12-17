shader_type canvas_item;
uniform float sanity = 1.0;
void fragment(){
	float u = min(UV.x,1.0-UV.x);
	float intensity = 1.0-smoothstep(0.0,.17,u);
	float drift = sin(14.0*UV.y + TIME*.8 + sin(TIME*.28+35.0*u));
	float threads = pow(max(0.,sin(125.*u+drift*1.9+TIME*.3)),9.);
	vec3 cool = mix(vec3(.17,.44,.60),vec3(.48,.22,.53),UV.x);
	vec3 hue = mix(vec3(.49,.06,.08),cool,smoothstep(.24,.58,sanity));
	float strength = mix(.65,.09,smoothstep(.18,.92,sanity));
	COLOR=vec4(hue,strength*intensity*(.69+drift*.14+threads*.10)*smoothstep(.06,.22,UV.y)*(1.-smoothstep(.6,.87,UV.y)));
}
