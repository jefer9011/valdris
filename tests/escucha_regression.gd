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
	print("TURNO ",c.turn_count," ",frame)
	await c._on_end_turn_pressed()
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN:
		if c.player_current_health<=0 or c._encounter_targets().is_empty(): return
		await frames(1)
	await frames(56)
func start(which):
	RunState.current_slot=93
	ProgressionManager.load_progression(93)
	RunState.reset_run_state()
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	menu.ring_trial.select(which+5)
	menu._prepare_new_run()
	menu.queue_free()
	RunState.player_current_sanity=24
	seed(16209)
	RunState.current_deck.clear()
	for key in ["golpe","golpe","escudo","escudo","escudo","golpe","escudo"]:
		RunState.current_deck.append(load("res://resources/letania/"+key+".tres"))
	c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN: await frames(1)
	k = c.ring
	
	await frames(32)
func run():
	for i in 3:
		await start(i)
		var e=c.escucha
		check(e.active==i and e.state.seen and e.visible,"Vínculo "+str(i))
		check(c.player_block== (6 if i==0 else 0),"Bloqueo")
		check(c.player_strength==int(i==1) and c.sanity_manager.current_sanity==(18 if i==1 else 24),"Fuerza y mente")
		check(c.combat_ui.hand_container.get_child_count()==5+int(i==2),"Robo")
		if i==2:
			await frames(68)
			c.sanity_manager.change_sanity(42)
			await finish()
			print("TURNO ",c.turn_count," energia ",c.energy)
			check(c.energy==2,"Coste turno dos")
			e.archive(false)
			check(not e.state.get("filed",false),"Ensayo sin memoria")
			e.trial=false
			e.history=[]
			ProgressionManager.listener_memory={}
			for j in 3: RunState.record_metric("node_entered")
			e.state.page=false
			e.state.seen=true
			e.state.choices=[]
			e.state.last_step=0
			c.sanity_manager.current_sanity=20
			answer.call_deferred(e)
			await e.after()
			check(e.state.pending==1 and e.state.choices==[1],"Decisión y página")
			var uid=e.state.uid
			e.state.played=[0,0,3]
			e.selected.emit.call_deferred(0)
			await e.testimony(6)
			check(e.state.gold==12 and e.gift()==1 and e.gift()==1 and e.gift()==0,"Confidente y caducidad")
			e.archive(false)
			e.archive(false)
			ProgressionManager.load_progression(93)
			check(ProgressionManager.listener_memory.history.size()==1 and not ProgressionManager.listener_memory.history[0].win and ProgressionManager.listener_memory.pages==[0],"Memoria tras muerte")
			check(RunState.save_run_to_slot(93)==OK and RunState.load_run_from_slot(93) and RunState.run_metrics.listener.uid==uid,"Recarga")
			var second=load("res://scripts/combat/escucha.gd").new()
			add_child(second)
			second.setup(c,false)
			check(second.active==1 and second.state.pending==-1,"Un combate")
			second.queue_free()
			RunState.run_metrics={"events":[],"listener_roll":6}
			var normal=load("res://scripts/combat/escucha.gd").new()
			add_child(normal)
			normal.setup(c,false)
			check(not normal.visible and not normal.is_processing(),"Sin aparición")
			check(normal.state.bond==1 and normal.levels[2]==1,"Herencia de vínculo y marca")
			normal.queue_free()
		c.queue_free()
		await frames(5)
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	await get_tree().create_timer(1.4).timeout
	print("END ",errors)
	get_tree().quit(errors)
func answer(e):
	await frames(4)
	e.selected.emit(0)
	await frames(4)
	e.selected.emit(1)

