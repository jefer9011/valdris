extends Node
## Las dos pistas tienen la introducción fundida sobre la cola (4 segundos).
## Los cambios de fase solo ajustan el nivel de la misma reproducción.
const TITULOS=["Fear of the Dark","Welcome to the Village","Piano y coro"]
const ARCHIVOS=["miedo","aldea"]
const GANANCIAS=[-10.5,-11.2]
var canales:Array[AudioStreamPlayer]=[]
var indice=0
var fundido:Tween
var prueba_fx=false
var fase=false
var nombre_hasta=-1.

func iniciar(desde_agua:bool=false):
	for archivo in ARCHIVOS:
		var pista:AudioStreamOggVorbis=load("res://congregacion/audio/"+archivo+".ogg").duplicate()
		pista.loop=true
		pista.loop_offset=4.
		var canal=AudioStreamPlayer.new()
		canal.bus=AudioManager.mix162.SCORE
		canal.stream=pista
		canal.volume_db=-80.
		add_child(canal)
		canales.append(canal)
	niveles(1.18 if desde_agua else .36)

func volumen(canal,db):
	fundido.tween_property(canal,"volume_linear",0. if prueba_fx or db< -70. else db_to_linear(db),fundido_duracion)

var fundido_duracion=1.
func niveles(duracion):
	if fundido and fundido.is_valid():fundido.kill()
	fundido_duracion=duracion
	fundido=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	for i in canales.size():
		var canal=canales[i]
		if i==indice and not canal.playing and not prueba_fx:
			canal.volume_linear=0.
			canal.play()
		volumen(canal,GANANCIAS[i]+(1.35 if fase else 0.) if i==indice else -80.)
	var coro=get_parent()
	volumen(coro.piano,(-9. if fase else -6.) if indice==2 else -80.)
	volumen(coro.song,(-12. if fase else -21.) if indice==2 else -80.)
	fundido.chain().tween_callback(detener_silenciosas)

func detener_silenciosas():
	for i in canales.size():
		if i!=indice:canales[i].stop()
