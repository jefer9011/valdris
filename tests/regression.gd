extends Node
var failures: Array[String] = []
var checks: int = 0
var combat: Node

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error("CHECK FAILED: " + message)

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		push_error("Usa tests/run_regressions.py: las pruebas requieren guardados aislados.")
		get_tree().quit(2)
		return
	if "--verify-snapshot" in OS.get_cmdline_user_args():
		verify_restart.call_deferred()
	else:
		run.call_deferred()

func settle() -> void:
	for i in range(12): await get_tree().process_frame

func ready_turn() -> void:
	for i in range(10000):
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN and not combat._action_in_progress: return
		await get_tree().process_frame
	check(false, "turn reached within deadline")

func clear_hand() -> void:
	for c in combat.combat_ui.hand_container.get_children():
		combat.combat_ui.hand_container.remove_child(c)
		c.queue_free()

func card(id: String) -> CardData:
	return CardPoolManager.get_card(id)

func play(id: String, target: Node = null) -> void:
	var c = combat._add_card_to_hand(card(id))
	await combat.play_card(c, target)

func spawn_combat() -> void:
	combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(combat)
	await ready_turn()

func run() -> void:
	Engine.time_scale = 60.0
	seed(20261117)
	# Map property: all parents have a legal route at every sanity value.
	for map_seed in range(300):
		seed(map_seed)
		var map := MapGenerator.generate_map()
		for parent in map.nodes:
			if parent.column == 14: continue
			check(not parent.connections.is_empty(), "map outgoing edge")
			for sanity in [0,24,25,49,50,74,75,100]:
				var visible := false
				for index in parent.connections:
					var child: MapNodeData = map.nodes[index]
					if sanity >= child.sanity_requirement_min and sanity <= child.sanity_requirement_max: visible = true
				check(visible, "map route seed=%d sanity=%d" % [map_seed,sanity])
	# Existing trapped maps are repaired too.
	var old_map := MapGenerator.generate_map()
	for n in old_map.nodes:
		if n.column > 0: n.sanity_requirement_min = 75
	MapGenerator.ensure_open_routes(old_map)
	for parent in old_map.nodes:
		if parent.connections.is_empty(): continue
		check(parent.connections.any(func(i): return old_map.nodes[i].sanity_requirement_min == 0), "old map migrated")
	# Progression reload and slot isolation. Only test slots in the isolated user directory.
	ProgressionManager.load_progression(91)
	ProgressionManager.reset_all_progression()
	ProgressionManager.add_stat("total_block_gained", 100)
	check(ProgressionManager.pending_card_unlocks.has("guardia_de_zigurats"), "achievement pending")
	ProgressionManager.pending_card_unlocks.clear()
	ProgressionManager.load_progression(91)
	check(ProgressionManager.pending_card_unlocks.has("guardia_de_zigurats"), "pending survives reload")
	ProgressionManager.load_progression(92)
	ProgressionManager.reset_all_progression()
	check(ProgressionManager.pending_card_unlocks.is_empty(), "slot isolation")
	ProgressionManager.load_progression(91)
	ProgressionManager.finalize_run()
	check(ProgressionManager.is_card_unlocked("pilares_de_la_cordura"), "new access path")
	# Migrate old achievements with no persisted pending list.
	var legacy := ProgressionData.new()
	legacy.unlocked_achievements.append("AC_DESCENSO")
	SaveManager.save_progression(93, legacy)
	ProgressionManager.load_progression(93)
	check(ProgressionManager.pending_card_unlocks.has("tablilla_del_destino_ciego"), "legacy unlock migration")
	ProgressionManager.finalize_run()
	check(ProgressionManager.is_card_unlocked("tablilla_del_destino_ciego"), "legacy finalize")
	# Every locked base card has an achievement and every catalog ID exists.
	var access: Array = []
	for ids in ProgressionManager.ACHIEVEMENT_CARDS.values(): access.append_array(ids)
	for id in access: check(card(id) != null, "achievement valid ID: " + id)
	for c in CardPoolManager.all_cards.values():
		if c.sanity_tier == 0 and c.is_initially_locked: check(access.has(c.id), "locked card accessible: " + c.id)
	# Live scene integration.
	RunState.current_slot = 92
	RunState.reset_run_state()
	RunState.current_enemy_path = "res://resources/enemies/la_congregacion.tres"
	await spawn_combat()
	check(combat._get_live_hand_count() == 5, "all five initial draws delivered")
	clear_hand()
	combat.is_conviccion_active = false
	combat.energy = 10
	combat.player_strength = 0
	combat.enemy.block = 0
	var before: int = combat.enemy.current_health
	await play("golpe_consagrado", combat.enemy)
	check(before - combat.enemy.current_health == 10, "first attack deals 10")
	before = combat.enemy.current_health
	await play("golpe_consagrado", combat.enemy)
	check(before - combat.enemy.current_health == 6, "second attack deals 6")
	# Invalid targets must not spend energy, count plays or award stats.
	var invalid = combat._add_card_to_hand(card("golpe_consagrado"))
	var energy_before: int = combat.energy
	var played_before: int = combat.cards_played_this_turn
	await combat.play_card(invalid, null)
	check(combat.energy == energy_before and combat.cards_played_this_turn == played_before, "invalid play has no effects")
	clear_hand()
	# Transform live, preserving identity and recovering after sanity restoration.
	var transformed = combat._add_card_to_hand(card("golpe_consagrado"))
	combat.sanity_manager.current_sanity = 30
	check(transformed.card_data.id == "golpe_ciego", "live transformation")
	check(transformed.base_card_data.id == "golpe_consagrado", "base identity stable")
	combat.sanity_manager.current_sanity = 100
	check(transformed.card_data.id == "golpe_consagrado", "transformation reverses")
	clear_hand()
	# All authored chains select the correct version at all four thresholds.
	for base in CardPoolManager.all_cards.values():
		if base.sanity_tier != 0: continue
		if not (base.version_murmullos or base.version_rabia or base.version_locura): continue
		var visual = combat._add_card_to_hand(base)
		for pair in [[100,0],[60,1],[30,2],[10,3]]:
			visual.update_sanity_values(pair[0], pair[1])
			check(visual.card_data == base.get_version_for_sanity(pair[1]), "authored transformation: " + base.id)
			check(visual.base_card_data == base, "authored base identity: " + base.id)
	clear_hand()
	# Conditional block works with base block zero; check before self sanity restore.
	combat.energy = 20
	combat.sanity_manager.current_sanity = 40
	var block_before: int = combat.player_block
	await play("ritual_de_la_mascara")
	check(combat.player_block - block_before == 10, "conditional zero-base block")
	# Delayed energy and negative sanity power + loss reaction.
	await play("ofrenda_del_luciente")
	check(combat.delayed_effects.any(func(e): return e.type == "gain_energy"), "energy delayed")
	combat.active_powers.assign([{"data": card("fragmento_de_carcosa"), "duration": 3}, {"data": card("murmullos_del_trono"), "duration": 3}])
	combat.sanity_manager.current_sanity = 60
	var strength_before: int = combat.player_strength
	var sanity_before: int = combat.sanity_manager.current_sanity
	combat._apply_powers()
	check(combat.sanity_manager.current_sanity == sanity_before - 3, "negative sanity regen")
	check(combat.player_strength == strength_before + 1, "strength on real sanity loss")
	# Complete snapshot, with base card + blocked state + enemies + one-shot modifiers.
	clear_hand()
	combat._spawn_minions()
	combat.active_minions[0].current_health = 7
	combat.active_minions[0].weak_turns = 2
	combat.active_minions[0].stun_turns = 1
	combat.enemy.weak_turns = 3
	combat.is_conviccion_active = true
	combat.next_attack_discount = 1
	combat.next_attack_multiplier = 2
	combat.next_attack_ignores_block = true
	combat.temporary_strength = 1
	combat.sacrifices_played_this_turn = 2
	var blocked = combat._add_card_to_hand(card("golpe_consagrado"))
	blocked.is_madness_blocked = true
	combat.sanity_manager.current_sanity = 10
	combat.deck_manager.madness_card_blocked_this_turn = true
	combat.save_combat_state()
	var expected: Dictionary = RunState.combat_state.duplicate(true)
	# Reservar 92 para la verificación en el segundo proceso. La derrota
	# posterior debe borrar solo la copia jugable de la ranura 94.
	check(RunState.save_run_to_slot(92) == OK, "save restart fixture")
	check(RunState.save_run_to_slot(94) == OK, "save defeat fixture")
	combat.queue_free()
	await settle()
	RunState.combat_state = {}
	check(RunState.load_run_from_slot(94), "run reload from disk")
	await spawn_combat()
	check(combat.active_minions.size() == 2, "minions restored")
	check(combat.active_minions[0].current_health == 7 and combat.active_minions[0].weak_turns == 2 and combat.active_minions[0].stun_turns == 1, "minion status restored")
	check(combat.enemy.weak_turns == 3, "enemy weak restored")
	check(combat.is_conviccion_active, "conviction restored")
	check(not combat.delayed_effects.is_empty(), "delayed effect restored")
	check(combat.next_attack_multiplier == 2 and combat.next_attack_ignores_block and combat.next_attack_discount == 1, "attack modifiers restored")
	check(combat.sacrifices_played_this_turn == 2 and combat.temporary_strength == 1, "turn counters restored")
	var restored = combat.combat_ui.hand_container.get_child(0)
	check(restored.base_card_data.id == "golpe_consagrado" and restored.is_madness_blocked, "hand identity and madness restored")
	check(restored.card_data.id == "golpe_abismal", "transformed hand restored")
	combat.sanity_manager.current_sanity = 100
	check(restored.card_data.id == "golpe_consagrado", "restored transformation reversible")
	# Focused effect checks use neutral stats and a durable enemy.
	clear_hand()
	combat.active_powers.clear()
	combat.delayed_effects.clear()
	combat.next_attack_discount = 0
	combat.next_attack_multiplier = 1
	combat.next_attack_ignores_block = false
	combat.temporary_strength = 0
	combat.sacrifices_played_this_turn = 0
	combat.player_strength = 0
	combat.player_current_health = 1000
	combat.player_max_health = 1000
	combat.energy = 100
	combat.is_conviccion_active = false
	combat.enemy.enemy_data = combat.enemy.enemy_data.duplicate()
	combat.enemy.enemy_data.max_health = 10000
	combat.enemy.current_health = 10000
	combat.enemy.block = 0
	combat.enemy.vulnerable_turns = 0
	combat.enemy.weak_turns = 0
	for minion in combat.active_minions: minion.queue_free()
	combat.active_minions.clear()
	await settle()
	combat.sanity_manager.current_sanity = 40
	before = combat.enemy.current_health
	await play("cosecha_roja", combat.enemy)
	check(before - combat.enemy.current_health == 20, "low sanity attack bonus")
	combat.sanity_manager.current_sanity = 100
	combat.cards_played_this_turn = 0
	block_before = combat.player_block
	await play("mazo_de_karuun", combat.enemy)
	check(combat.player_block - block_before == 8, "first card block on attack")
	# Next attack modifiers are consumed once and apply to real damage / cost.
	await play("mascara_fracturada")
	combat.enemy.block = 100
	before = combat.enemy.current_health
	await play("sentencia_de_bronce", combat.enemy)
	check(before - combat.enemy.current_health == 12 and combat.enemy.block == 100, "ignore block once")
	check(not combat.next_attack_ignores_block, "ignore block consumed")
	combat.enemy.block = 0
	await play("cera_de_los_palidos")
	before = combat.enemy.current_health
	await play("sentencia_de_bronce", combat.enemy)
	check(before - combat.enemy.current_health == 24, "double next attack")
	check(combat.next_attack_multiplier == 1, "double attack consumed")
	await play("aliento_de_hali")
	check(combat.get_card_cost(card("sentencia_de_bronce")) == 1, "next attack discount")
	await play("sentencia_de_bronce", combat.enemy)
	check(combat.next_attack_discount == 0, "discount consumed")
	await play("tablilla_del_destino_ciego")
	check(combat.get_card_cost(card("caliz_de_los_palidos")) == 0, "sanity cards free while power active")
	# Sacrifice count scales the later block card.
	combat.sacrifices_played_this_turn = 2
	block_before = combat.player_block
	await play("ecos_de_giramecia")
	check(combat.player_block - block_before == 20, "block per sacrifice")
	# Random exhaustion moves one eligible base card into exhaust before drawing.
	clear_hand()
	combat._add_card_to_hand(card("caliz_de_los_palidos"))
	var exhausted_before: int = combat.deck_manager.exhaust_pile.size()
	await play("unguento_del_olvido")
	check(combat.deck_manager.exhaust_pile.size() == exhausted_before + 2, "exhaust random sanity and the exhausted skill")
	clear_hand()
	combat.cards_played_this_turn = 1
	combat.energy = 100
	# Starting one action synchronously prevents a second play and end turn.
	var one = combat._add_card_to_hand(card("golpe_consagrado"))
	var two = combat._add_card_to_hand(card("golpe_consagrado"))
	combat.sanity_manager.current_sanity = 100
	played_before = combat.cards_played_this_turn
	combat.play_card(one, combat.enemy)
	await combat.play_card(two, combat.enemy)
	await combat._on_end_turn_pressed()
	check(combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN, "end turn blocked during play")
	await ready_turn()
	check(combat.cards_played_this_turn == played_before + 1, "only one simultaneous action accepted")
	clear_hand()
	# Power hooks and delayed energy survive to the next actual turn.
	combat.active_powers.clear()
	combat.delayed_effects.clear()
	combat.player_strength = 0
	combat.temporary_strength = 0
	combat.sanity_manager.current_sanity = 100
	await play("tablilla_de_la_verdad_blanca")
	block_before = combat.player_block
	await play("mantra_del_sol")
	check(combat.player_block - block_before == 9, "block on sacred play")
	combat.active_powers.clear()
	await play("eclipse_de_valdris")
	await play("sello_de_karuun")
	await play("ofrenda_del_luciente")
	await play("carga_de_rabia", combat.enemy)
	check(combat.temporary_strength == 1, "temporary strength tracked")
	await combat._on_end_turn_pressed()
	await ready_turn()
	check(combat.temporary_strength == 0 and combat.player_strength == 1, "temporary strength expires and power grants strength")
	check(combat.energy == 4, "delayed energy applied on next turn")
	check(combat.player_block >= 5, "block per turn power")
	# Skip exactly one enemy action (stun), rather than spending its attack.
	combat.enemy.stun_turns = 1
	var hp_before: int = combat.player_current_health
	await combat._execute_enemy_action(combat.enemy, {"type":"ATTACK", "value":20})
	check(combat.player_current_health == hp_before and combat.enemy.stun_turns == 0, "stun prevents one action")
	# Kill rewards use actual enemy HP, and keep combat active with another enemy.
	combat._spawn_minions()
	combat.enemy.current_health = 1
	combat.enemy.block = 0
	combat.sanity_manager.current_sanity = 60
	await play("cosecha_del_atardecer", combat.enemy)
	check(combat.sanity_manager.current_sanity == 70, "sanity on kill")
	# Terminal states cannot be revived by a deferred start-turn completion.
	combat.player_current_health = 1
	combat.energy = 100
	await play("piel_del_olvido")
	check(combat.fsm.current_state == CombatStateMachine.State.DEFEAT, "sacrifice causes defeat")
	combat.fsm.change_state(CombatStateMachine.State.PLAYER_TURN)
	check(combat.fsm.current_state == CombatStateMachine.State.DEFEAT, "terminal FSM cannot revive")

	check(not SaveManager.has_run_save(94) and SaveManager.has_run_save(92), "defeat deletes only the lost run")
	check(RunState.run_metrics.get("outcome") == "defeat", "metrics finalized locally")
	RunState.finish_metrics("test_defeat")
	check(RunState.run_metrics.get("outcome") == "defeat", "final outcome cannot be overwritten")
	await settle()
	combat.queue_free()
	await settle()
	check(not DirAccess.get_files_at("user://metrics").is_empty(), "metrics JSON written")
	ProgressionManager.load_progression(95)
	ProgressionManager.reset_all_progression()
	ProgressionManager.add_stat("total_block_gained", 100)
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	AudioManager._sounds.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1.0
	for i in range(30): await get_tree().process_frame
	print("REGRESSION_RESULT ", JSON.stringify({"checks": checks, "failures": failures}))
	get_tree().quit(0 if failures.is_empty() else 1)

## Segundo proceso: no existen los objetos ni cachés de la sesión que guardó.
func verify_restart() -> void:
	Engine.time_scale = 60.0
	check(RunState.load_run_from_slot(92), "restart loads run")
	check(RunState.combat_state.get("version") == 2, "restart versioned snapshot")
	ProgressionManager.load_progression(95)
	check(ProgressionManager.pending_card_unlocks.has("guardia_de_zigurats"), "restart pending unlock")
	check(not ProgressionManager.session_achievements.is_empty(), "restart achievement summary")
	await spawn_combat()
	check(combat.active_minions.size() == 2, "restart minions")
	check(combat.is_conviccion_active, "restart conviction")
	check(combat.next_attack_multiplier == 2, "restart attack modifier")
	var restored = combat.combat_ui.hand_container.get_child(0)
	check(restored.base_card_data.id == "golpe_consagrado" and restored.is_madness_blocked, "restart card identity and blocked state")
	check(restored.card_data.id == "golpe_abismal", "restart effective transformation")
	combat.queue_free()
	await settle()
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	AudioManager._sounds.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1.0
	for i in range(30): await get_tree().process_frame
	print("RESTART_RESULT ", JSON.stringify({"checks": checks, "failures": failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
