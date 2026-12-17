extends Node
## Recursos compartidos durante el paso mapa → combate. El siguiente mapa
## construye una instancia nueva. Las peticiones se drenan incluso al cancelar.
const SCENE="res://scenes/combat/combat_prototype.tscn"
var pending:Dictionary={}
var loaded:Dictionary={}
var wanted:Dictionary={}
var common:Dictionary={}
var closing:=false

func prepare():
	common[SCENE]=true
	for key in ["idle","guard","lift","light","heavy","hurt","hurt_h","block","brace","break","crush","death","fx0","fx1","fx2","fx3","fx4","fx5","fx6"]:
		common["res://art/clea/"+key+".png"]=true
	for key in ["combate","robo0","robo1","papel0","papel1","mano0","mano1","elegir0","elegir1"]:
		common["res://audio/v162/"+key+".wav"]=true
	focus("")

var en_transito:=false
func preparar_entrada(path:String):
	# Al elegir muy rápido, un load síncrono de la escena puede bloquear
	# el render. Mientras llegan los recursos sigue dibujándose el mapa.
	focus(path)
	en_transito=true
	var limite:=Time.get_ticks_msec()+1800
	while is_processing() and not closing and Time.get_ticks_msec()<limite:
		await get_tree().process_frame

func focus(path:String):
	if closing or en_transito:return
	wanted=common.duplicate()
	var foe:=path.get_file().get_basename()
	var dirs:={"jauria":"anillo/tinta_","palido":"anillo/vigilia_","capitan":"capitan/idle0_","bailarin":"bailarin/idle0_","interprete":"voz/idle","testigo":"testigo/","segador":"trigo/reposo_","cosechador":"trigo/reposo_"}
	if foe in dirs:
		var stem:String="res://art/"+dirs[foe]
		var folder:=stem.get_base_dir()
		if foe=="testigo":folder="res://art/testigo"
		for file in ResourceLoader.list_directory(folder):
			var entry:=folder+"/"+file
			if entry.begins_with(stem) and file.ends_with(".png") and not file.begins_with("destino"):
				wanted[entry]=true
		if foe in ["jauria","capitan","bailarin","interprete","testigo"]:
			wanted["res://art/escenarios/"+foe+".png"]=true
	for key in loaded.keys():
		if not wanted.has(key):loaded.erase(key)
	set_process(true)

# La instancia de combate retiene solo las láminas de la postura actual,
# los golpes previsibles del turno y sus reacciones. El actor sigue siendo
# dueño de las láminas en pantalla hasta que termina de dibujar su clip.
static func en_combate(actor:Node, folder:String):
	if DisplayServer.get_name()=="headless":return null
	var banco=load("res://scripts/map/encounter_cache.gd").new()
	RunState.add_child(banco)
	actor.tree_exiting.connect(banco.finish,CONNECT_ONE_SHOT)
	banco.indexar(folder)
	return banco

var grupos:Dictionary={}
func indexar(folder:String):
	var root:="res://art/"+folder+"/"
	for file in ResourceLoader.list_directory(root):
		if not file.ends_with(".png"):continue
		var clave=file.get_basename().get_slice("_",0)
		if not grupos.has(clave):grupos[clave]=[]
		grupos[clave].append(root+file)

func turno(clips:Array):
	if closing:return
	wanted.clear()
	for clip in clips:
		for path in grupos.get(clip,[]):
			wanted[path]=true
			if not loaded.has(path) and ResourceLoader.has_cached(path):
				loaded[path]=ResourceLoader.get_cached_ref(path)
	for path in loaded.keys():
		if not wanted.has(path):loaded.erase(path)
	set_process(true)

func finish():
	# El SceneTree libera el mapa antes de ejecutar _ready del combate.
	await get_tree().process_frame
	await get_tree().process_frame
	closing=true
	loaded.clear()
	wanted.clear()
	if pending.is_empty():queue_free()
	else:set_process(true)

func _process(_dt):
	for path in pending.keys():
		var state:=ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		pending.erase(path)
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			var asset:=ResourceLoader.load_threaded_get(path)
			if wanted.has(path):loaded[path]=asset
		else:wanted.erase(path)
	if closing:
		if pending.is_empty():queue_free()
		return
	for path in wanted.keys():
		if pending.size()>=(3 if grupos.is_empty() else 2):break
		if loaded.has(path) or pending.has(path):continue
		if ResourceLoader.load_threaded_request(path)==OK:pending[path]=true
		else:wanted.erase(path)
	if pending.is_empty():set_process(false)
