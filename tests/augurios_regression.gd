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
	for key in O.ROOMS.values()+["velo","bronce","aula"]:
		RunState.run_metrics.nombre_prestado={}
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
	RunState.run_metrics.nombre_prestado={"pozo":"ines"}
	RunState.player_current_sanity=90
	check(O.chapter("teatro").options.size()==4,"memory")
	RunState.player_current_health=1
	RunState.run_metrics.gold=0
	check(not O.apply("mercader",O.chapter("mercader").options[0]),"gold gate")
	check(not O.apply("oraculo",O.chapter("oraculo").options[0]),"health gate")
	print("RESULT ",checks," errors ",errors)
	get_tree().quit(errors)
