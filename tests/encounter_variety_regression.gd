extends Node
var checks := 0
var failures: Array[String] = []
var rendered := false
var capture_dir := ""
func check(ok: bool,message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error("CHECK FAILED: " + message)
func frames(n: int = 30) -> void:
	for i in n: await get_tree().process_frame
func capture(name: String) -> void:
	if not rendered: return
	await frames(8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(name+".png"))
func chain(kind: int,n: int) -> MapData:
	var map := MapData.new()
	for i in n:
		var node := MapNodeData.new()
		node.type = kind
		node.column = i
		node.position = Vector2(i*30,100)
		if i<n-1: node.connections.append(i+1)
		map.nodes.append(node)
	return map
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	rendered = "--capture" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="): capture_dir = arg.trim_prefix("--capture-dir=")
	if rendered: DirAccess.make_dir_recursive_absolute(capture_dir)
	run.call_deferred()
func run() -> void:
	Engine.time_scale = 40
	for iteration in 40:
		var map := chain(MapNodeData.NodeType.COMBAT,18)
		for i in map.nodes.size(): map.nodes[i].position.x += iteration
		var duplicate := map.duplicate(true) as MapData
		MapGenerator.assign_varied_encounters(map)
		MapGenerator.assign_varied_encounters(duplicate)
		var seen := {}
		for i in map.nodes.size():
			check(map.nodes[i].target_enemy == duplicate.nodes[i].target_enemy,"Distribution is deterministic")
			seen[map.nodes[i].target_enemy] = true
			if i>0: check(map.nodes[i].target_enemy != map.nodes[i-1].target_enemy,"No immediate repeats on a route")
			if i>1: check(map.nodes[i].target_enemy != map.nodes[i-2].target_enemy,"No alternating two-enemy loop")
		check(seen.size() >= 10,"A sufficiently long route includes broad tactical variety")
	var elites := chain(MapNodeData.NodeType.ELITE,10)
	MapGenerator.assign_varied_encounters(elites)
	for i in range(1,10): check(elites.nodes[i].target_enemy != elites.nodes[i-1].target_enemy,"Elites alternate when possible")
	var old := chain(MapNodeData.NodeType.COMBAT,10)
	for node in old.nodes: node.target_enemy = MapGenerator.ENEMY_POOL[0]
	old.nodes[0].is_visited = true
	old.nodes[1].is_visited = true
	seed(318)
	var expected := randi()
	seed(318)
	MapGenerator.assign_varied_encounters(old)
	check(randi() == expected,"Redistribution does not consume gameplay RNG")
	check(old.nodes[0].target_enemy == MapGenerator.ENEMY_POOL[0] and old.nodes[1].target_enemy == MapGenerator.ENEMY_POOL[0],"Visited encounters remain intact")
	RunState.current_slot = 100
	ProgressionManager.load_progression(100)
	RunState.reset_run_state()
	old.encounter_distribution_version = 0
	RunState.current_map = old
	check(RunState.save_run_to_slot(100) == OK and RunState.load_run_from_slot(100),"Legacy map migrates on load")
	check(RunState.current_map.encounter_distribution_version == 2,"Migration version persists")
	var paths: Array = RunState.current_map.nodes.map(func(n): return n.target_enemy)
	check(RunState.save_run_to_slot(100) == OK and RunState.load_run_from_slot(100),"New distribution saves")
	check(RunState.current_map.nodes.map(func(n): return n.target_enemy) == paths,"Reload does not reroll encounters")
	RunState.reset_run_state()
	RunState.current_enemy_path = "res://resources/enemies/los_acolitos_divididos.tres"
	var combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(combat)
	for i in 10000:
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
		await get_tree().process_frame
	await frames(60)
	check(combat.player_visual.position.x == 124,"Clea moved right")
	var area: Control = combat.player_visual.passive_hover_area
	var name_label: Label = combat.player_visual._passive_name
	check(area.size.x >= 160 and area.get_global_rect().has_point(name_label.get_global_rect().get_center()),"Passive hit area includes icon and name")
	area.grab_focus()
	await frames(40)
	check(combat.active_tooltips.size() == 1,"Keyboard opens passive help")
	check(not combat.active_tooltips[0].get_global_rect().intersects(area.get_global_rect()),"Passive help does not cover its hit area")
	await capture("pasiva-area-ampliada")
	area.release_focus()
	combat._clear_tooltips()
	if not rendered:
		var motion := InputEventMouseMotion.new()
		motion.position = name_label.get_global_rect().get_center()
		motion.global_position = motion.position
		get_viewport().push_input(motion,true)
		await frames(6)
		check(combat.player_visual._passive_is_hovered and combat.active_tooltips.size() == 1,"Mouse over passive name opens help")
		motion = InputEventMouseMotion.new()
		motion.position = Vector2(10,10)
		motion.global_position = motion.position
		get_viewport().push_input(motion,true)
		await frames(6)
		check(combat.active_tooltips.is_empty(),"Mouse exit dismisses passive help")
	var source: EnemyVisual = combat.enemy
	check(not source.enemy_data.art_faces_right and not source.sprite.flip_h,"New enemy art faces Clea")
	var follower := load("res://scenes/enemies/enemy_visual.tscn").instantiate() as EnemyVisual
	follower.enemy_data = load("res://resources/enemies/el_cosechador.tres")
	combat.get_node("EnemyContainer").add_child(follower)
	combat.player_block = 5
	combat.player_current_health = 50
	combat._refresh_enemy_previews()
	check(follower.target_block == 0 and follower.target_health == 47,"Following enemy forecast includes every strike")
	combat.get_node("EnemyContainer").remove_child(follower)
	follower.queue_free()
	source.current_intention_index = source.enemy_data.intentions.size() - 1
	var multi: Dictionary = source.active_intention()
	check(multi.type == "ATTACK_MULTI" and multi.hits == 3 and multi.value == 4,"Tres campanadas")
	combat.player_block = 5
	combat.player_visual.update_block(5)
	source.set_damage_context(1,false,5,50)
	check(source.intent_value.text == "3 × 4" and source.get_intent_description(multi).contains("3 golpes de 4"),"Multi-strike intent displays both count and damage")
	await capture("acolitos-rafaga")
	await combat._execute_enemy_action(source,multi)
	check(combat.player_current_health == 43 and combat.player_block == 0,"Shield is consumed once per actual strike")
	combat.player_current_health = 50
	combat.player_visual.update_health(50)
	combat.player_block = 5
	combat.player_vulnerable_turns = 1
	source.strength = 3
	source.weak_turns = 1
	var hit := DamageRules.attack(4,3,true,1,true)
	await combat._execute_enemy_action(source,multi)
	check(combat.player_current_health == 50-(hit*3-5),"Multi-hit applies strength weak and vulnerable per hit")
	source.current_intention_index = 0
	source.enemy_data = load("res://resources/enemies/la_viuda_del_ladrillo.tres")
	source.strength = 0
	source.weak_turns = 0
	source.current_health = 50
	source.health_bar_ui.setup(50,source.enemy_data.max_health)
	combat.player_current_health = 50
	combat.player_block = 3
	combat.player_vulnerable_turns = 0
	var drain: Dictionary = source.enemy_data.intentions[3]
	await combat._execute_enemy_action(source,drain)
	check(source.current_health == 55 and combat.player_current_health == 45,"Drain heals only life actually lost")
	source.current_health = 50
	combat.player_current_health = 50
	combat.player_block = 8
	await combat._execute_enemy_action(source,drain)
	check(source.current_health == 50 and combat.player_current_health == 50,"Full shield denies drain healing")
	source.current_health = source.enemy_data.max_health-2
	combat.player_block = 0
	await combat._execute_enemy_action(source,drain)
	check(source.current_health == source.enemy_data.max_health,"Drain cannot exceed enemy maximum life")
	combat.queue_free()
	await frames()
	if rendered: await gallery()
	AudioManager.stop_all()
	for player in AudioManager._players: player.stream = null
	AudioManager._sounds.clear()
	AudioManager._sfx_variants.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1
	await frames(30)
	print("ENCOUNTER_VARIETY_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
func gallery() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 200
	add_child(layer)
	var background := ColorRect.new()
	background.color = RitualDesign.INK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(center)
	var panel := PanelContainer.new()
	panel.theme = RitualDesign.get_theme()
	center.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",20)
	panel.add_child(stack)
	stack.add_child(RitualDesign.label("Encuentros de Valdris",36,RitualDesign.IVORY,true))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",24)
	grid.add_theme_constant_override("v_separation",24)
	stack.add_child(grid)
	for path in MapGenerator.ENEMY_POOL+MapGenerator.ELITE_POOL:
		var data := load(path) as EnemyData
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = 270
		grid.add_child(column)
		var art := TextureRect.new()
		art.texture = data.art_texture
		art.flip_h = data.art_faces_right
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(270,240)
		column.add_child(art)
		column.add_child(RitualDesign.label(data.enemy_name,17,RitualDesign.GOLD))
		column.add_child(RitualDesign.label(data.combat_role,14,RitualDesign.MUTED))
	await frames(40)
	await capture("enemigos-con-identidad")
	layer.queue_free()
	await frames()
