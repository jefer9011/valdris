shader_type canvas_item;
uniform sampler2D night : source_color, filter_linear_mipmap;
uniform vec3 pulse;

void fragment(){
 vec2 p=UV;
 p.y+=0.155*smoothstep(.27,.54,p.y)*(1.-smoothstep(.48,1.,p.y));
 vec2 delta=p*vec2(1920.,1080.)-vec2(703.,284.);
 delta.y+=delta.x*.39;
 // La pintura nocturna contiene un ojo de gran tamaño. Se conserva el
 // horizonte y se reserva ese claro de nubes para las grietas animadas.
 float blend=smoothstep(.94,1.65,length(delta/vec2(287.,154.)));
 vec3 day=texture(TEXTURE,p).rgb;
 vec3 abyss=mix(day*vec3(.42,.34,.5),texture(night,p).rgb,blend);
 COLOR=vec4(mix(day,abyss,pulse.y)*(1.-.69*smoothstep(.5,.84,UV.y)),1.);
}
