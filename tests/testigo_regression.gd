extends Node
var c
func frames(n):
	for i in n: await get_tree().process_frame
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"): get_tree().quit(2);return
	run.call_deferred()
var errors := 0
func check(ok, message):
	if not ok:
		push_error("CHECK FAILED "+message)
		errors += 1
	else: print("OK ",message)
func attack(cut=false):
	for card in c.witness.hand():
		if card.card_data.damage > 0:
			var w = c.witness
			var target = w.pick(w.neck() if cut else w.eye())
			check(c._get_target_validator(card.card_data).call(target),"Selección")
			c._on_card_targeting_started(card)
			c.targeting_line._check_for_targets(w.neck() if cut else w.eye())
			check(c.targeting_line.current_target == target,"Arrastre")
			if cut: check(CardFaceRules.compact(card).contains("CORTAR VÍNCULO"),"Vista previa del cuello")
			c._on_card_targeting_ended(card)
			while c._action_in_progress: await frames(1)
			await frames(16)
			return
	check(false,"Falta ataque")
func finish():
	await c._on_end_turn_pressed()
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN: await frames(1)
	await frames(24)
func run():
	Engine.time_scale = 5
	RunState.current_slot=99
	ProgressionManager.load_progression(99)
	RunState.reset_run_state()
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	menu.trial.button_pressed = true
	menu._prepare_new_run()
	menu.queue_free()
	check(RunState.is_in_combat and RunState.current_enemy_path.ends_with("testigo.tres"),"Entrada de ensayo")
	var count := 0
	seed(16206)
	for i in 32:
		for node in MapGenerator.generate_map().nodes:
			if node.target_enemy.ends_with("testigo.tres"):
				count += 1
				if node.column < 7 or node.type != MapNodeData.NodeType.ELITE: check(false,"Nodo incorrecto")
	check(count > 0,"Presencia en élites · %d en 32 mapas" % count)
	seed(16205)
	RunState.current_deck.clear()
	for key in ["golpe","golpe","golpe","escudo","escudo"]:
		RunState.current_deck.append(load("res://resources/letania/"+key+".tres"))
	c=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN: await frames(1)
	await frames(35)
	var w = c.witness
	check(w.alive() and c.enemy.current_health == 58,"Ojo 58")
	check(w.pick(w.eye()) == c.enemy and w.pick(w.neck()) == w,"Zonas")
	var state = w.snapshot()
	var mark = w.marked
	w.restore(state)
	check(mark != null and w.marked == mark,"Marca persistente")
	var sanity = c.sanity_manager.current_sanity
	await c.play_card(mark,c.player_visual)
	check(c.sanity_manager.current_sanity == sanity-6,"Delación")
	await attack()
	check(c.enemy.current_health < 58,"Daño al ojo")
	await finish()
	check(w.phase == 1,"Memoria")
	await attack()
	var hp = c.enemy.current_health
	await attack()
	check(c.enemy.current_health == hp-3,"Memoria absorbe seis")
	await finish()
	check(w.phase == 2 and w.intent().value == 24,"Veredicto")
	hp = c.enemy.current_health
	await attack(true)
	check(w.cut and w.pick(w.neck()) == null and w.intent().value == 9 and hp == c.enemy.current_health,"Corte")
	c.save_combat_state()
	c.queue_free()
	await frames(5)
	c=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	await frames(30)
	w = c.witness
	check(w.cut and w.intent().value == 9,"Corte persistente")
	var life = c.player_current_health
	await finish()
	check(life-c.player_current_health == 9 and w.phase == 0 and not w.cut,"Reposesión")
	c.sanity_manager.change_sanity(-40)
	check(not c.madness_eye.visible,"Sin doble ojo")
	c.enemy.current_health = 1
	await attack()
	await frames(120)
	check(w.clip == "free" and c.fsm.current_state == CombatStateMachine.State.VICTORY,"Liberación")
	check(is_instance_valid(c.epilogue),"Epílogo abierto")
	if is_instance_valid(c.epilogue):
		c.epilogue.choose(0)
		for i in 600:
			if c.epilogue.done: break
			await frames(1)
		c.epilogue.finish()
		for i in 600:
			if c.results_ui.visible: break
			await frames(1)
		check(c.results_ui.visible,"Epílogo resuelto")
	c.queue_free()
	Engine.time_scale = 1
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	await get_tree().create_timer(1.0).timeout
	print("Testigo errores ",errors)
	get_tree().quit(errors)

