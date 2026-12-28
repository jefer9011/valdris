extends Node
const Green = preload("res://scripts/map/verde.gd")
const Combat = preload("res://scenes/combat/combat_prototype.tscn")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()

func route() -> void:
	for code in ["H", "I", "W", "K", "F", "D"]:
		var path := "res://resources/umbral/%s.tres" % Green.FOES[code]
		RunState.current_map = MapData.new()
		for i in 4:
			var n := MapNodeData.new()
			n.column = i
			n.type = MapNodeData.NodeType.BOSS if code == "D" else MapNodeData.NodeType.ELITE
			n.target_enemy = path
			RunState.current_map.nodes.append(n)
			if i == 0: continue # Rama no visitada.
			var expected := Green.PESADOR if i == 2 and code in ["H","I","W"] else path
			n.target_enemy = Green.rival_for(n)
			check(n.target_enemy == expected, "Relevo %s en %d" % [code, i])
			n.is_visited = true
			check(Green.rival_for(n) == expected, "El rival resuelto cambió.")

func run() -> void:
	RunState.current_slot = 93
	ProgressionManager.load_progression(93)
	RunState.reset_run_state()
	RunState.iniciar_letania()
	route()
	RunState.current_map = Green.generate(8363)
	RunState.run_metrics.green_seed = 8363
	RunState.run_metrics.listener_roll = 6
	for i in RunState.current_map.nodes.size():
		var node = RunState.current_map.nodes[i]
		if node.visual_symbol == "H" and node.column in [6, 8]:
			node.target_enemy = Green.rival_for(node)
			node.is_visited = true
			RunState.last_visited_node_idx = i
	RunState.current_enemy_path = RunState.current_map.nodes[RunState.last_visited_node_idx].target_enemy
	check(RunState.current_enemy_path == Green.PESADOR, "No se resolvió la segunda H de 8363.")
	if failures:
		get_tree().quit(1)
		return
	RunState.is_in_combat = true
	var fight = Combat.instantiate()
	add_child(fight)
	await get_tree().create_timer(4.0).timeout
	var r = fight.ring
	var m = fight.enemy
	check(m.current_health == 84, "Salud inicial")
	var warning := {"seal": 1, "previous": 1, "closures": [1, 2], "mark": 2, "rounds": 1,
		"attacks": 1, "guards": 0, "offering": true, "phase": 1, "reward_due": false, "chains_broken": false}
	m.current_health = 22
	r.encounter_load(warning)
	check(r.intent(m).value == 7 and r.intent(m).due and not r.intent(m).avoid, "Dentelladas")
	check(r.heading.text.contains("5 × 2"), "Daño anunciado")
	fight.save_combat_state()
	r.previous_closures.clear()
	check(RunState.save_run_to_slot(93) == OK, "Guardado")
	RunState._clear_memory()
	check(RunState.load_run_from_slot(93), "Lectura")
	check(RunState.current_map.nodes[RunState.last_visited_node_idx].target_enemy == Green.PESADOR, "Mapa restaurado")
	r.encounter_load(RunState.combat_state.rival_verde)
	check(r.encounter_save() == warning, "El guardado perdió datos de la balanza")
	r.glass_play(load("res://resources/letania/voto.tres"))
	check(r.intent(m).avoid and r.intent(m).value == 14, "Contrapeso y marca")
	await r.act(m, r.intent(m), 1.0)
	var pending = r.encounter_save()
	r.encounter_load(pending)
	r.after_advance(m)
	r.after_advance(m)
	check(m.vulnerable_turns == 1 and not r.reward_due, "Vulnerable debe aplicarse una vez")
	r.encounter_load(r.encounter_save())
	check(r.chains_broken and r.heading.text.contains("culpa"), "Las cadenas deben seguir rotas")
	m.advance_turn()
	r.update_board()
	check(m.vulnerable_turns == 0 and r.heading.text == "Cadenas rotas", "Caducidad del equilibrio")
	r.glass_play(load("res://resources/letania/plegaria.tres"))
	check(r.seal == 3 and r.intent(m).bite, "Segunda Ofrenda")
	print("PESADOR_REGRESSION failures=", failures)
	await AudioManager.prepare_shutdown()
	get_tree().quit(int(failures > 0))
