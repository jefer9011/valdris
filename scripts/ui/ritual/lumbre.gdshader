shader_type canvas_item;
render_mode unshaded;
uniform float clock = 0.;
uniform int lugar = 0;

void fragment(){
	vec2 p = UV;
	float t = clock;
	float pulse = .09*sin(t*4.2)+.055*sin(t*7.7)+.033*sin(t*13.);
	float light = 0.;
	if(lugar==1){
		// Un pulso de luz recorre las dos llamas hasta el punto de encuentro.
		float d = abs(p.y-.647);
		float meet = pow(.5+.5*cos(t*1.8),5.);
		light = (.1+.18*sin(34.*d+4.*t)+pulse)*exp(-65.*pow(abs(p.x-.50),2.)-12.*d*d);
		light += .32*meet*exp(-14.*length(p-vec2(.50,.647)));
		light += (.07+pulse)*exp(-10.*length(p-vec2(.59,.31)));
	} else if(lugar==2){
		float water = smoothstep(.55,.63,p.y);
		float ripple = sin(213.*p.y+2.1*t+4.*p.x)+.46*sin(374.*p.y-3.5*t);
		light = water*(.12*ripple+.07*sin(32.*p.y-2.*t));
		light += (.09+pulse)*exp(-7.*length(p-vec2(.445,.34)));
	} else {
		light = (.09+pulse)*exp(-5.*length(p-vec2(.46,.65)));
	}
	COLOR.rgb *= 1.+light*vec3(1.,.85,.51);
}
