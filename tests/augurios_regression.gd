extends Node
const O=preload("res://scripts/map/augurios.gd")
var errors:=0
var checks:=0
func check(ok:bool,what:String):
	checks+=1
	if not ok:
		push_error(what)
		errors+=1

func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	RunState.current_slot=3306
	ProgressionManager.load_progression(3306)
	RunState.reset_run_state()
	RunState.iniciar_letania()
	var pairs:={}
	for seed_id in 120:
		RunState.run_metrics.green_seed=seed_id
		var start:=O.room(1)
		var second:=O.room(3)
		pairs[start+"-"+second]=true
		check(start!=second and start in O.APERTURAS and second in O.APERTURAS,"dos aperturas distintas")
		check(O.room(1)==start and O.room(3)==second,"reabrir")
		check([O.room(5),O.room(7),O.room(8),O.room(9),O.room(11),O.room(13)]==["pozo","mercader","barca","campana","oraculo","teatro"],"orden")
	check(pairs.size()==6,"seis parejas")
	RunState.run_metrics.erase("giramecia")
	for col in 15:check(O.room(col)==O.LEGACY_ROOMS.get(col,""),"ruta anterior")
	RunState.run_metrics.giramecia=1
	for key in O.LEGACY_ROOMS.values()+["velo","bronce","aula","callador","luto"]:
		RunState.run_metrics.nombre_prestado={}
		var art:=O.illustration(key)
		check(art!=null and art.get_width()>0 and art.get_height()>0,"ilustración de "+key)
		RunState.player_current_sanity=50
		check(O.chapter(key).options.size()==3,"threshold")
		RunState.player_current_sanity=49
		var opts:Array=O.chapter(key).options
		check(opts.size()==4,"whisper")
		for o in opts:
			ProgressionManager.listener_memory.erase("orilla")
			RunState.run_metrics.nombre_prestado={}
			RunState.run_metrics.gold=30
			RunState.player_current_health=25
			RunState.player_current_sanity=35
			var count:=RunState.current_deck.size()
			check(O.apply(key,o),o.id)
			check(not O.apply(key,o),"duplicate")
			check(RunState.player_current_health==25+o.hp,"life")
			check(RunState.player_current_sanity==35+o.mind,"mind")
			check(RunState.run_metrics.gold==30+o.gold,"gold")
			check(RunState.current_deck.size()==count+int(o.card!=""),"deck")
	RunState.run_metrics.nombre_prestado={"callador":"padron"}
	check(O.chapter("luto").options[0].gold==-4,"tarifa de entierro")
	RunState.run_metrics.nombre_prestado={"callador":"pasar"}
	check(O.chapter("luto").options[0].gold==-2 and "dentadura" in O.chapter("luto").line,"el reparto sigue")
	RunState.run_metrics.nombre_prestado={"pozo":"ines"}
	RunState.player_current_sanity=90
	check(O.chapter("teatro").options.size()==4,"memory")
	RunState.player_current_health=1
	RunState.run_metrics.gold=0
	check(not O.apply("mercader",O.chapter("mercader").options[0]),"gold gate")
	check(not O.apply("oraculo",O.chapter("oraculo").options[0]),"health gate")
	_check_routes()
	print("RESULT ",checks," errors ",errors)
	# Las opciones disparan sonidos en _ready. Dejar pasar el primer ciclo del motor
	# antes de detener las voces y esperar a que el mezclador las libere.
	for i in 2: await get_tree().process_frame
	await AudioManager.prepare_shutdown()
	get_tree().quit(errors)

func _check_routes():
	RunState.reset_run_state()
	RunState.iniciar_letania()
	RunState.run_metrics.green_seed=3
	RunState.current_map=O.Green.generate(3)
	RunState.run_metrics.gold=30
	check(O.apply("callador",O.chapter("callador").options[1]),"denuncia")
	check(RunState.save_run_to_slot(3306)==OK,"guardar la ruta nueva")
	RunState.run_metrics={}
	check(RunState.load_run_from_slot(3306),"cargar la ruta nueva")
	check(O.room(1)=="callador" and O.room(3)=="luto" and O.chapter("luto").options[0].gold==-4,"conservar jornal y pareja")
	RunState.run_metrics.erase("giramecia")
	RunState.run_metrics.nombre_prestado={"pozo":"ines"}
	check(RunState.save_run_to_slot(3306)==OK,"guardar ruta anterior")
	RunState.run_metrics={}
	check(RunState.load_run_from_slot(3306),"cargar ruta anterior")
	RunState.player_current_sanity=90
	check(O.room(1)=="pozo" and O.room(13).is_empty() and O.chapter("teatro").options.size()==4,"conservar a Inés")
	RunState.player_current_sanity=35
	for link in [["callador","luto"],["luto","callador"],["grajo","campana"],["pozo","mercader"],["mercader","oraculo"],["oraculo","teatro"],["pozo","teatro"]]:
		RunState.run_metrics.nombre_prestado={}
		var seen:=[O.chapter(link[1]).line]
		for choice in O.chapter(link[0]).options:
			RunState.run_metrics.nombre_prestado[link[0]]=choice.id
			var story:String=O.chapter(link[1]).line
			check(story not in seen,"huella de "+choice.id+" en "+link[1])
			seen.append(story)
