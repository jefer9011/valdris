extends Node
var frame := 0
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
	menu.dancer_trial.button_pressed = true
	menu._prepare_new_run()
	menu.queue_free()
	seed(16209)
	RunState.current_deck.clear()
	for key in ["golpe","golpe","escudo","escudo","escudo"]:
		RunState.current_deck.append(load("res://resources/letania/"+key+".tres"))
	c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN: await frames(1)
	k = c.dancer
	await frames(32)
func run():
	Engine.time_scale = 6
	RunState.reset_run_state()
	check(MapGenerator._create_node(MapNodeData.NodeType.BOSS).target_enemy.contains("congregacion"),"Clásico")
	await start()
	var bosses := 0
	for node in MapGenerator.generate_map().nodes:
		if node.type == MapNodeData.NodeType.BOSS:
			bosses += 1
			check(node.target_enemy == RunState.current_enemy_path,"Jefe de Letanía")
	check(bosses>0 and k.intent().value == 14,"Filo inicial")
	await play("golpe")
	await play("escudo")
	check(k.intent().value==14,"Dos cartas")
	await play("escudo")
	check(k.intent().value==22,"Tres cartas")
	await finish()
	check(k.intent().value==24,"Contradanza")
	await play("golpe")
	check(c.enemy.current_health==60 and k.intent().value==24,"Primer ataque +2")
	await play("golpe")
	check(c.enemy.current_health==51 and k.intent().value==12,"Dos ataques")
	await finish()
	check(k.intent().value==17,"Llanto")
	for block in [8,9]:
		c.player_block = block
		var before: int = c.sanity_manager.current_sanity
		await k.act(k.intent(),1.0)
		check(before-c.sanity_manager.current_sanity == (8 if block==8 else 0),"Llanto con %d" % block)
	c.enemy.current_health=40
	await k.hit(false)
	check(not k.coda,"40 PV")
	c.enemy.current_health=39
	await k.hit(true)
	check(k.coda and k.intent().value==20,"39 PV")
	c.save_combat_state()
	c.queue_free()
	await frames(6)
	c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	await frames(42)
	k=c.dancer
	check(k.coda and k.phase==2 and k.variants==[1,1,2] and k.music[1].volume_db > -11,"Restauración de Coda y variaciones")
	c.player_block=0
	c.player_current_health=50
	await finish()
	check(k.intent().value==17,"Filo en Coda")
	await finish()
	check(k.intent().value==27,"Contradanza en Coda")
	c.enemy.current_health=1
	await play("golpe")
	await frames(55)
	check(c.fsm.current_state == CombatStateMachine.State.VICTORY and not k.visible and not k.music[0].playing,"Victoria y disolución")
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

