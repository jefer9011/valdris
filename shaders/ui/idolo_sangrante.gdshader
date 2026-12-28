shader_type canvas_item;
uniform float foco = 0.;
uniform float gesto = 0.;
uniform float pulso = 0.;
varying vec4 tint;

void vertex() { tint = COLOR; }

void fragment() {
	// Coordenadas en el grabado original. El párpado sigue el ángulo de los dedos.
	vec2 p = UV*1254.;
	float t = gesto;
	float abrir = foco*smoothstep(.06,.24,t)*(1.-smoothstep(.46,.59,t));
	vec2 eje = vec2(.885,-.466);
	vec2 normal = vec2(-eje.y,eje.x);
	vec2 v = p-vec2(597.,155.);
	vec2 ojo = vec2(dot(v,eje),dot(v,normal));
	float arco = max(0.,1.-pow(abs(ojo.x)/45.,2.));
	float alto = arco*21.*abrir;
	vec2 q = p-normal*sign(ojo.y)*alto*(1.-smoothstep(12.,54.,abs(ojo.y)));
	// Contracción localizada en la plata, con los alfileres anclados al manto.
	vec2 corazon = p-vec2(680.,558.);
	float radio = length(corazon);
	q -= corazon*.29*pulso*(1.-smoothstep(47.,128.,radio));
	vec4 c = texture(TEXTURE,q/1254.);
	float hueco = smoothstep(-1.,2.,alto-abs(ojo.y))*smoothstep(0.,4.,alto);
	float iris = length(ojo-vec2(3.,0.));
	vec3 blanco = vec3(.99,.86,.63)*(1.-.7*smoothstep(.27,1.,abs(ojo.y)/max(1.,alto)));
	vec3 pupila = mix(vec3(.035,.012,.009),vec3(.43,.19,.054),smoothstep(7.,14.,iris));
	vec3 mirada = mix(pupila,blanco,smoothstep(14.,16.,iris));
	mirada += vec3(.95,.91,.8)*(1.-smoothstep(2.,4.,length(ojo-vec2(-2.,-5.))));
	c.rgb = mix(c.rgb,mirada,hueco);
	// La gota sigue el surco de la mejilla y cae libre desde la barbilla.
	float mejilla = smoothstep(.28,.66,t);
	float caida = clamp((t-.66)/.15,0.,1.);
	vec2 pos = vec2(632.+22.*mejilla+7.*caida,166.+98.*mejilla+256.*caida*caida);
	vec2 gota = p-pos;
	float sangre = foco*smoothstep(.26,.4,t)*(1.-smoothstep(.81,.85,t));
	float d = length(vec2(gota.x,gota.y/(1.32+caida)));
	c.rgb = mix(c.rgb,vec3(.41,.006,.014),sangre*(1.-smoothstep(8.,12.,d)));
	c.rgb += vec3(.94,.52,.34)*sangre*(1.-smoothstep(1.,4.,length(gota+vec2(3.,5.))));
	float impacto = foco*smoothstep(.79,.82,t)*(1.-smoothstep(.82,.99,t));
	float luz = pulso+.65*impacto;
	c.rgb = mix(c.rgb,vec3(.78,.032,.025),.78*luz*(1.-smoothstep(31.,84.,radio)));
	c.rgb += vec3(.58,.11,.034)*luz*exp(-radio*radio/13500.);
	COLOR = c*tint;
}
