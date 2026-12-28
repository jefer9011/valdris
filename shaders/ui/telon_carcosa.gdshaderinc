// Coordenadas de la talla del portal en el atlas (452 x 506).
// El paño de la izquierda proporciona pliegues libres de dedos y de oro.
vec3 muestra_portal(vec2 q, vec2 texel){
	return textureLod(pigmento,(recorte.xy+clamp(q,vec2(1.),recorte.zw-1.))*texel,0.65).rgb;
}

vec3 telon(vec2 q,vec2 texel,vec3 piedra,vec3 escena,float paso,float instante){
	float tirar=smoothstep(.17,1.48,paso);
	float apartar=smoothstep(.92,1.62,paso);
	float y=q.y;
	float x=q.x;
	float arco=smoothstep(132.,150.,y)*(1.-smoothstep(402.,410.,y));
	float ancho=mix(47.,85.,smoothstep(131.,183.,y));
	float marco=arco*(1.-smoothstep(ancho-3.,ancho,abs(x-228.)));
	float abrir=smoothstep(.01,.39,instante)*(1.-smoothstep(.92,1.18,instante));
	float mano=smoothstep(.12,.55,instante)*(1.-smoothstep(.84,1.14,instante));
	float velo=smoothstep(.21,.67,instante)*(1.-smoothstep(.87,1.16,instante));
	float costura_central=226.-6.*smoothstep(238.,394.,y)+2.*sin(.036*y);
	float caida=smoothstep(133.,261.,y);
	float hueco=caida*(19.*atencion+27.*abrir)+abrir*12.*smoothstep(157.,216.,y);
	float derecha=step(costura_central,x);
	float dist=abs(x-costura_central);
	float borde=hueco*(.93+.22*derecha);
	// El paño izquierdo sigue cubriendo el antebrazo hasta la muñeca.
	float puno=mix(215.,190.,smoothstep(306.,403.,y));
	borde=mix(borde,max(3.,costura_central-puno),abrir*(1.-derecha)*smoothstep(175.,236.,y));
	// El paño cede primero junto al anillo y después por abajo.
	float tirante=1.-.24*smoothstep(35.,150.,abs(y-230.));
	borde+=mix(67.*tirar*(1.-smoothstep(202.,263.,y)),26.*tirar,derecha)*tirante;
	float fraccion=clamp((dist-borde)/max(12.,ancho-borde),0.,1.);
	float alto=y+derecha*(7.+6.*sin(y*.022))*caida;
	float orilla=221.-8.*smoothstep(219.,256.,alto)-24.*smoothstep(311.,410.,alto);
	float tela=mix(orilla,146.+derecha*6.,fraccion);
	vec3 pano=muestra_portal(vec2(tela,alto),texel);
	pano*=.62+.38*smoothstep(.0,11.,dist-borde);
	pano*=1.-.24*derecha;
	vec3 interior=mix(escena,pano,smoothstep(borde,borde+3.,dist));
	// El velo queda detrás del brazo y cae más tarde que la mano.
	float ondula=4.*sin(.038*y+max(instante,0.)*7.)*(1.-velo);
	vec2 v=vec2(252.+(x-244.-ondula-22.*tirar)/max(.05,velo),y+28.*(1.-velo));
	float costura=mix(249.,219.,smoothstep(269.,398.,v.y));
	float ribete=mix(271.,283.,smoothstep(275.,402.,v.y));
	float oro=smoothstep(costura-3.,costura+2.,v.x)*(1.-smoothstep(ribete-2.,ribete+1.,v.x));
	oro*=smoothstep(245.,279.,v.y)*(1.-smoothstep(396.,404.,v.y))*velo;
	interior=mix(interior,muestra_portal(v,texel)*vec3(.83,.78,.51),oro);
	vec3 fondo=mix(piedra,interior,marco);
	// Los dedos pasan por delante del cortinaje y se cierran junto a la jamba.
	vec2 h=q+vec2(58.*(1.-mano)-5.*tirar-14.*apartar,-14.*(1.-mano)-3.*tirar);
	float izq=281.-28.*smoothstep(184.,211.,h.y)-18.*smoothstep(211.,245.,h.y)-21.*smoothstep(241.,269.,h.y);
	float der=310.-32.*smoothstep(229.,247.,h.y)-36.*smoothstep(242.,266.,h.y)-27.*smoothstep(264.,307.,h.y);
	float piel=smoothstep(izq-6.,izq+1.,h.x)*(1.-smoothstep(der-1.,der+3.,h.x));
	piel*=smoothstep(183.,191.,h.y)*(1.-smoothstep(285.,307.,h.y));
	piel*=smoothstep(211.,220.,h.x+58.*(mano-1.))*smoothstep(.0,.56,mano);
	vec3 dedos=muestra_portal(h,texel)*(.26+.74*mano)*mix(.52,1.,smoothstep(213.,241.,x));
	// El borde del puño acompaña a la muñeca hasta el pliegue inferior.
	float manga=smoothstep(238.,269.,h.y)*(1.-smoothstep(303.,355.,h.y));
	manga*=smoothstep(180.,210.,h.x)*(1.-smoothstep(217.,221.,h.x));
	fondo=mix(fondo,muestra_portal(h,texel)*.87,manga*smoothstep(.0,.18,paso));
	float destello=1.-smoothstep(.0,.105,abs(instante-.64));
	dedos+=vec3(1.,.74,.29)*destello*(1.-smoothstep(1.,9.,length(h-vec2(284.,224.))));
	vec3 resultado=mix(fondo,dedos,piel*(1.-apartar));
	// Sella el dobladillo sobre el escalón sin dejar asomar el forro.
	float bajo=smoothstep(393.,400.,y)*(1.-smoothstep(405.,412.,y))*(1.-smoothstep(50.,70.,abs(x-250.)));
	resultado=mix(resultado,vec3(.012,.009,.007),bajo*(1.-velo)*.93);
	return resultado;
}
