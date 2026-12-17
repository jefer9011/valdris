extends Node
var frame := 0
var c
var k
var errors := 0
func frames(n):
	for i in n: await get_tree().process_frame
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"): get_tree().quit(2);return
	run.call_deferred()
func check(ok, msg):
	if not ok:
		push_error("CHECK FAILED "+msg)
		errors += 1
	else: print("OK ",msg)
func play(key):
	for card in c.combat_ui.hand_container.get_children():
		if card.card_data.id == "bv_"+key:
			if key == "golpe":
				c._on_card_targeting_started(card)
				c.targeting_line._check_for_targets(k.feet()-Vector2(0,200))
				check(c.targeting_line.current_target == c.enemy,"Objetivo")
				c._on_card_targeting_ended(card)
				while c._action_in_progress: await frames(1)
			else: await c.play_card(card,c.player_visual)
			await frames(6)
			return
	check(false,"Falta "+key)
func finish():
	print("TURNO ",c.turn_count," PV ",c.player_current_health," vs ",c.enemy.current_health," · ",k.intent()," frame ",frame)
	await c._on_end_turn_pressed()
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN:
		if c.player_current_health<=0: return
		await frames(1)
	await frames(18)
func start():
	RunState.current_slot=94
	ProgressionManager.load_progression(94)
	RunState.reset_run_state()
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	menu.captain_trial.button_pressed = true
	menu._prepare_new_run()
	menu.queue_free()
	seed(16208)
	RunState.current_deck.clear()
	for key in ["golpe","golpe","escudo","escudo","escudo"]:
		RunState.current_deck.append(load("res://resources/letania/"+key+".tres"))
	c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN: await frames(1)
	k = c.captain
	await frames(32)
func run():
	Engine.time_scale = 6
	await start()
	check(k!=null and c.enemy.current_health==58,"Inicio")
	await play("golpe")
	check(c.player_current_health==49 and c.enemy.current_health==50,"Guardia")
	await play("golpe")
	check(c.player_current_health==49 and c.player_block==5 and k.intent().value==17,"Contra bloqueada y Aguja provocada")
	await play("escudo")
	await finish()
	check(k.streak==1 and k.phase==1 and k.intent().value==14,"Conserva la racha")
	check(c.get_card_damage_context(load("res://resources/letania/golpe.tres")).strength == 2,"Apertura de Reverencia")
	await play("escudo")
	await play("escudo")
	check(k.streak==0 and c.enemy.current_health==40,"Burla")
	await finish()
	check(k.intent().value==10,"Vacío")
	var sanity = c.sanity_manager.current_sanity
	await play("golpe")
	await play("golpe")
	await play("escudo")
	await finish()
	check(c.sanity_manager.current_sanity==sanity-15 and k.mirror(),"Vacío y coste de turno")
	c.save_combat_state()
	var saved = RunState.combat_state.duplicate(true)
	await play("escudo")
	var hp = c.player_current_health
	var foe = c.enemy.current_health
	await play("golpe")
	check(c.player_current_health==hp and c.player_block==0 and c.enemy.current_health==foe and not k.mirror(),"Reflejo absorbido")
	check(k.snapshot().broken and k.streak==0,"Ataque reinicia racha")
	await play("golpe")
	check(c.enemy.current_health==foe-6 and c.player_current_health==hp-1,"Guardia tras espejo")
	await finish()
	check(not k.charged and k.intent().value==11,"Sin carga")
	c.queue_free()
	await frames(6)
	RunState.combat_state=saved
	c=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	await frames(26)
	k=c.captain
	check(k.mirror() and k.streak==1 and not c.enemy.visible,"Restauración del espejo")
	await finish()
	check(k.charged and k.intent().value==15,"Carga +4")
	await play("escudo")
	await play("golpe")
	await play("golpe")
	check(k.anger and k.intent().value==21,"Furia y bonificaciones acumuladas")
	await finish()
	check(not k.charged and k.phase==1,"Consume carga")
	await play("golpe")
	if k.alive(): await play("golpe")
	await frames(44)
	check(c.fsm.current_state == CombatStateMachine.State.VICTORY,"Victoria")
	c.queue_free()
	await frames(5)
	await start()
	c.enemy.current_health=15
	k.fury()
	check(not k.anger,"Sin furia a 15")
	c.enemy.current_health=14
	k.fury()
	check(k.anger,"Furia a 14")
	c.enemy.current_health=1
	for i in 3: await play("escudo")
	await frames(44)
	check(c.fsm.current_state == CombatStateMachine.State.VICTORY,"Burla puede derrotarlo")
	c.queue_free()
	await frames(5)
	Engine.time_scale=1
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	await get_tree().create_timer(1.0).timeout
	print("END fallos ",errors)
	get_tree().quit(errors)

