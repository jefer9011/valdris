extends Node2D
## Coordenadas locales del grabado. El ojo viaja con el filo.
const MANDIBULA := [129,336,134,310,137,281,145,278,152,289,164,286,172,294,181,286,194,291,207,286,215,290,231,264,250,223,260,220,255,234,263,241,279,234,295,220,298,225,275,262,254,298,246,310,194,335,165,349,144,346]
const HOJA := [11,222,38,217,80,220,139,231,177,241,222,252,240,257,219,291,158,278,109,268,61,255,31,239]
const PUNO := [259,258,285,261,349,277,390,287,401,300,399,319,385,332,370,333,356,319,275,301,246,302]
var atlas:Texture2D
var origen:Vector2
var centro:Vector2
var alto:float
var mandibula:Polygon2D
var cuchillo:Node2D
var ojo:Polygon2D

func pieza(nombre:String, padre:Node2D, eje:Vector2, puntos:Array) -> Polygon2D:
	var parte:=Polygon2D.new()
	parte.name=nombre
	var vertices:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in range(0,puntos.size(),2):
		var p:=Vector2(puntos[i],puntos[i+1])
		vertices.append(p-eje)
		uv.append(origen+p)
	parte.polygon=vertices
	parte.uv=uv
	parte.texture=atlas
	parte.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	padre.add_child(parte)
	parte.position=eje if padre==self else eje-padre.position
	return parte

func montar(textura:Texture2D, recorte:Vector4, escala:float) -> void:
	atlas=textura
	origen=Vector2(recorte.x,recorte.y)
	centro=Vector2(recorte.z,recorte.w)*.5
	alto=recorte.w*escala
	cuchillo=Node2D.new()
	cuchillo.name="Cuchillo"
	cuchillo.position=Vector2(196,261)
	add_child(cuchillo)
	var union:=pieza("Espiga",cuchillo,cuchillo.position,[213,251,283,266,274,301,207,287])
	union.uv=PackedVector2Array([origen+Vector2(166,242),origen+Vector2(207,251),origen+Vector2(201,281),origen+Vector2(161,273)])
	union.modulate=Color(.66,.61,.57)
	pieza("Hoja",cuchillo,cuchillo.position,HOJA)
	pieza("Empunadura",cuchillo,cuchillo.position,PUNO)
	ojo=pieza("Ojo",cuchillo,Vector2(94,237),[58,213,127,213,127,261,58,261])
	var material_ojo:=ShaderMaterial.new()
	material_ojo.shader=preload("res://shaders/ui/ojo_del_filo.gdshader")
	material_ojo.set_shader_parameter("centro",origen+Vector2(94,237))
	ojo.material=material_ojo
	mandibula=pieza("Mandibula",self,Vector2(282,233),MANDIBULA)
	get_viewport().size_changed.connect(ajustar)
	ajustar()
	posar(-1.,0.,false)

func ajustar() -> void:
	var lado:=float(get_viewport().size.x)
	scale=Vector2.ONE*lado/alto
	position=Vector2.ONE*lado*.5-centro*scale

func posar(paso:float,luz:float,activo:bool) -> void:
	var t:=maxf(0.,paso)
	var abrir:=smoothstep(.015,.34,t)*(1.-smoothstep(.464,.596,t))
	var caer:=smoothstep(.08,.43,t)*(1.-smoothstep(.5,.596,t))
	var eco:=maxf(0.,t-.596)
	var impacto:=sin(eco*42.)*exp(-14.*eco)
	mandibula.rotation=-.235*abrir+.042*impacto
	mandibula.position=Vector2(282,233)+Vector2(-3.,3.)*abrir
	cuchillo.position=Vector2(196,261)+Vector2(-5.,17.)*caer
	cuchillo.rotation=-.092*caer+.061*impacto
	mandibula.modulate=Color.WHITE*(.97+.13*luz)
	var brillo:=1.-smoothstep(.0,.083,absf(t-.596))
	cuchillo.modulate=Color.WHITE*(.98+.15*luz+brillo*.57)
	var parpado:=smoothstep(.51,.59,t)*(1.-smoothstep(.64,.82,t))
	ojo.material.set_shader_parameter("apertura",luz*(1.-parpado) if activo else 0.)
	ojo.material.set_shader_parameter("mirada",smoothstep(.36,1.,luz)*(1.-smoothstep(.05,.31,t)))
