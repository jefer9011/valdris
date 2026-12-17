extends Node
var checks := 0
var failures: Array[String] = []
var capture_dir := ""
func check(ok: bool,message: String) -> void:
	checks += 1
	if not ok: failures.append(message);push_error("CHECK FAILED: "+message)
func frames(n: int = 15) -> void:
	for i in n: await get_tree().process_frame
func capture(name: String) -> void:
	if capture_dir.is_empty(): return
	await frames(10);await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(name+".png"))
func pending() -> void:
	RunState.current_map = MapData.new()
	var node := MapNodeData.new();node.type = MapNodeData.NodeType.REST;node.is_visited = true
	node.position = Vector2(960,300)
	RunState.current_map.nodes.append(node)
	RunState.last_visited_node_idx = 0;RunState.pending_rest_node_idx = 0;RunState.is_in_combat = false
func fill_deck() -> void:
	RunState.current_deck.clear()
	for i in 6: RunState.current_deck.append(CardPoolManager.get_card("golpe_consagrado"))
	RunState.current_deck.append(load("res://resources/cards/marca_de_carcosa.tres"))
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"): get_tree().quit(2);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="): capture_dir = arg.trim_prefix("--capture-dir=")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	run.call_deferred()
func run() -> void:
	Engine.time_scale = 25
	ProgressionManager.load_progression(98);RunState.current_slot = 98;RunState.reset_run_state()
	check(RunData.new().pending_rest_node_idx == -1,"Legacy saves have no pending visit")
	pending();fill_deck()
	RunState.player_max_health = 50;RunState.player_current_health = 23
	RunState.player_current_sanity = 80
	check(RestRules.healing() == 13,"Quarter maximum life rounds up")
	check(RestRules.resolve("heal").ok and RunState.player_current_health == 36,"Partial heal resolves")
	for i in 25: check(not RestRules.resolve("heal").ok,"No repeat healing")
	check(RunState.player_current_health == 36,"Repeated action has no effect")
	pending();RunState.player_max_health = 55;RunState.player_current_health = 54
	check(RestRules.healing() == 1,"Healing caps at missing life")
	RunState.player_current_health = 1;check(RestRules.healing() == 14,"Rest does not fully heal")
	pending();RunState.player_current_sanity = 98
	check(RestRules.composure() == 2,"Composure caps at maximum")
	check(RestRules.resolve("sanity").ok and RunState.player_current_sanity == 100,"Mental rest resolves")
	check(RunState.player_current_health == 1,"Mental rest does not also heal")
	pending();fill_deck()
	var curse: CardData = RunState.current_deck[6]
	check(not RestRules.removable(curse),"Curses are excluded")
	check(not RestRules.resolve("remove",curse).ok and RestRules.has_pending_visit(),"Invalid removal leaves choice available")
	var card: CardData = RunState.current_deck[0]
	check(RestRules.resolve("remove",card).ok and RunState.current_deck.size() == 6,"Remove exactly one duplicate copy")
	check(RunState.current_deck.count(card) == 5,"Other copies preserved")
	RunState.current_deck.resize(5);check(RestRules.eligible_cards().is_empty(),"Minimum deck size protected")
	# Pending visits survive restart; completed actions remain completed after reload.
	pending();fill_deck();RunState.player_max_health = 50;RunState.player_current_health = 23
	RunState.player_current_sanity = 30
	check(RunState.save_run_to_slot(98) == OK,"Save pending rest")
	RunState.pending_rest_node_idx = -1
	check(RunState.load_run_from_slot(98) and RestRules.has_pending_visit(),"Resume pending rest")
	AudioManager.set_context("map")
	var map_music: AudioStreamPlayer = AudioManager._active_loops[AudioManager.MUSIC_MAP]
	var map_music_id := map_music.get_instance_id()
	var map = load("res://scenes/map/map.tscn").instantiate();add_child(map)
	while map._transitioning: await get_tree().process_frame
	await frames()
	check(is_instance_valid(map._rest_ui),"Map reopens pending refuge")
	var ui: RefugeUI = map._rest_ui
	check(not ui.has_node("RefugeFire"),"No legacy fire source")
	check(map_music.stream is AudioStreamWAV and map_music.stream.loop_end>0 and map_music.stream.loop_begin==AudioManager.LOOP_162["v162/mapa"],"V162 map loop")
	check(AudioManager.current_context == "map" and AudioManager._active_loops[AudioManager.MUSIC_MAP].get_instance_id() == map_music_id,"Refuge preserves running map music")
	check(not AudioManager.is_loop_active(AudioManager.MUSIC_REST),"No replacement rest track")
	check(ui.hearth.sanity == 30,"Sanity changes environment")
	await capture("refugio-opciones")
	ui.show_cards();await frames();await capture("refugio-mazo")
	ui._confirm_card(RunState.current_deck[0]);await frames()
	check(ui.confirm_button != null,"Removal needs explicit confirmation")
	ui.show_choices();check(RestRules.has_pending_visit(),"Browsing and canceling preserve action")
	for i in 25: ui.resolve("sanity")
	check(RunState.player_current_sanity == 45 and RunState.player_current_health == 23,"UI burst grants one chosen benefit")
	check(RunState.pending_rest_node_idx == -1,"Completed rest clears pending state")
	check(RunState.load_run_from_slot(98) and RunState.player_current_sanity == 45 and RunState.pending_rest_node_idx == -1,"Chosen result persisted without replay")
	await capture("refugio-resultado")
	AudioManager._last_play_ms.erase("refuge_departure")
	for i in 25: ui.close_refuge()
	check(AudioManager._last_play_ms.has("refuge_departure"),"Leaving plays folio cue")
	var departure_players := 0
	for player in AudioManager._players:
		if player.playing and player.stream is AudioStreamWAV and player.stream.resource_path.begins_with("res://audio/v162/papel"): departure_players += 1
	check(departure_players == 1,"Departure cue plays once on repeated exit")
	while is_instance_valid(ui): await get_tree().process_frame
	check(AudioManager.current_context == "map" and AudioManager._active_loops[AudioManager.MUSIC_MAP].get_instance_id() == map_music_id,"Map music survives refuge exit without restarting")
	check(map.get_node_or_null("UILayer/Refuge") == null,"Fire player leaves with refuge")
	map.queue_free();await frames()
	pending();RunState.is_in_combat = true
	check(not RestRules.resolve("heal").ok,"Combat cannot claim refuge action")
	RunState.is_in_combat = false
	var interrupted := RefugeUI.new();add_child(interrupted);await frames()
	var fire_reference: WeakRef = weakref(interrupted)
	check(not interrupted.has_node("RefugeFire"),"Reopen keeps V162")
	var save_exits := {"count":0}
	interrupted.save_exit_requested.connect(func(): save_exits.count += 1)
	AudioManager._last_play_ms.erase("refuge_departure")
	for i in 25: interrupted._request_save_exit()
	check(save_exits.count == 1 and AudioManager._last_play_ms.has("refuge_departure"),"Save and exit plays departure once")
	interrupted.queue_free();await frames()
	check(fire_reference.get_ref() == null and AudioManager.current_context == "map","Forced exit frees fire and rest music")
	check(RestRules.has_pending_visit(),"Interrupted visit remains available")
	check(RestRules.resolve("leave").ok and not RestRules.has_pending_visit(),"Leaving without benefit consumes visit")
	AudioManager.stop_all()
	for player in AudioManager._players: player.stream = null
	AudioManager._sounds.clear();AudioManager._sfx_variants.clear();AudioManager._external_cache.clear()
	Engine.time_scale = 1;await frames(30)
	print("REFUGE_RESULT "+JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
