extends Node
var frame := 0
var recording := false
var c
var k
var errors := 0
func frames(n):
	for i in n:
		frame += 1
		await get_tree().process_frame
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"): get_tree().quit(2);return
	run.call_deferred()
func check(ok, msg):
	if not ok:
		push_error("CHECK FAILED "+msg)
		errors += 1
	else: print("OK ",msg)
func play(key,i=0):
	for card in c.combat_ui.hand_container.get_children():
		if not card.is_madness_blocked and card.card_data.id == "bv_"+key:
			if key == "golpe":
				c._on_card_targeting_started(card)
				var pointer = c.targeting_line
				pointer.set_process(false)
				for tick in 16:
					pointer.target_pos = pointer.start_pos.lerp(k.feet(i)-Vector2(0,95 if k.pack else 155),smoothstep(0,10,tick))
					pointer._check_for_targets(pointer.target_pos)
					pointer.update_curve()
					await frames(1)
				pointer.set_process(true)
				check(c.targeting_line.current_target == k.members[i],"Objetivo")
				c._on_card_targeting_ended(card)
				while c._action_in_progress: await frames(1)
			else: await c.play_card(card,c.player_visual)
			await frames(6)
			return
	print("Falta ",key)
func finish():
	print("TURNO ",c.turn_count," PV ",c.player_current_health," vs ",c._encounter_targets().size()," frame ",frame)
	await c._on_end_turn_pressed()
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN:
		if c.player_current_health<=0 or c._encounter_targets().is_empty(): return
		await frames(1)
	await frames(36)
func start(which):
	RunState.current_slot=94
	ProgressionManager.load_progression(94)
	RunState.reset_run_state()
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	menu.ring_trial.select(which)
	menu._prepare_new_run()
	menu.queue_free()
	RunState.player_current_sanity=82
	seed(16209)
	RunState.current_deck.clear()
	for key in ["golpe","golpe","escudo","escudo","escudo"]:
		RunState.current_deck.append(load("res://resources/letania/"+key+".tres"))
	c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN: await frames(1)
	k = c.ring
	await frames(32)
func run():
	Engine.time_scale=5
	await start(3)
	check(k.intent(c.enemy).value==15 and c.enemy.current_health==55,"Segar")
	await finish()
	check(c.player_current_health==35,"Daño 15")
	c.player_block=8
	await finish()
	check(k.bound==2 and k.exposed and k.intent(c.enemy).value==35,"Atar 8")
	c.save_combat_state()
	c.queue_free()
	await frames(8)
	c=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	await frames(48)
	k=c.ring
	check(k.exposed and k.bound==2 and k.intent(c.enemy).value==35,"Restauración")
	c.player_block=30
	await finish()
	check(c.player_current_health==30 and k.bound==1,"Cosechar")
	await finish()
	check(k.bound==0 and k.intent(c.enemy).value==18,"Preparar")
	await finish()
	c.player_block=9
	await finish()
	check(not k.exposed and k.intent(c.enemy).value==28,"Atar 9")
	c.sanity_manager.change_sanity(24-c.sanity_manager.current_sanity)
	await get_tree().create_timer(6).timeout
	check(k.seen>=5.6 and k.dark==1,"Apertura")
	c.sanity_manager.change_sanity(1)
	await get_tree().create_timer(1.4).timeout
	check(k.dark==0,"Cierre")
	c.queue_free()
	await frames(8)
	Engine.time_scale=1
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	await get_tree().create_timer(1.2).timeout
	print("END ",errors)
	get_tree().quit(errors)

