shader_type canvas_item;
render_mode unshaded;

// Pigmento irregular ligado a la estela, sin muestreo del fondo.
varying vec2 local;
void vertex() { local = VERTEX; }
float grain(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}
float ink(vec2 p) {
	vec2 i=floor(p), t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(grain(i),grain(i+vec2(1,0)),t.x),
			   mix(grain(i+vec2(0,1)),grain(i+vec2(1,1)),t.x),t.y);
}
void fragment() {
	float grainy = grain(floor(local*.8));
	float brush = ink(local*vec2(.046,.28))*.56 + ink(local*.12)*.28 + grainy*.16;
	COLOR.rgb *= .56 + brush*.79;
	COLOR.a *= smoothstep(.12,.59,brush)*.95;
}
