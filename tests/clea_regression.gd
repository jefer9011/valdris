extends Node
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("CHECK FAILED: "+message)

func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	var player = load("res://scenes/ui/player_visual.tscn").instantiate()
	add_child(player)
	var actor = player.clea
	actor.set_process(false)
	for key in actor.sheets:
		var tex = actor.sheets[key]
		var cell:=448 if str(key).begins_with("fx") else 672
		check(tex != null and tex.get_width()==cell*4 and tex.get_height() % cell == 0,key)
	player.update_block(8)
	actor._process(0.1)
	check(actor.guard>0 and actor.guard<1,"levantamiento gradual")
	actor._process(0.11)
	check(actor.guard==1,"guardia")
	actor.reaction(7,0)
	check(actor.action=="block","parada")
	actor._process(0.5)
	player.update_block(0)
	actor.reaction(1,2)
	check(actor.action=="break","rotura leve")
	actor.reaction(7,11)
	check(actor.action=="crush","rotura pesada")
	actor._process(0.61)
	check(actor.guard==0,"expuesta")
	actor.reaction(0,9)
	check(actor.action=="hurt","daño leve")
	actor.reaction(0,10)
	check(actor.action=="hurt_h","daño fuerte")
	actor._process(0.61)
	actor.ritual(load("res://resources/letania/plegaria.tres"))
	check(actor.fx=="fx3","recuperación")
	actor.start("death")
	actor.reaction(0,10)
	check(actor.action=="death","derrota sin doble reacción")
	player.queue_free()
	await get_tree().process_frame
	print("CLEA ",checks," checks, ",failures," fallos")
	get_tree().quit(1 if failures else 0)
