extends Node
var checks := 0
var failures: Array[String] = []
var capture_dir := ""
func check(ok: bool,message: String) -> void:
	checks += 1
	if not ok: failures.append(message);push_error("CHECK FAILED: "+message)
func frames(count: int = 12) -> void:
	for i in count: await get_tree().process_frame
func capture(name: String) -> void:
	if capture_dir.is_empty(): return
	await frames(16)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(name+".png"))
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"): get_tree().quit(2);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="): capture_dir = arg.trim_prefix("--capture-dir=")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	run.call_deferred()
func run() -> void:
	await check_camera_entry()
	Engine.time_scale = 20
	ProgressionManager.load_progression(98)
	RunState.reset_run_state();RunState.current_slot = 98
	RunState.player_current_health = 23
	RunState.player_current_sanity = 80
	RunState.current_deck.append(CardPoolManager.get_card("golpe_consagrado"))
	seed(83)
	RunState.current_map = MapGenerator.generate_map()
	var original_positions: Array[Vector2] = []
	for node in RunState.current_map.nodes: original_positions.append(node.position)
	var map = load("res://scenes/map/map.tscn").instantiate()
	add_child(map)
	while map._transitioning: await get_tree().process_frame
	await frames(20)
	check(map.shell != null and map.paths != null,"Ritual shell and atlas")
	check(not map.get_node("UILayer/TopRightUI").visible,"Legacy buttons hidden")
	check(map.scroll_container.position.x >= 372,"Atlas clear of status rail")
	check(map._health_bar.current_health == 23 and map._sanity_bar.current_sanity == 80,"HUD uses persistent values")
	check(not map._node_visuals.is_empty(),"Visible destinations")
	for i in RunState.current_map.nodes.size(): check(RunState.current_map.nodes[i].position == original_positions[i],"Render preserves saved coordinate %d" % i)
	var available: Array[Control] = []
	for visual in map._node_visuals:
		check(visual.button.size.x >= 100 and visual.button.size.y >= 100,"Stable generous target")
		check(visual.glyph.texture != null,"Vector icon loaded")
		if visual.node_data.is_available: available.append(visual)
	check(available.size() > 0,"Initial route choices")
	available[0].button.grab_focus()
	await frames()
	check(map._focused_node == available[0].node_data,"Keyboard reveals destination")
	check(not map.shell.enter_button.disabled,"Focused available destination can travel")
	check(map.shell.detail_title.text == MapRitualDesign.title(available[0].node_data.type),"Correct detail label")
	map._center_on_position();await frames()
	await capture("mapa-expedicion")
	map.shell.open_legend();await frames()
	check(map.shell.modal.visible and map.shell.close_button.has_focus(),"Legend opens with keyboard focus")
	var visited_before := RunState.last_visited_node_idx
	map._on_node_selected(available[0].node_data)
	check(RunState.last_visited_node_idx == visited_before,"Legend blocks map travel")
	await capture("mapa-simbolos")
	map.shell.close_modal();await frames()
	check(not map.shell.modal.visible,"Legend closes")
	var cancel := InputEventAction.new();cancel.action = "ui_cancel";cancel.pressed = true
	map._unhandled_key_input(cancel)
	check(map.shell.menu_open,"Escape opens map menu")
	map._unhandled_key_input(cancel)
	check(not map.shell.modal.visible,"Escape closes map menu")
	map.shell.open_menu();await frames()
	check(map.shell.menu_open and map.shell.modal.visible,"Map menu opens")
	await capture("mapa-menu")
	var modal_buttons = map.shell.modal_stack.find_children("*","BaseButton",true,false)
	for control in modal_buttons:
		check(map.shell.modal.is_ancestor_of(control.get_node(control.focus_next)),"Modal keyboard loop stays inside")
	map.shell.close_modal()
	for id in ["moneda_de_ur","esquirla_del_templo","hueso_veraz"]:
		RelicManager.add_relic(load("res://resources/relics/"+id+".tres"))
	await frames()
	check(map.shell.relic_stack.get_child_count() == 1 and map.shell.relic_stack.get_child(0) is GridContainer,"Relics replace empty message")
	var relic_button: Button = map.shell.relic_stack.get_child(0).get_child(0)
	relic_button.grab_focus();await frames()
	check(map.shell.detail_kicker.text == "RELIQUIA" and map.shell.enter_button.disabled,"Relic details are keyboard accessible")
	await capture("mapa-reliquias")
	map.shell.motion_changed.emit(false);map.shell.motion_enabled = false
	check(not map.paths.motion_enabled,"Ambient motion can be disabled")
	var unreachable: MapNodeData
	for node in RunState.current_map.nodes:
		if node.column > 2 and map._is_node_visible(node): unreachable = node;break
	map._on_node_selected(unreachable)
	check(RunState.last_visited_node_idx == visited_before,"Unreachable destination rejected")
	var rest: MapNodeData = available[0].node_data
	rest.type = MapNodeData.NodeType.REST
	map._inspect_node(rest)
	check(map.shell.detail_body.text.contains("+13"),"Rest preview shows actual healing")
	for i in 25: map._on_node_selected(rest)
	check(RunState.player_current_health == 23,"Entering refuge does not auto-heal")
	check(map._transitioning,"Travel locks input immediately")
	while map._transitioning: await get_tree().process_frame
	await frames()
	for i in 25: map._rest_ui.resolve("heal")
	map._rest_ui.close_refuge()
	while is_instance_valid(map._rest_ui): await get_tree().process_frame
	check(map._health_bar.current_health == 36,"Rest action heals exactly once")
	check(rest.is_visited and RunState.current_map.nodes[RunState.last_visited_node_idx]==rest,"Travel preserves current room")
	await frames()
	var next_focus:=get_viewport().gui_get_focus_owner()
	check(map._focused_node!=null and map._focused_node.is_available and not map._focused_node.is_visited,"Preselect reachable next room")
	check(next_focus!=null and next_focus.get_parent() in map._node_visuals and next_focus.get_parent().node_data==map._focused_node,"Controller focus matches destination")
	var current_visual: Control
	for visual in map._node_visuals:
		if visual.node_data == rest: current_visual = visual
	check(current_visual != null and current_visual.selected and current_visual.state_label.text == "AQUÍ","Current location has explicit mark")
	await capture("mapa-tras-refugio")
	# Visibility and redraw never consume the run RNG or mutate saved positions.
	seed(10);var expected := randf();seed(10)
	map.render_map()
	check(randf() == expected,"Rendering does not alter gameplay randomness")
	RunState.player_current_sanity = 15
	map.render_map();await frames()
	for visual in map._node_visuals: check(visual.is_visible_for_sanity(15),"Sanity route visibility")
	await capture("mapa-cordura-baja")
	RunState.player_current_sanity = 80
	map.render_map();await frames()
	for node in RunState.current_map.nodes:
		if node.type == MapNodeData.NodeType.BOSS:
			map._scroll_to_node(node,false);map._inspect_node(node);break
	await capture("mapa-umbral-final")
	map.queue_free();await frames()
	AudioManager.stop_all();RelicManager.clear_relics()
	for accept in [true, false]:
		await check_green_relic(accept)
	print("MAP_UI_RESULT "+JSON.stringify({"checks":checks,"failures":failures}))
	await AudioManager.prepare_shutdown()
	get_tree().quit(0 if failures.is_empty() else 1)

