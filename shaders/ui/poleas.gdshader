shader_type canvas_item;
render_mode unshaded;
uniform float giro;
uniform int variante;
varying vec4 tinte;
void vertex(){tinte=COLOR;}
void fragment(){
	vec2 atlas=vec2(1536.,1024.);
	vec2 eje=vec2(256.+512.*float(variante),variante==2?744.:752.);
	vec2 d=UV*atlas-eje;
	float r=length(d);
	// Repetir el sector inferior de la rueda. Las garras y la horquilla
	// permanecen en su sitio al correr el cabo por la garganta.
	float paso=TAU/(variante==2?8.:6.);
	float a=mod(atan(d.x,d.y+.001)+giro+paso*.5,paso)-paso*.5;
	vec2 fuente=(eje+r*vec2(sin(a),cos(a)))/atlas;
	vec4 fijo=texture(TEXTURE,UV);
	vec4 rueda=textureLod(TEXTURE,fuente,3.);
	float margen=variante==0?min(d.y+22.,d.x+25.+d.y*.95):d.y+139.;
	float mueve=smoothstep(51.,62.,r)*(1.-smoothstep(178.,192.,r))*smoothstep(-4.,10.,margen);
	rueda.rgb*=.83+.22*cos(atan(d.y,d.x+.001)+2.);
	COLOR=mix(fijo,rueda,mueve)*tinte;
}
