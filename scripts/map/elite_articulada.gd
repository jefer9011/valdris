extends Node2D
## Piezas de la estampa en las coordenadas de su recorte, con pivotes locales.
const ORIGEN := Vector2(715,0)
const CENTRO := Vector2(370,221.5)
const ARCADA := [378,222,406,184,439,157,460,179,480,211,467,247,459,249,452,224,439,217,422,221,409,243,407,263,399,257]
const QUIJADA := [362,241,377,229,391,248,404,277,410,296,421,315,445,322,460,313,466,283,466,252,476,247,483,282,480,347,474,369,453,377,430,370,381,325]
const EJES := [Vector2(133,117),Vector2(196,149),Vector2(581,156),Vector2(630,127)]
const BORDES := [224.,260.,248.,205.]
const ANCHOS := [31.,32.,31.,25.]
const ALTOS := [254.,280.,278.,224.]
var atlas: Texture2D
var inferior: Polygon2D
var campanas: Array[Polygon2D]=[]
var dientes: Array[Polygon2D]=[]
func parte(nombre:String, eje:Vector2, limites:Array, soporte:Node2D) -> Polygon2D:
	var pieza:=Polygon2D.new()
	pieza.name=nombre
	var vertices:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in range(0,limites.size(),2):
		var p:=Vector2(limites[i],limites[i+1])
		vertices.append(p-eje)
		uv.append(ORIGEN+p)
	pieza.texture=atlas
	pieza.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pieza.polygon=vertices
	pieza.uv=uv
	soporte.add_child(pieza)
	pieza.position=eje if soporte==self else eje-soporte.position
	return pieza

func montar(textura:Texture2D):
	atlas=textura
	parte("Maxilar",Vector2(378,208),ARCADA,self)
	inferior=parte("Mandibula",Vector2(377,241),QUIJADA,self)
	for i in 4:
		var eje:Vector2=EJES[i]
		var x:=eje.x
		var y:=eje.y
		var b:float=BORDES[i]
		var w:float=ANCHOS[i]
		var bronce:=parte("Campana%d"%i,eje,[x-10,y-2,x+10,y-2,x+12,y+26,x+w,b-20,x+w,b+5,x-w,b+5,x-w,b-20,x-12,y+26],self)
		campanas.append(bronce)
		var diente:=parte("Badajo",Vector2(x,b+1),[x-12,b+4,x+12,b+4,x+12,ALTOS[i],x-12,ALTOS[i]],bronce)
		dientes.append(diente)
	get_viewport().size_changed.connect(ajustar)
	ajustar()
	posar(0.,0.,-1.,0.)

func ajustar():
	var lado:=float(get_viewport().size.x)
	scale=Vector2.ONE*(lado/(443.*1.76))
	position=Vector2.ONE*lado*.5-CENTRO*scale

func posar(t:float, intensidad:float, accion:float, luz:float):
	var s:=maxf(0.,accion)
	var ataque:=smoothstep(.0,.065,s)*(1.-smoothstep(.86,1.18,s))
	var suave:=intensidad*(1.-smoothstep(.0,.12,s))
	var apertura:=smoothstep(.045,.35,s)*(1.-smoothstep(.76,1.18,s))
	var eco:=maxf(0.,s-.35)
	var golpe:=sin(eco*21.)*exp(-9.*eco)
	inferior.position=Vector2(377.,241.)+Vector2(-10.,-45.)*(1.-apertura)+Vector2(0.,6.*golpe)
	inferior.rotation=-.103*(1.-apertura)+.05*golpe
	modulate=Color(1.,.98,.95)*(1.+.19*luz)
	modulate.a=1.
	for i in 4:
		var signo:=1. if i<2 else -1.
		var fase:float=[.0,.27,.18,-.14][i]
		var instante:=maxf(0.,t-(.15 if i==2 else 0.))
		var leve:=0.
		if i==0 or i==2:
			leve=.155*sin(instante*(11.9 if i==0 else 10.4))*exp(-1.72*instante)*sqrt(suave)
		var pulso:=ataque*.235*exp(-1.56*s)
		var onda:=s*(16.2+i*.58)+fase
		campanas[i].rotation=signo*(leve+pulso*sin(onda))
		dientes[i].rotation=signo*(-leve*1.9+pulso*2.13*sin(onda-1.16))
		campanas[i].self_modulate=Color(1.,.98,.91).lerp(Color(1.42,1.31,1.),minf(1.,absf(leve)*7.+pulso*3.))
