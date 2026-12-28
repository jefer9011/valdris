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
		if card.card_data.id == "bv_"+key:
			if key == "golpe":
				c._on_card_targeting_started(card)
				c.targeting_line._check_for_targets(k.feet(i)-Vector2(0,95))
				check(c.targeting_line.current_target == k.members[i],"Objetivo")
				c._on_card_targeting_ended(card)
				while c._action_in_progress: await frames(1)
			else: await c.play_card(card,c.player_visual)
			await frames(6)
			return
	check(false,"Falta "+key)
func finish():
	print("TURNO ",c.turn_count," PV ",c.player_current_health," vs ",c._encounter_targets().size()," frame ",frame)
	await c._on_end_turn_pressed()
	while c.fsm.current_state != CombatStateMachine.State.PLAYER_TURN:
		if c.player_current_health<=0: return
		await frames(1)
	await frames(18)
func start(which, seal := -1):
	RunState.current_slot=94
	ProgressionManager.load_progression(94)
	RunState.reset_run_state()
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	menu.ring_trial.select(which)
	menu._prepare_new_run()
	menu.queue_free()
	if seal >= 0:
		RunState.current_map=MapData.new()
		var node := MapNodeData.new()
		node.column = 4
		node.row = 0
		node.target_enemy=RunState.current_enemy_path
		RunState.current_map.nodes.append(node)
		RunState.last_visited_node_idx=0
		RunState.player_current_sanity=seal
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
	await start(1)
	check(c.enemy.current_health==58 and k.intent(c.enemy).value==11,"Caballero 58 y Estocada 11")
	await play("golpe")
	check(k.intent(c.enemy).value==11,"Una carta ofensiva")
	await play("golpe")
	check(k.intent(c.enemy).value==20,"Segunda ofensiva +9")
	await play("escudo")
	await finish()
	check(k.intent(c.enemy).value==14 and c.player_current_health==45,"Tajo y mínimo de Letanía")
	await play("golpe")
	check(c.enemy.current_health==31,"Primer ataque en Tajo +2")
	await finish()
	check(k.intent(c.enemy).value==18,"Sentencia")
	await finish()
	check(k.intent(c.enemy).value==11,"Ciclo completo")
	c.queue_free()
	await frames(8)
	await start(2)
	var classes := []
	for node in MapGenerator.generate_map().nodes:
		classes.append(node.target_enemy.get_file())
	check("palido.tres" in classes and "jauria.tres" in classes,"Ambos en el mapa")
	check(c._encounter_targets().size()==3 and k.pressure(),"Tres cuerpos")
	check(k.intent(c.enemy).value==11 and k.intent(k.members[1]).value==19,"Manada +3")
	var lectura = c.combat_ui.ritual_layout.reading
	lectura.cursor = Vector2(-1,-1)
	for i in 3:
		check(k.pick(k.panel(i).get_center())==k.members[i],"Etiqueta %d"%i)
		var ficha: Control = lectura.chips[i]
		ficha.grab_focus()
		await frames(10)
		var ayuda = TooltipManager.columna
		check(ayuda != null and TooltipManager.anchor == ficha, "Intención del sabueso %d"%i)
		if ayuda:
			check(not ayuda.hilo.is_empty(), "Filamento del sabueso %d"%i)
			for otra in lectura.chips:
				check(not ayuda.get_global_rect().intersects(otra.get_global_rect()), "Medallones despejados")
		for j in 3:
			check(absf(k.luz_sabuesos[j] - float(i == j)) < .02, "Iluminación individual %d / %d"%[i,j])
	lectura.chips[2].release_focus()
	await frames(10)
	check(k.luz_sabuesos.length() < .02 and not TooltipManager.columna, "Se apaga la Jauría al salir")
	await play("golpe")
	await play("golpe")
	check(not k.living(0) and k.pick(k.feet(0))==null,"Cae el primero")
	check(k.intent(k.members[1]).value==12,"Desgarro pierde 7")
	await play("escudo")
	await finish()
	check(c.player_current_health==50,"El escudo detiene todo el daño")
	check(k.members[2].block==4,"Guardia 4")
	c.save_combat_state()
	c.queue_free()
	await frames(8)
	c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	await frames(45)
	k=c.ring
	check(not k.living(0) and k.living(1) and k.living(2),"Persisten los supervivientes")
	check(k.members[2].block==4 and k.intent(k.members[1]).value==10,"Bloqueo y vínculo restaurados")
	await play("golpe",2)
	check(k.members[2].current_health==5 and k.members[1].current_health==16,"Objetivo III bloquea 4")
	await play("golpe",2)
	check(c._encounter_targets().size()==1 and k.living(1),"II sigue en combate")
	await finish()
	await play("golpe",1)
	await play("golpe",1)
	await frames(60)
	check(c.fsm.current_state==CombatStateMachine.State.VICTORY,"Victoria sin líder")
	c.queue_free()
	await frames(8)
	for sanity in [75,50,49]:
		await start(2,sanity)
		check(c.enemy.block==(12 if sanity==75 else (4 if sanity==50 else 0)),"Sello %d"%sanity)
		if sanity==75:
			await play("golpe",2)
			await play("golpe",2)
			check(not k.living(2) and k.intent(c.enemy).value==8 and k.intent(k.members[1]).value==16,"Al caer III se mantiene el vínculo")
		c.queue_free()
		await frames(8)
	Engine.time_scale=1
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	await get_tree().create_timer(1.2).timeout
	print("END fallos ", errors)
	get_tree().quit(errors)

