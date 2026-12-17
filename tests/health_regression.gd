extends Node
var checks: int = 0
var failures: Array[String] = []

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error("HEALTH CHECK FAILED: " + message)

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		push_error("Usa el ejecutor de pruebas con guardados aislados.")
		get_tree().quit(2)
		return
	run.call_deferred()

func wait_scene(path: String) -> Node:
	for i in range(10000):
		var scene := get_tree().current_scene
		if scene and scene.scene_file_path == path:
			if path.contains("combat_prototype"):
				if scene.fsm.current_state != CombatStateMachine.State.PLAYER_TURN:
					await get_tree().process_frame
					continue
			return scene
		await get_tree().process_frame
	check(false, "scene transition timeout: " + path)
	return null

func check_health(bar: HealthBarUI, hp: int, maximum: int, context: String) -> void:
	check(bar.current_health == hp, context + " current life")
	check(bar.max_health == maximum, context + " maximum life")
	check(bar.health_text.text == "%d / %d" % [hp,maximum], context + " visible label")
	check(is_equal_approx(bar.health_bar.anchor_right, float(hp) / maximum), context + " fill ratio")

func run() -> void:
	Engine.time_scale = 60.0
	seed(21)
	ProgressionManager.load_progression(98)
	RunState.current_slot = 98
	RunState.reset_run_state()
	RunState.player_current_health = 23
	RunState.player_max_health = 50
	RunState.player_current_sanity = 80
	RunState.player_max_sanity = 120
	RunState.current_map = MapGenerator.generate_map()
	var rest_node: MapNodeData = RunState.current_map.nodes[0]
	rest_node.type = MapNodeData.NodeType.REST
	var battle_node: MapNodeData = RunState.current_map.nodes[rest_node.connections[0]]
	battle_node.type = MapNodeData.NodeType.COMBAT
	battle_node.target_enemy = "res://resources/enemies/el_cosechador.tres"
	# Keep this test node rooted while the actual current scene changes normally.
	var map_scene = load("res://scenes/map/map.tscn").instantiate()
	get_tree().root.add_child(map_scene)
	get_tree().current_scene = map_scene
	check_health(map_scene._health_bar,23,50,"map before rest")
	check(map_scene._sanity_bar.max_sanity == 120, "map uses actual maximum sanity")
	while map_scene._transitioning: await get_tree().process_frame
	map_scene._on_node_selected(rest_node)
	while map_scene._transitioning: await get_tree().process_frame
	map_scene._rest_ui.resolve("heal")
	map_scene._rest_ui.close_refuge()
	while is_instance_valid(map_scene._rest_ui): await get_tree().process_frame
	check(RunState.player_current_health == 36, "rest heals persistent life")
	check_health(map_scene._health_bar,36,50,"map after rest")
	while map_scene._transitioning: await get_tree().process_frame
	map_scene._on_node_selected(battle_node)
	var combat = await wait_scene("res://scenes/combat/combat_prototype.tscn")
	check(combat.player_current_health == 36 and combat.player_max_health == 50, "combat reads same life after rest")
	check_health(combat.player_visual.health_bar_ui,36,50,"combat on entry")
	combat.player_block = 0
	combat.player_vulnerable_turns = 0
	combat.enemy.strength = 0
	combat.enemy.weak_turns = 0
	await combat._execute_enemy_action(combat.enemy, {"name":"Hit", "type":"ATTACK", "value":8})
	check_health(combat.player_visual.health_bar_ui,28,50,"combat after damage")
	combat.enemy.block = 0
	combat.enemy.current_health = 1
	var attack = combat._add_card_to_hand(CardPoolManager.get_card("golpe_consagrado"))
	await combat.play_card(attack,combat.enemy)
	for i in range(10000):
		if combat.results_ui.visible: break
		await get_tree().process_frame
	combat._on_victory_continue()
	map_scene = await wait_scene("res://scenes/map/map.tscn")
	check(RunState.player_current_health == 28, "battle transfers actual remaining life")
	check_health(map_scene._health_bar,28,50,"map after victory")
	# A max-life penalty clamps and redraws without confusing maximum with current.
	var event = load("res://scenes/ui/event_ui.tscn").instantiate()
	add_child(event)
	await event._apply_effects({"max_hp":-25})
	map_scene.render_map()
	check_health(map_scene._health_bar,25,25,"map after event max-life penalty")
	event.queue_free()
	# Reload the save and enter another real battle with the event-adjusted maximum.
	check(RunState.save_run_to_slot(98) == OK, "save current life")
	RunState.player_current_health = 1
	RunState.player_max_health = 1
	check(RunState.load_run_from_slot(98), "reload health state")
	map_scene.render_map()
	check_health(map_scene._health_bar,25,25,"map after reload")
	RunState.player_current_health = 9
	map_scene.render_map()
	check_health(map_scene._health_bar,9,25,"map after external life change")
	var previous: MapNodeData = RunState.current_map.nodes[RunState.last_visited_node_idx]
	battle_node = RunState.current_map.nodes[previous.connections[0]]
	battle_node.type = MapNodeData.NodeType.COMBAT
	battle_node.target_enemy = "res://resources/enemies/el_cosechador.tres"
	while map_scene._transitioning: await get_tree().process_frame
	map_scene._on_node_selected(battle_node)
	combat = await wait_scene("res://scenes/combat/combat_prototype.tscn")
	check_health(combat.player_visual.health_bar_ui,9,25,"battle after reduced max-life event")
	# Display boundaries, without damage animations changing the numeric state.
	for hp in [0,1,24,25]:
		RunState.player_current_health = hp
		var panel = load("res://scenes/map/map.tscn").instantiate()
		add_child(panel)
		check_health(panel._health_bar,hp,25,"map boundary %d" % hp)
		panel.queue_free()
	combat.queue_free()
	for i in range(12): await get_tree().process_frame
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	AudioManager._sounds.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1.0
	for i in range(30): await get_tree().process_frame
	print("HEALTH_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
