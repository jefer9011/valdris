shader_type canvas_item;
uniform float ground = 0.585;
void fragment(){
	float edge=pow(abs(2.*UV.x-1.),2.);
	float veil=smoothstep(ground-.052,ground+.17,UV.y);
	float grain=fract(sin(dot(floor(UV*vec2(1920.,1080.)), vec2(12.9898,78.233)))*43758.5453);
	COLOR=vec4(vec3(.025,.017,.029)+grain*.011,min(.986,veil*.966+edge*.22*veil));
}
