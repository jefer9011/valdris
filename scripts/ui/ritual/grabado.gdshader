shader_type canvas_item;
// Mantiene el muestreo lineal al moverse. Recupera contraste interior sin
// extender el alfa a la siguiente celda del atlas ni repasar el contorno.
uniform bool clea=false;
uniform bool solid=false;
varying vec4 tinta;
void vertex() { tinta=COLOR; }
void fragment() {
	vec4 src=texture(TEXTURE,UV);
	if (TEXTURE_PIXEL_SIZE.x<0.002 && src.a>0.58) {
		vec2 px=TEXTURE_PIXEL_SIZE;
		vec4 l=texture(TEXTURE,UV-vec2(px.x,0.0));
		vec4 r=texture(TEXTURE,UV+vec2(px.x,0.0));
		vec4 a=texture(TEXTURE,UV-vec2(0.0,px.y));
		vec4 b=texture(TEXTURE,UV+vec2(0.0,px.y));
		float core=min(src.a,min(min(l.a,r.a),min(a.a,b.a)));
		// Solo los dos atlas de ataque de Clea tienen 9 filas de 448.
		bool strike=clea && textureSize(TEXTURE,0).y*4==textureSize(TEXTURE,0).x*9;
		float interior=(strike || solid)?smoothstep(.59,.77,core):smoothstep(.89,1.,core);
		if (strike || solid) {
			src.a=mix(src.a,1.,interior*.94);
		}
		vec3 detail=src.rgb-(l.rgb+r.rgb+a.rgb+b.rgb)*.25;
		float value=dot(detail,vec3(.299,.587,.114));
		float lift=clamp(value*.65,-.044,.044);
		src.rgb=clamp(src.rgb+lift*interior,vec3(0.0),vec3(1.0));
	}
	COLOR=src*tinta;
}
