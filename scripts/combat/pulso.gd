extends RefCounted
## Carga y descarga de la espada con las botas clavadas.
const ESCALA:=474./448.
const IDA:=24.
const VUELTA:=37.
var frente:=Vector2.ZERO
var atras:=Vector2.ZERO
var carga:=0.
var vuelta:=false
var tension:=0.
var cuerpo:=Vector2.ZERO
var mano:=Vector2.ZERO
var borde:=Vector2.ZERO
var espada:=Transform2D.IDENTITY
var cabeza:=Transform2D.IDENTITY
var aire:=0.
var arrastre:=0.
var rezago:=0.
var caida:=0.

func preparar(cursor:float):
	vuelta=cursor>=VUELTA
	var u:=clampf((cursor-VUELTA)/(59.-VUELTA) if vuelta else cursor/IDA,0.,1.)
	aire=smoothstep(.075,.34,u)*(1.-smoothstep(.61,.95,u))
	var empuje:=1.-u if vuelta else u
	carga=smoothstep(.015,.37,empuje)
	tension=smoothstep(.59,.99,empuje)
	var acecho:=smoothstep(.0,.25,u)*(1.-smoothstep(.27,.65,u))
	cuerpo=Vector2(-29.,24.)*carga+Vector2(-18,27)*tension
	if vuelta:
		cuerpo+=Vector2(-10.,-5.)*aire+Vector2(5.,10.)*smoothstep(.64,.82,u)*(1.-smoothstep(.82,1.,u))
	else:
		cuerpo+=Vector2(-7.,9.)*acecho
	# La muñeca recoge el acero desde abajo en un único arco. Al regresar
	# conserva la amenaza hasta que el peso vence al antebrazo.
	var alzar:=smoothstep(.46,.985,u) if not vuelta else 1.-smoothstep(.22,.84,u)
	var giro:=.058*carga+.382*alzar
	mano=Vector2(-12.,6.)*carga+Vector2(-11.,10.)*alzar
	mano.x+=(-14. if vuelta else 9.)*aire
	mano.y=minf(mano.y,167.-Vector2(-118,167).rotated(giro).y)
	espada=Transform2D(giro,Vector2(155,244)+mano-Vector2(155,244).rotated(giro))
	var angulo:=-.17*carga-.068*acecho-.26*tension
	cabeza=Transform2D(angulo,Vector2(162,71)+cuerpo-Vector2(162,71).rotated(angulo))
	# Dos frentes de inercia. El borde exterior tarda más que el hombro.
	var signo:=-1. if vuelta else 1.
	arrastre=signo*smoothstep(.12,.51,u)*(1.-smoothstep(.51,.92,u))
	rezago=signo*smoothstep(.29,.68,u)*(1.-smoothstep(.69,1.,u))
	caida=smoothstep(.64,.82,u)*(1.-smoothstep(.82,1.,u))
	borde=Vector2(12.,-16.)*carga

func desplazar(p:Vector2)->Vector2:
	var x:=p.x
	var y:=p.y
	var pierna:=smoothstep(211.,391.,y)
	var exterior:=clampf((x-175.)/154.,0.,1.)
	var bota:=frente.lerp(atras,exterior)
	var rodilla:=1.-absf(2.*pierna-1.)
	var muslo:=Vector2(-15.-.22*absf(bota.x),-6.)*rodilla*carga
	var craneo:=Vector2(clampf(x,127.,219.),y)
	var pecho:Vector2=(cabeza*craneo-craneo).lerp(cuerpo, smoothstep(81.,157.,y))
	pecho*=1.-.58*smoothstep(110.,243.,y)
	var d:=pecho.lerp(bota,pierna)+muslo
	# Espada y guante giran juntos. El límite sigue el hueco bajo el codo.
	var filo:=1.-smoothstep(135.,246.,x+maxf(0.,y-241.)*.61)
	var hoja:=Vector2(clampf(x,138.-maxf(0.,y-262.)*.72,175.-maxf(0.,y-262.)*.72),maxf(y,220.))
	d=d.lerp(espada*hoja-hoja,filo*smoothstep(98.,263.,y))
	var cola:=smoothstep(273.,416.,x)*smoothstep(45.,181.,y)
	var largo:=smoothstep(120.,364.,y)
	var onda:=lerpf(arrastre,rezago,largo)
	var vuelo:=Vector2(25.*onda,-14.*absf(onda)+11.*caida*largo)
	d+=(borde+vuelo)*cola*(1.-smoothstep(318.,395.,y))
	return d

# La bajada del tajo comprime las piernas antes de enderezar el yelmo.
static func caer(t:float)->Vector2:
	return Vector2(7.,16.)*smoothstep(37.,39.1,t)*(1.-smoothstep(39.1,43.,t))
