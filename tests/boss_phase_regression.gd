extends Node
var checks := 0
var failures: Array[String] = []
var output := ""
func check(ok: bool,message: String) -> void:
	checks += 1
	if not ok: failures.append(message);push_error("CHECK FAILED: "+message)
func frames(n: int = 12) -> void:
	for i in n: await get_tree().process_frame
func capture(name: String) -> void:
	if output.is_empty(): return
	await frames(6);await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(output.path_join(name+".png"))
func spawn() -> Node:
	var combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(combat)
	for i in 10000:
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
		await get_tree().process_frame
	await frames()
	return combat
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):get_tree().quit(2);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="): output = arg.trim_prefix("--capture-dir=")
	if not output.is_empty(): DirAccess.make_dir_recursive_absolute(output)
	run.call_deferred()
func run() -> void:
	Engine.time_scale = 40
	ProgressionManager.load_progression(98);RunState.current_slot = 98;RunState.reset_run_state()
	RunState.current_enemy_path = "res://resources/enemies/la_congregacion.tres"
	var combat = await spawn()
	check(combat.enemy.current_health == 150,"Fresh boss has 150 health")
	check(not combat.enemy.phase_two_active and combat.enemy.phase_label.text.contains("FASE I"),"First phase is explicit")
	check(AudioManager.current_context == "boss_intro" and AudioManager.is_loop_active(AudioManager.MUSIC_MENU),"First phase uses intro song")
	check(not AudioManager.is_loop_active(AudioManager.MUSIC_BOSS),"Second phase track reserved")
	await capture("jefe-fase-uno")
	combat.enemy.current_health = 76;combat.enemy.health_bar_ui.update_health(76)
	combat._sync_boss_phase()
	check(not combat.enemy.phase_two_active,"Above half health stays in phase one")
	var at_impact := {"seen":false,"visible":false,"audible":false,"player_turn":false}
	combat.enemy.health_changed.connect(func(hp: int,_max: int):
		if hp != 75: return
		at_impact.seen = combat.enemy.phase_two_active
		var banner := combat.get_node_or_null("UILayer/BossPhaseBanner")
		at_impact.visible = banner != null and banner.modulate.a == 1.0
		var music: AudioStreamPlayer = AudioManager._active_loops.get(AudioManager.MUSIC_BOSS)
		at_impact.audible = music != null and music.playing and music.volume_db >= -20
		at_impact.player_turn = combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN and combat._action_in_progress
	)
	var strike := CardData.new();strike.id = "phase_boundary_test";strike.card_name = "Prueba de umbral";strike.card_type = CardData.CardType.ATTACK;strike.targeting_mode = CardData.TargetingMode.SINGLE_ENEMY;strike.damage = 1;strike.energy_cost = 0
	var card: CardVisual = combat._add_card_to_hand(strike)
	var original_turn: int = combat.turn_count
	await combat.play_card(card,combat.enemy)
	check(at_impact.seen and at_impact.player_turn,"Phase activates inside the player card impact")
	check(at_impact.visible,"Announcement is fully visible at impact without waiting for a fade or enemy turn")
	check(at_impact.audible,"Second phase music is audible at impact without waiting for a fade or enemy turn")
	check(combat.turn_count == original_turn,"Transition does not advance a turn")
	check(combat.enemy.current_health == 75 and combat.enemy.phase_two_active,"Crossing 75 triggers phase two")
	check(combat.enemy.current_intention_index == 0 and combat.enemy.active_intention().type == "SUMMON_AND_BLOCK","Transition announces defensive opening")
	check(combat.enemy.active_intention().value == 16,"Second phase opens with 16 shield")
	check(AudioManager.current_context == "boss" and AudioManager.is_loop_active(AudioManager.MUSIC_BOSS),"Threshold switches to boss track")
	check(combat.enemy.phase_label.text.contains("FASE II"),"Phase two marker persists")
	check(combat.get_node("UILayer").get_child_count() > 0,"Phase transition has presentation")
	var banners := 0
	for child in combat.get_node("UILayer").get_children():
		if child.name == "BossPhaseBanner": banners += 1
	check(banners == 1,"Single transition banner")
	for i in 10: combat._sync_boss_phase()
	var events: Array = RunState.run_metrics.events.filter(func(e): return e.kind == "boss_phase_two")
	check(events.size() == 1,"Repeated checks do not repeat transition")
	if not output.is_empty():
		combat.get_node("UILayer/BossPhaseBanner").modulate.a = 1;Engine.time_scale = 0
		await capture("jefe-cambio-fase")
		Engine.time_scale = 40
	await combat._execute_enemy_action(combat.enemy,combat.enemy.active_intention(),1.5)
	check(combat.enemy.block == 16 and combat.active_minions.size() == 2,"Announced action grants shield and summons")
	check(combat.get_enemy_damage_multiplier(combat.active_minions[0]) == 1.3,"Minions gain second phase multiplier")
	combat.player_current_health = 50;combat.player_block = 13;combat.player_vulnerable_turns = 0
	combat.enemy.current_intention_index = 2
	combat._refresh_enemy_previews()
	check(combat.enemy.intent_value.get_theme_color("font_color") == CombatPalette.DAMAGE,"Attack intention has damage color")
	check(combat.enemy.intent_value.text == "2 × 10","Phase two multi-strike is accurately announced")
	check(combat.enemy.get_intent_description(combat.enemy.active_intention()).contains("2 golpes de 10"),"Multi-hit help includes computed damage")
	await capture("jefe-fase-dos")
	await combat._execute_enemy_action(combat.enemy,combat.enemy.active_intention(),combat.get_enemy_damage_multiplier(combat.enemy))
	check(combat.player_current_health == 43 and combat.player_block == 0,"20 damage splits into 13 shield and 7 life")
	combat.enemy.heal(1000)
	check(combat.enemy.phase_two_active and combat.get_enemy_damage_multiplier(combat.enemy) == 1.5,"Phase does not revert after healing")
	combat.save_combat_state()
	check(RunState.combat_state.enemy.phase_two and RunState.combat_state.enemy.max_hp == 150,"Snapshot stores phase and maximum")
	check(RunState.save_run_to_slot(98) == OK,"Save phase two")
	combat.queue_free();await frames()
	check(RunState.load_run_from_slot(98),"Reload saved boss encounter")
	combat = await spawn()
	check(combat.enemy.phase_two_active and combat.enemy.current_intention_index == 2,"Restored phase and cycle do not reset")
	check(AudioManager.current_context == "boss" and not AudioManager.is_loop_active(AudioManager.MUSIC_MENU),"Restored phase starts correct music directly")
	check(combat.enemy.current_health == 150 and combat.enemy.health_bar_ui.max_health == 150,"Healed phase two retains saved maximum")
	check(RunState.run_metrics.events.filter(func(e): return e.kind == "boss_phase_two").size() == 1,"Reload does not replay transition")
	# Legacy boss snapshots keep their previous maximum and infer phase without extra effects.
	var legacy: Dictionary = combat.enemy.capture_state()
	legacy.erase("max_hp");legacy.erase("phase_two");legacy.hp = 60
	combat.enemy.restore_state(legacy);combat._sync_boss_phase(false)
	check(combat.enemy.enemy_data.max_health == 125 and combat.enemy.health_bar_ui.max_health == 125,"Legacy maximum remains 125")
	check(combat.enemy.phase_two_active,"Legacy low health infers second phase")
	combat.queue_free();await frames()
	AudioManager.stop_all()
	for player in AudioManager._players: player.stream = null
	AudioManager._sounds.clear();AudioManager._sfx_variants.clear();AudioManager._external_cache.clear()
	Engine.time_scale = 1;await frames(30)
	print("BOSS_PHASE_RESULT "+JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
