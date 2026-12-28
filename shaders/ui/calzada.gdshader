shader_type canvas_item;
varying vec2 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	vec2 q=floor(pos);
	float grano=fract(sin(dot(q,vec2(27.25,73.17)))*3471.);
	float veta=fract(sin(dot(floor(pos*.24),vec2(1.7,68.21)))*1269.);
	COLOR.rgb*=.69+.39*grano+.2*veta;
}
