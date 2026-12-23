extends RefCounted
## Perfil derecho en las dos láminas de Clea. Cada trazo sigue la traslación
## de la nuca sin modificar el contorno, la escala ni la mandíbula pintada.
var tiempo:=0.
var desde:=2.
var esfuerzo:=0.
var respuesta:=""
var quieta:=0.

func reaccion(accion:String):
	respuesta=accion
	desde=0.
	match accion:
		"hurt_h","crush","heavy": esfuerzo=1.
		"hurt","break","block": esfuerzo=.88
		"light": esfuerzo=.66
		_: esfuerzo=0.

func avanzar(dt:float,estable:bool):
	tiempo+=dt
	desde+=dt
	quieta=minf(.12,quieta+dt) if estable else 0.

static func parpado(t:float)->float:
	var a:=fposmod(t,9.73)
	for inicio in [1.29,4.64,4.92,8.12]:
		var u:float=a-inicio
		if u>=0. and u<.194:
			return smoothstep(0.,.053,u)*(1.-smoothstep(.091,.194,u))
	return 0.

func tension()->float:
	return esfuerzo*smoothstep(.04,.18,desde)*(1.-smoothstep(.34,.83,desde))

# Reacciones al recuperar el perfil. La boca queda íntegra en la lámina.
func reflejo()->float:
	match respuesta:
		"crush","hurt_h":
			return (1.-smoothstep(.17,.42,desde))+.28*smoothstep(.43,.48,desde)*(1.-smoothstep(.48,.61,desde))
		"hurt","break":
			return .85*smoothstep(.015,.088,desde)*(1.-smoothstep(.10,.22,desde))
		"block":
			return .46*(1.-smoothstep(.08,.32,desde))
	return .12*tension()

func pintar(n:Node2D,origen:Vector2,alta:bool):
	var op:=smoothstep(0.,.105,quieta)
	if op<=.001:return
	var gesto:=tension()
	var t:=fposmod(tiempo,9.73)
	var ceja:=maxf(gesto,smoothstep(2.21,2.57,t)*(1.-smoothstep(3.04,3.76,t)))
	var cierre:=maxf(parpado(tiempo),reflejo())
	var ojo:=Vector2(393.6,263.6) if alta else Vector2(405.,291.5)
	var escala:=Vector2.ONE*(448./672.)
	n.draw_set_transform(origen+ojo*escala,0.,escala)
	var y:=-1.35+3.22*cierre
	var tinta:=Color(Color("29130e"),op*(.73*cierre))
	if cierre>.015:
		n.draw_colored_polygon(PackedVector2Array([Vector2(-4.7,-1.7),Vector2(.2,-2.2),Vector2(3.9,-1.75),Vector2(3.6,y),Vector2(-.4,y+.44),Vector2(-4.,y)]),Color(Color("985835"),.77*op*minf(1.,cierre*1.85)))
		n.draw_line(Vector2(-3.5,y-.56),Vector2(.9,y-.71),Color(Color("dea16a"),cierre*.66*op),.86,true)
	n.draw_polyline(PackedVector2Array([Vector2(-5,-.63),Vector2(-2,y),Vector2(.6,y-.27+cierre*.48),Vector2(3.6,-.27+cierre*1.42)]),tinta,.78,true)
	if ceja>.01:
		n.draw_polyline(PackedVector2Array([Vector2(-6.6,-4.6),Vector2(-2.3,-4.83),Vector2(4.16,-3.9+ceja*2.1)]),Color(Color("351910"),ceja*op*.85),1.22,true)
		n.draw_line(Vector2(3.9,3.9),Vector2(-1,2.7),Color(Color("63341e"),ceja*op*.72),.97,true)
	n.draw_set_transform(Vector2.ZERO)