func check_green_relic(accept: bool) -> void:
	# Perfil de validación únicamente. Cerrar en el mismo mapa que resolvió la oferta.
	RunState.current_slot = 98
	RunState._clear_memory()
	RunState.iniciar_letania()
	RunState.run_metrics.green_seed = 8363
	RunState.current_map = preload("res://scripts/map/verde.gd").generate(8363)
	RunState.map_scroll_pos = 0
	RunState.last_combat_was_elite = true
	check(RunState.save_run_to_slot(98) == OK, "Save pending elite offer")
	var expected: Array = SaveManager.load_run(98).current_relics.duplicate()
	for reopen in [false, true]:
		var map = load("res://scenes/map/map.tscn").instantiate()
		add_child(map)
		await frames(30)
		var offer = map._relic_selection_ui
		if not reopen and is_instance_valid(offer):
			for panel in offer._relic_container.get_children():
				var text=panel.get_node_or_null("Inscripcion")
				check(text!=null and text.get_content_height()<=text.size.y,"Relic effect fits the inscription")
				if text:check(text.get_parsed_text().replace("  ","")==panel._relic_data.description,"Relic text preserved")
		if not reopen:
			check(is_instance_valid(offer) and offer.visible, "Open pending offer")
			if not is_instance_valid(offer) or offer._relics_offered.is_empty():
				check(false, "No relics available")
				map.queue_free()
				return
			if accept:
				expected.append(offer._relics_offered[0].id)
				offer._relic_container.get_child(0)._select_btn.pressed.emit()
			else:
				offer._skip_btn.pressed.emit()
			var disk = SaveManager.load_run(98)
			check(not disk.last_combat_was_elite and not disk.last_combat_was_boss, "Save decision before fade")
			check(disk.current_relics == expected, "Persist relics immediately")
			await frames(30)
		check(not is_instance_valid(offer) or not offer.visible, "No repeated relic offer")
		var focused = get_viewport().gui_get_focus_owner()
		check(map._node_visuals.any(func(v): return v.button == focused and v.node_data.is_available and not v.node_data.is_visited), "Focus available room")
		check(focused != null and map.scroll_container.get_global_rect().has_point(focused.get_global_rect().get_center()), "Focused destination on screen")
		map.queue_free()
		await frames()
		if not reopen:
			RunState._clear_memory()
			check(RunState.load_run_from_slot(98), "Reopen immediately after relic decision")
			check(RelicManager.active_relics.map(func(r): return r.id) == expected, "Restore exactly the chosen relics")

func check_camera_entry() -> void:
	# La entrada escalonada dibuja el mapa antes de trazar las rutas.
	var scroll := ScrollContainer.new()
	add_child(scroll)
	var content := Control.new()
	scroll.add_child(content)
	var camera := preload("res://scripts/map/camara_mapa.gd").new()
	camera.montar(scroll)
	content.add_child(camera)
	check(not camera.is_processing(), "Camera stays idle before map layout")
	await frames(2)
	check(camera.curva == null and camera.tiempo == 0., "Camera waits for the first step")
	var route := Curve2D.new()
	route.add_point(Vector2.ZERO)
	route.add_point(Vector2(300, 150))
	camera.paso(route, 100.)
	await frames(3)
	check(camera.is_processing() and camera.distancia > 0. and camera.scale.x > 1., "Camera follows the first step")
	camera.restablecer()
	await frames(2)
	check(not camera.is_processing() and camera.curva == null and camera.scale == Vector2.ONE and camera.position == Vector2.ZERO, "Camera reset cancels tracking")
	scroll.queue_free()
	await frames(1)
