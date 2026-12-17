extends Node
var checks := 0
var failures: Array[String] = []
var rendered := false
var capture_dir := ""
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error("CHECK FAILED: " + message)
func frames(count: int = 30) -> void:
	for i in count: await get_tree().process_frame
func capture(name: String) -> void:
	if not rendered: return
	await frames(8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(name+".png"))
func accept_notices(parent: Node) -> void:
	for button in parent.find_children("*","Button",true,false):
		if button.text == "ACEPTAR" and not button.disabled: button.pressed.emit()
func wait_event(event: EventUI) -> void:
	for i in 10000:
		accept_notices(event)
		if event._can_continue: return
		await get_tree().process_frame
	check(false,"Event settled")
func spawn_combat() -> Node:
	var combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(combat)
	for i in 10000:
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: return combat
		await get_tree().process_frame
	check(false,"Combat settled")
	return combat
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
	RunState.current_slot = 100
	ProgressionManager.load_progression(100)
	RunState.reset_run_state()
	RunState.player_current_sanity = 80
	# All authored rewards have tangible identities; event-only relics do not leak into random loot.
	var authored := 0
	for event in EventPoolManager.all_events:
		for option in event.options:
			check(not option.effects.has("strength"),"No invisible strength reward in " + event.id)
			if option.effects.has("add_relic"):
				var relic := load(str(option.effects.add_relic)) as RelicData
				check(relic != null,"Valid promised relic in " + event.id)
				if relic.event_only:
					authored += 1
					check(relic.icon != null and relic.effect.strength in [1,2],"Story relic has icon and balanced magnitude")
	check(authored == 11,"Eleven stat rewards converted")
	for i in 64:
		var relic := RelicPoolManager.get_random_relic()
		check(relic != null and not relic.event_only,"Random loot excludes story relics")
	var event := EventUI.new()
	add_child(event)
	var data := EventPoolManager.get_event_by_id("el_nino_amarillo")
	await event.show_event(data)
	await frames()
	await capture("augurio-obolo-opcion")
	for i in 25: event._on_option_selected(data.options[0])
	for i in 10000:
		if event.get_children().any(func(n): return n is RewardModal): break
		await get_tree().process_frame
	await frames(40)
	check(RelicManager.has_relic("obolo_del_nino") and RelicManager.active_relics.size() == 1,"First choice grants one relic")
	check(RunState.player_current_sanity == 55 and RunState.pending_strength_bonus == 0,"Cost once with no invisible stat")
	await capture("augurio-obolo-reliquia")
	await wait_event(event)
	event.queue_free()
	await frames()
	event = EventUI.new()
	add_child(event)
	await event.show_event(data)
	await frames()
	check(event.options_container.get_child(0).disabled,"Owned relic cannot charge the option again")
	event._on_option_selected(data.options[0])
	check(RunState.player_current_sanity == 55,"Direct repeated owned choice has no cost")
	event.queue_free()
	await frames()
	RunState.current_enemy_path = "res://resources/enemies/el_cosechador.tres"
	var combat = await spawn_combat()
	check(combat.player_strength == 1,"Relic applies at first combat start")
	check(combat.find_children("*","VBoxContainer",true,false).any(func(n): return n is RelicBar),"Relic is represented in combat inventory")
	await capture("augurio-obolo-combate")
	combat.save_combat_state()
	check(RunState.save_run_to_slot(100) == OK,"Relic and combat save")
	combat.queue_free()
	await frames()
	RelicManager.clear_relics()
	check(RunState.load_run_from_slot(100) and RelicManager.has_relic("obolo_del_nino"),"Relic survives save and load")
	combat = await spawn_combat()
	check(combat.player_strength == 1,"Loading combat does not apply start bonus twice")
	combat.queue_free()
	await frames()
	RunState.combat_state = {}
	RunState.is_in_combat = false
	combat = await spawn_combat()
	check(combat.player_strength == 1 and RelicManager.has_relic("obolo_del_nino"),"Relic remains effective in the next combat")
	combat.queue_free()
	await frames()
	# Existing add_relic events now really award their promised items.
	event = EventUI.new()
	add_child(event)
	event._apply_effects({"add_relic":"res://resources/relics/moneda_de_ur.tres"})
	for i in 10000:
		accept_notices(event)
		if RelicManager.has_relic("moneda_de_ur"): break
		await get_tree().process_frame
	await frames(80)
	accept_notices(event)
	await frames(80)
	check(RelicManager.has_relic("moneda_de_ur"),"Previously authored relic promise is fulfilled")
	event.queue_free()
	await frames()
	# An old pending stat packet becomes a real relic once, on load.
	RunState.combat_state = {}
	RunState.pending_strength_bonus = 4
	check(RunState.save_run_to_slot(100) == OK,"Legacy pending bonus saved")
	check(RunState.load_run_from_slot(100) and RunState.pending_strength_bonus == 0 and RelicManager.has_relic("vestigio_del_augurio"),"Legacy bonus materializes without double application")
	check(RunState.save_run_to_slot(100) == OK and RunState.load_run_from_slot(100),"Migrated save round trips")
	check(RelicManager.active_relics.filter(func(r): return r.id == "vestigio_del_augurio").size() == 1,"Migration does not duplicate relic")
	RunState.reset_run_state()
	check(RelicManager.active_relics.is_empty(),"Run relics do not become meta progression")
	AudioManager.stop_all()
	for player in AudioManager._players: player.stream = null
	AudioManager._sounds.clear()
	AudioManager._sfx_variants.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1
	await frames(30)
	print("EVENT_RELIC_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
