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
	print("TURNO ",k.word," ",k.detail.text," ",c.turn_count," PV ",c.player_current_health," vs ",c._encounter_targets().size()," frame ",frame)
	await c._on_end_turn_pressed()
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN:
		if c.player_current_health<=0 or c._encounter_targets().is_empty(): return
		await frames(1)
	await frames(56)
func start(which):
	RunState.current_slot=94
	ProgressionManager.load_progression(94)
	RunState.reset_run_state()
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	menu.ring_trial.select(which)
	menu._prepare_new_run()
	menu.queue_free()
	RunState.player_current_sanity=55
	seed(16209)
	RunState.current_deck.clear()
	for key in ["golpe","golpe","escudo","escudo","escudo"]:
		RunState.current_deck.append(load("res://resources/letania/"+key+".tres"))
	c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN: await frames(1)
	k = c.ring
	k.verse=162^0x51f7a8
	k.last_turn=-1
	k.begin()
	await frames(32)
func run():
	Engine.time_scale=5
	await start(4)
	check(not k.known() and k.word==0 and k.intent(c.enemy).value==6,"Neth oculta")
	await finish()
	check(c.sanity_manager.current_sanity==42 and k.known() and k.word==2,"Neth y Vael parcial")
	check(k.intent(c.enemy).value==27,"Vael intacta")
	await play("golpe")
	await play("golpe")
	check(k.intent(c.enemy).value==9,"Vael interrumpida")
	await finish()
	check(not k.known() and k.word==1,"Orva oculta")
	await finish()
	check(k.curse and k.intent(c.enemy).value==35,"Maldición")
	var saved=k.snapshot()
	c.save_combat_state()
	c.queue_free()
	await frames(9)
	c=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	await frames(48)
	k=c.ring
	check(k.snapshot()==saved and k.intent(c.enemy).value==35,"Carga idéntica")
	k.on_card(load("res://resources/letania/plegaria.tres"))
	check(not k.curse and k.intent(c.enemy).value==27,"Plegaria disipa Orva")
	for value in [50,49,25,24]:
		c.sanity_manager.change_sanity(value-c.sanity_manager.current_sanity)
		for i in 3:
			k.word=i
			check(k.known()==(value<(50 if i==2 else 25)),"Cordura %d signo %d"%[value,i])
	c.queue_free()
	await frames(8)
	Engine.time_scale=1
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	await get_tree().create_timer(1.3).timeout
	print("END ",errors)
	get_tree().quit(errors)

