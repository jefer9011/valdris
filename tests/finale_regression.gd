extends Node
var checks: int = 0
var failures: Array[String] = []
var combat: Node
var rendered: bool = false
var capture_dir: String = ""

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error("FINALE CHECK FAILED: " + message)

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		push_error("Guardados aislados obligatorios; usa tests/run_regressions.py")
		get_tree().quit(2)
		return
	rendered = "--capture" in OS.get_cmdline_user_args()
	capture_dir = OS.get_user_data_dir().path_join("captures")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-dir="): capture_dir = argument.trim_prefix("--capture-dir=")
	if rendered: DirAccess.make_dir_recursive_absolute(capture_dir)
	run.call_deferred()

func frames(count: int = 12) -> void:
	for i in count: await get_tree().process_frame

func capture(name: String) -> void:
	if not rendered: return
	await frames(50)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(name + ".png"))

func run() -> void:
	Engine.time_scale = 1.0 if rendered else 6.0
	seed(41)
	ProgressionManager.load_progression(0)
	ProgressionManager.reset_all_progression()
	RunState.current_slot = 0
	RunState.reset_run_state()
	# Context switches must stop persistent loops, one-shots and fading players.
	AudioManager.set_context("boss")
	AudioManager.sync_sanity(3,0.1)
	var mix = AudioManager.mix162
	var previous_index = AudioManager._player_index
	AudioManager.play(AudioManager.SFX_BOSS_INTRO)
	check(AudioManager._player_index == previous_index + 1, "boss intro dispatched")
	var played = AudioManager._players.filter(func(p): return p.playing and p.stream in AudioManager._sfx_variants.get("v162/grave", []))
	check(played.size() == 1, "boss intro uses a V162 take")
	for player in played:
		check(player.stream is AudioStreamWAV and player.stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, "boss intro is a one-shot")
	check(AudioManager.is_loop_active(AudioManager.MUSIC_BOSS), "boss music selected")
	check(mix.band == 3 and mix.air.playing and mix.rumble.playing, "V162 low sanity ambience active in boss")
	check(AudioManager._active_loops[AudioManager.MUSIC_BOSS].bus == mix.SCORE, "boss score uses the sanity bus")
	AudioManager.crossfade_loop(AudioManager.MUSIC_BOSS,AudioManager.MUSIC_COMBAT,120.0)
	AudioManager.set_context("menu")
	await frames()
	check(AudioManager._fading_players.is_empty() and AudioManager._crossfade_tweens.is_empty(), "crossfades cancelled on context exit")
	check(AudioManager._active_loops.size() == 1 and AudioManager.is_loop_active(AudioManager.MUSIC_MENU), "only menu track survives")
	for player in AudioManager._players: check(not player.playing, "boss one-shot stopped")
	AudioManager.sync_sanity(3,0.1)
	check(not AudioManager.is_loop_active(AudioManager.MUSIC_WHISPERS), "old low sanity cannot restart outside combat")
	check(mix.band == -1 and not mix.air.playing and not mix.rumble.playing, "menu releases both ambient layers")
	check(not mix.echo.tap1_active and is_zero_approx(AudioServer.get_bus_volume_db(mix.score_bus)), "menu restores neutral mix")
	AudioManager.set_context("verde_coro")
	AudioManager.sync_sanity(3,.14)
	check(AudioManager._active_loops.is_empty(), "no duplicate score behind the seven masks")
	check(mix.band == 3 and mix.rumble.playing, "seven masks follow sanity")
	AudioManager.set_context("menu")
	check(mix.band == -1 and not mix.air.playing, "leaving the seven masks clears ambience")
	# A real boss encounter, with visible targets and spatially separated feedback.
	RunState.current_map = MapGenerator.generate_map()
	for i in RunState.current_map.nodes.size():
		if RunState.current_map.nodes[i].type == MapNodeData.NodeType.BOSS: RunState.last_visited_node_idx = i
	RunState.current_enemy_path = "res://resources/enemies/la_congregacion.tres"
	combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	get_tree().root.add_child(combat)
	get_tree().current_scene = combat
	for i in range(10000):
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
		await get_tree().process_frame
	combat._spawn_minions()
	combat.sanity_manager.current_sanity = 10
	await frames()
	var targets: Array = [combat.enemy]
	targets.append_array(combat.active_minions)
	for target in targets:
		check(target.visible and target.fallback_portrait.visible, "enemy without art has a visible portrait")
		check(target.enemy_name_label.visible and target.enemy_name_label.modulate.a == 1.0, "enemy name stays readable in low sanity")
	for a in range(targets.size()):
		for b in range(a+1,targets.size()):
			check(not targets[a].get_global_rect().intersects(targets[b].get_global_rect()), "targets do not overlap")
	Engine.time_scale = 1.0
	var first := HitFeedback.spawn(combat.player_visual,7,3)
	var second := HitFeedback.spawn(combat.player_visual,4,9)
	await frames(2)
	check(first.get_child_count() == 2, "mixed hit grouped in two rows")
	check(first.get_child(0).text == "Bloqueado 7" and first.get_child(1).text == "Vida −3", "feedback says what was blocked and lost")
	check(not first.get_child(0).get_global_rect().intersects(first.get_child(1).get_global_rect()), "block and life rows are separate")
	check(first.lane != second.lane and not first.get_global_rect().intersects(second.get_global_rect()), "consecutive hits use separate lanes")
	await capture("boss-and-feedback")
	# Normal reward menus must stay readable and award base cards even after Locura.
	var reward_ui: CombatResultsUI = load("res://scenes/ui/combat_results_ui.tscn").instantiate()
	var layer := CanvasLayer.new()
	layer.layer = 200
	combat.add_child(layer)
	layer.add_child(reward_ui)
	var rewards: Array[CardData] = [CardPoolManager.get_card("golpe_consagrado"),CardPoolManager.get_card("escudo_de_la_fe"),CardPoolManager.get_card("plegaria_menor")]
	reward_ui.show_victory(rewards,10,3,20,"Todos los enemigos del encuentro han sido derrotados.")
	await frames()
	check(reward_ui.cards_container.get_child(0).card_data == rewards[0], "rewards retain base identity in low sanity")
	check(reward_ui.cards_container.get_child(0).current_threshold == 0, "finished combat does not corrupt reward cards")
	check(reward_ui.skip_btn.visible and not reward_ui.continue_btn.visible, "reward choice has clear optional skip")
	await capture("combat-victory")
	reward_ui._select_card(reward_ui.cards_container.get_child(0))
	check(reward_ui.selected_card == rewards[0] and not reward_ui.skip_btn.visible, "base selection locks the offer before automatic return")
	await reward_ui.continue_pressed
	layer.queue_free()
	await frames()
	Engine.time_scale = 1.0 if rendered else 6.0
	# Killing the boss alone must not finish while either minion is alive.
	combat.enemy.current_health = 0
	combat._check_victory_condition()
	check(combat.fsm.current_state != CombatStateMachine.State.VICTORY, "no victory while minions live")
	combat.fsm.change_state(CombatStateMachine.State.VICTORY)
	check(combat.fsm.current_state != CombatStateMachine.State.VICTORY, "FSM refuses premature victory")
	combat.enemy.current_health = 1
	combat.enemy.block = 0
	for minion in combat.active_minions:
		minion.current_health = 1
		minion.block = 0
	for card in combat.combat_ui.hand_container.get_children():
		combat.combat_ui.hand_container.remove_child(card)
		card.queue_free()
	combat._add_card_to_hand(CardPoolManager.get_card("ultima_plegaria"))
	# Complete via the actual automatic Locura action, not by forcing victory.
	await combat._play_random_card_free()
	for i in range(10000):
		if combat.results_ui.visible: break
		await get_tree().process_frame
	await frames()
	check(combat.fsm.current_state == CombatStateMachine.State.VICTORY, "victory only after all three deaths")
	check(combat.results_ui.title_label.text == "EXPEDICIÓN COMPLETADA", "final run gets a distinct title")
	check(combat.results_ui.message_label.text.contains("Impulso Ciego") and combat.results_ui.message_label.text.contains("Última Plegaria"), "final screen explains automatic winning card")
	check(combat.results_ui.message_label.text.contains("El Que Golpea") and combat.results_ui.message_label.text.contains("El Que Llora"), "final screen identifies all enemies defeated")
	check(not combat.results_ui.rewards_vbox.visible and combat.results_ui.continue_btn.visible and not combat.results_ui.skip_btn.visible, "final screen requires no unusable reward choice")
	check(not combat.sanity_rect.visible and not combat.murmur_container.visible, "results not distorted by low sanity")
	check(not AudioManager.is_loop_active(AudioManager.MUSIC_BOSS) and not AudioManager.is_loop_active(AudioManager.MUSIC_WHISPERS) and not AudioManager.is_loop_active(AudioManager.SFX_HEARTBEAT), "victory stops boss and low-sanity loops")
	check(RunState.completed and not SaveManager.has_run_save(0), "completed run is not resumable even before closing results")
	check(not RunState.load_run_from_slot(0), "loading completed marker does not resume from bottom")
	check(ProgressionManager.stats.get("runs_completed") == 1, "one completion recorded")
	await capture("run-victory")
	combat._on_victory_continue()
	for i in range(10000):
		var scene := get_tree().current_scene
		if scene and scene.scene_file_path == "res://scenes/ui/main_menu.tscn": break
		await get_tree().process_frame
	var menu := get_tree().current_scene
	menu._update_slot_labels()
	var slot_text: String = menu.slot_container.get_node("Slot0/SelectButton").text.to_upper()
	check(slot_text.contains("NUEVA EXPEDICIÓN") and slot_text.contains("PROGRESO"), "menu distinguishes permanent progress from active run")
	# La portada real sustituye la pista temporal del contexto por su viento.
	await get_tree().create_timer(1.45).timeout
	var wind:AudioStreamPlayer = menu.get_node("Portada").escena.sonido.aire
	check(AudioManager.current_context == "menu" and AudioManager._active_loops.is_empty() and AudioManager._fading_players.is_empty(), "menu releases every score and tail")
	check(wind.playing and is_equal_approx(wind.volume_linear,1.), "cover wind reaches its playback level")
	await capture("menu-after-run")
	menu.profile.button_pressed = false # Nueva expedición con reglas clásicas
	menu._on_slot_selected(0)
	for i in range(10000):
		var scene := get_tree().current_scene
		if scene and scene.scene_file_path == "res://scenes/map/map.tscn": break
		await get_tree().process_frame
	check(RunState.player_current_health == 50 and RunState.player_current_sanity == 100 and RunState.last_visited_node_idx == -1, "new run starts with clean health sanity and map")
	check(ProgressionManager.stats.get("runs_completed") == 1, "new run preserves previous victory")
	check(AudioManager.current_context == "map" and AudioManager.is_loop_active(AudioManager.MUSIC_MAP), "fresh expedition has map music")
	check(not AudioManager.is_loop_active(AudioManager.MUSIC_WHISPERS), "fresh run has no old madness ambience")
	get_tree().current_scene.queue_free()
	await frames()
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	AudioManager._sounds.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1.0
	await frames(30)
	print("FINALE_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
