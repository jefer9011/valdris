extends Node
## Un solo retrato activo. Los dibujantes no reciben combate, intenciones ni audio.
const PISTAS = preload("res://scripts/combat/anillo.gd").TRACKS
const OJOS = preload("res://scripts/combat/testigo_points.gd").TRACK
const CICLOS = {
	"capitan":preload("res://scripts/combat/capitan_clips.gd").DATA.idle0,
	"bailarin":preload("res://scripts/combat/bailarin_clips.gd").DATA.idle0,
	"interprete":preload("res://scripts/combat/interprete.gd").TRACK.idle0,
	"cosechador":preload("res://scripts/combat/cosechador.gd").MOVES.reposo,
	"segador":preload("res://scripts/combat/cosechador.gd").MOVES.reposo
}
class Caballero extends Node2D:
	var clock:=0.
	var cuerpo:=preload("res://scripts/combat/vigilia.gd").new(true)
	var dibujo:Texture2D=load("res://art/anillo/vigilia_0.png")
	func _process(dt:float):
		clock+=dt
		cuerpo.avanzar(dt)
		queue_redraw()
	func _draw():
		preload("res://scripts/ui/ritual/escenario.gd").shadow(self,Vector2.ZERO,150.)
		cuerpo.pintar(self,dibujo,Vector2(-224,-410),2)

class Bailarin extends Node2D:
	var vals:=preload("res://scripts/combat/vals.gd").new()
	var hojas: Array[Texture2D]=[]
	var clock:=0.
	func _ready():
		for i in ceili(CICLOS.bailarin[0]/20.):
			hojas.append(load("res://art/bailarin/idle0_%d.png"%i))
	func _process(dt:float):
		clock+=dt
		queue_redraw()
	func _draw():
		var f:=int(fmod(clock*1000.,CICLOS.bailarin[1])*CICLOS.bailarin[0]/CICLOS.bailarin[1])
		vals.pintar(self,hojas[f/20],f,Vector2(-441,-536),1.,clock,false)

class Vidrio extends "res://glass/portadora.gd":
	func _ready():
		add_child(veil)
		atlas=texture("poses")
		build_rig(texture("vacio"))
	func _draw():
		shadow(Vector2.ZERO,1.)
		draw_body(Vector2.ZERO)

class Espiga extends "res://eco/espiga.gd":
	func _ready():
		poses=load("res://eco/gestos.png")
		last_move="Primer surco"
	func feet(_i:int=0) -> Vector2: return Vector2.ZERO

class Hilo extends "res://sastre/descosido.gd":
	func _ready():
		atlas=load("res://sastre/poses.png")
	func feet(_i:int=0) -> Vector2: return Vector2.ZERO

class Juez extends "res://peso/pesador.gd":
	func _ready():
		beast=load("res://peso/galgo.png")
		add_child(sheet)
		add_child(seal_board)
		rig()
	func feet(_i:int=0) -> Vector2: return Vector2.ZERO
	func _process(dt:float):
		clock+=dt
		beam=.042*sin(clock*1.68)
		swing=.046*sin(clock*1.68-.7)
		trailing=-.041*sin(clock*1.68-.92)
		queue_redraw()

var figura: TextureRect
var flancos: Array[TextureRect]
var actor: Node2D
var id: String
var raiz: String
var tiempo := 0.
var paginas := {}
var ultimo := -1
var origen: Vector2

func mostrar(visor,clave: String) -> void:
	if is_instance_valid(actor):
		actor.hide()
		actor.queue_free()
		actor=null
	id=clave
	tiempo=0.
	ultimo=-1
	paginas.clear()
	figura=visor.figura
	flancos=visor.flancos
	figura.scale=Vector2.ONE
	figura.self_modulate=Color.WHITE
	figura.pivot_offset=figura.size*Vector2(.5,1.)
	origen=figura.position
	match id:
		"bailarin": actor=Bailarin.new()
		"palido": actor=Caballero.new()
		"portadora": actor=Vidrio.new()
		"espigadora": actor=Espiga.new()
		"descosido": actor=Hilo.new()
		"pesador": actor=Juez.new()
	figura.visible=actor==null
	if actor:
		actor.position=Vector2(952,718)
		actor.scale=Vector2.ONE*float({"bailarin":1.12,"palido":1.16,"portadora":.89,"espigadora":1.13,"descosido":1.05,"pesador":.97}[id])
		actor.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		visor.hoja.add_child(actor)
		visor.hoja.move_child(actor,figura.get_index())
	elif CICLOS.has(id):
		raiz="res://"+str(visor.ATLAS[id][0]).trim_suffix("_0")
		paginas[0]=figura.texture.atlas
	_process(0.)

func _perro(t:TextureRect,i:int) -> void:
	var instante := fmod(tiempo*1000*(1+i*.046)+i*673,[1960,1530,1625][i])
	for cuadro in PISTAS[i]:
		instante-=cuadro[1]
		if instante<=0:
			t.texture.region=Rect2(Vector2(cuadro[0]%4,cuadro[0]/4)*510,Vector2.ONE*510)
			return

func _process(dt:float) -> void:
	if actor or not figura:return
	tiempo+=dt
	if id=="jauria":
		_perro(flancos[0],0)
		_perro(figura,1)
		_perro(flancos[1],2)
	elif id.begins_with("sabueso_"):
		_perro(figura,["sabueso_i","sabueso_ii","sabueso_iii"].find(id))
	elif CICLOS.has(id) or id=="testigo":
		var f:int
		if id=="testigo":
			f=roundi((OJOS.idle0.size()-1)*(.5-.5*cos(tiempo*PI/2.55)))
		else:
			var ciclo:Array=CICLOS[id]
			f=int(fmod(tiempo*1000.,ciclo[1])*ciclo[0]/ciclo[1])
			if id=="segador":f=(f+1)%int(ciclo[0])
		if f==ultimo:return
		ultimo=f
		var atlas:AtlasTexture=figura.texture
		var tam:=atlas.region.size
		var pagina:=int(f/20)
		if id!="testigo":
			if not paginas.has(pagina):paginas[pagina]=load(raiz+"_"+str(pagina)+".png")
			atlas.atlas=paginas[pagina]
		var celda:=f if id=="testigo" else f%20
		atlas.region=Rect2(Vector2(celda%4,celda/4)*tam,tam)
	elif id in ["coro","la_congregacion"]:
		figura.position.y=origen.y+sin(3.*tiempo)*9.
	elif id.begins_with("minion_"):
		figura.self_modulate=Color("f1cd8a").lerp(Color.WHITE,.5+.5*sin(2.6*tiempo))
		figura.position.y=origen.y+sin(2.*tiempo)*7.
	else:
		# Respiración del EnemyVisual clásico, con apoyo en la base de la ilustración.
		var aliento:=(.5-.5*cos(tiempo*TAU/2.4))*.035
		figura.scale=Vector2(1.+aliento,1.-aliento)
