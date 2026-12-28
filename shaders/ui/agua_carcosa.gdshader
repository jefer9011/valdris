shader_type canvas_item;
uniform vec2 centro;
uniform float torre;
varying vec2 local;
void vertex(){local=VERTEX;}
uniform float reloj;
uniform float alto;
uniform sampler2D vapor:repeat_enable,filter_linear;
uniform bool delante=false;
void fragment(){
	vec2 p=UV*vec2(1.,alto);
	float t=reloj;
	float m=texture(vapor,p*vec2(1.7,4.2)+vec2(t*.019,-.025*t)).r;
	float n=texture(vapor,p*vec2(3.5,8.3)-vec2(t*.014,.0)+.14*m).r;
	float nube=smoothstep(.31,.82,m*.68+n*.32);
	if(delante){
		COLOR=vec4(.58,.60,.55,nube*nube*.205);
	}else{
		vec2 uv=vec2(UV.x,mod(p.y,.85)+.15);
		vec3 fondo=mix(texture(TEXTURE,uv).rgb,texture(TEXTURE,uv-vec2(0.,.85)).rgb,smoothstep(.85,1.,uv.y));
		if(torre>0.){
			vec2 d=(local-centro)/vec2(86.,126.);
			float mascara=1.-smoothstep(.37,1.,length(d));
			vec3 silueta=texture(TEXTURE,vec2(.875,.356)+d*vec2(.117,.121)).rgb;
			fondo=mix(fondo,silueta,mascara*torre*.75);
		}
		float luz=smoothstep(.34,.71,fondo.r-fondo.b*.57);
		fondo+=vec3(.28,.19,.061)*luz*(sin(t*1.7+uv.x*77.)+.53*sin(t*2.25+uv.y*128.));
		COLOR=vec4(mix(fondo*vec3(.94,.94,.9),vec3(.53,.58,.54),nube*.25),1.);
	}
}
