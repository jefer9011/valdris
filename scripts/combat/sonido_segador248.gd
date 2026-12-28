extends Node
## El reloj lo proporciona la pose, incluso durante la caída sin vida.
signal inicio(clave:String, instante:float)
const TOMAS={
	"vertebras":preload("res://audio/segador248/vertebras.res"),
	"grito":preload("res://audio/segador248/grito.res"),
	"ida":preload("res://audio/segador248/ida.res"),
	"vuelta":preload("res://audio/segador248/vuelta.res"),
	"raiz":preload("res://audio/segador248/raiz.res"),
	"aliento":preload("res://audio/segador248/aliento.res"),
	"hierro":preload("res://audio/segador248/hierro.res"),
	"peso":preload("res://audio/segador248/peso.res")
}
var voces:Array[AudioStreamPlayer]=[]
var marcas:Array=[]
var siguiente:=0

func _ready():
	for i in 6:
		var voz:=AudioStreamPlayer.new()
		add_child(voz)
		voces.append(voz)

func tocar(clave:String,db:float,tono:float,instante:=0.):
	for voz in voces:
		if voz.playing:continue
		voz.bus=AudioManager.mix162.route("segador")
		voz.stream=TOMAS[clave]
		voz.volume_db=db
		voz.pitch_scale=tono
		voz.play()
		inicio.emit(clave,instante)
		return

func comenzar(gesto:String,actor):
	siguiente=0
	marcas=[]
	# Compensar el tiempo que tarda cada grabación en alcanzar su acento.
	match gesto:
		"segar":
			var t:float=actor.IDA
			var v:float=actor.VUELTA
			marcas=[[t-.18,"ida",-4.,1.],[t+v-.106,"vuelta",-5.,.94]]
			if actor.cortes==3:marcas.append([t+2.*v-.17,"raiz",-6.,.98])
		"cosechar":
			var t:float=actor.TIERRA
			marcas=[[t-.44,"ida",-9.,.79],[t-.17,"raiz",-5.,.98]]
			if actor.cortes==2:marcas.append([t+actor.RAIZ-.20,"raiz",-5.,.83])
		"fin":
			for voz in voces:
				if voz.playing:voz.stop()
			tocar("aliento",-5.,.91)
			marcas=[[.26,"grito",-9.,1.16],[.60,"hierro",-14.,.94],[.83,"vuelta",-12.,.70]]

func avanzar(t:float):
	while siguiente<marcas.size() and t>=marcas[siguiente][0]:
		var m:Array=marcas[siguiente]
		siguiente+=1
		tocar(m[1],m[2],m[3],t)
