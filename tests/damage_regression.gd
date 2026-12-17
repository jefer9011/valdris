extends Node
var failures: Array[String] = []
var checks: int = 0
var combat: Node

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error("DAMAGE CHECK FAILED: " + message)

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		push_error("Usa tests/run_regressions.py: guardados aislados obligatorios.")
		get_tree().quit(2)
		return
	run.call_deferred()

func ready_turn() -> void:
	for i in range(10000):
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN and not combat._action_in_progress: return
		await get_tree().process_frame
	check(false, "turn timeout")

func new_card(id: String) -> CardVisual:
	var visual: CardVisual = combat._add_card_to_hand(CardPoolManager.get_card(id))
	combat._update_hand_playability()
	return visual

func run() -> void:
	Engine.time_scale = 60.0
	seed(17)
	ProgressionManager.load_progression(96)
	RunState.current_slot = 96
	RunState.reset_run_state()
	RunState.current_enemy_path = "res://resources/enemies/la_congregacion.tres"
	combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(combat)
	await ready_turn()
	for visual in combat.combat_ui.hand_container.get_children():
		combat.combat_ui.hand_container.remove_child(visual)
		visual.queue_free()
	combat.player_max_health = 1000
	combat.player_current_health = 1000
	combat.player_strength = 0
	combat.player_weak_turns = 0
	combat.is_conviccion_active = false
	combat.energy = 100
	combat.enemy.current_health = 1000
	combat.enemy.block = 0
	combat.enemy.vulnerable_turns = 0
	# Regression: block gained during an action survives advance_turn and stays in sync.
	combat.enemy.set_block(14)
	combat.enemy.advance_turn()
	check(combat.enemy.block == 14, "enemy block survives its action")
	check(combat.enemy.health_bar_ui.current_block == 14, "block label matches stored block")
	var first := new_card("golpe_consagrado")
	check(first.get_effect_description().contains("Daño: 10"), "first card preview includes first-play bonus")
	var before: int = combat.enemy.current_health
	await combat.play_card(first, combat.enemy)
	check(combat.enemy.current_health == before and combat.enemy.block == 4, "shield absorbs first 10 damage")
	check(combat.enemy.health_bar_ui.current_block == 4, "remaining shield shown accurately")
	combat.enemy.start_turn()
	check(combat.enemy.block == 0 and combat.enemy.health_bar_ui.current_block == 0, "shield expires and display clears at next enemy start")
	# Non-bosses never get an implicit phase multiplier.
	combat.enemy.enemy_data = load("res://resources/enemies/el_cosechador.tres")
	combat.enemy.current_health = 10
	check(combat.get_enemy_damage_multiplier(combat.enemy) == 1.0, "normal enemy below half health has no hidden enrage")
	# Every attack type uses identical preview and resolution with weakness, strength,
	# vulnerability and a boss phase, including attacks that explicitly ignore block.
	combat.enemy.enemy_data = load("res://resources/enemies/la_congregacion.tres")
	combat.enemy.current_health = 50
	combat.enemy.strength = 2
	combat.enemy.weak_turns = 1
	combat.player_vulnerable_turns = 1
	combat.player_block = 7
	combat.player_current_health = 1000
	combat._sync_boss_phase(false)
	combat.enemy.current_intention_index = 1
	combat._refresh_enemy_previews()
	check(combat.get_enemy_damage_multiplier(combat.enemy) == 1.5, "boss phase enabled explicitly")
	check(combat.enemy.intent_value.text == "27", "intent includes phase, strength, weak and vulnerability")
	var intent: Dictionary = combat.enemy.enemy_data.get_intention(1)
	await combat._execute_enemy_action(combat.enemy, intent, 1.5)
	check(combat.player_current_health == 980 and combat.player_block == 0, "27 damage splits into 7 block and 20 life")
	combat.enemy.current_intention_index = 4
	combat.player_block = 7
	combat.player_current_health = 1000
	combat._refresh_enemy_previews()
	intent = combat.enemy.enemy_data.get_intention(4)
	var predicted: int = combat.enemy.get_intent_value(intent)
	check(predicted == 33 and combat.enemy.intent_icon.text == "↯", "ignore-block intent visibly identified and calculated")
	check(combat.enemy.get_intent_description(intent).contains("IGNORA BLOQUEO"), "ignore-block tooltip explicit")
	await combat._execute_enemy_action(combat.enemy, intent, 1.5)
	check(combat.player_current_health == 1000 - predicted and combat.player_block == 7, "explicit bypass preserves shield and matches number")
	# Clea card preview uses exactly the same calculation and target block as its hit.
	combat.enemy.current_health = 1000
	combat.enemy.block = 6
	combat.enemy.vulnerable_turns = 1
	combat.enemy.weak_turns = 0
	combat.player_strength = 2
	combat.player_weak_turns = 1
	combat.player_vulnerable_turns = 0
	combat.cards_played_this_turn = 0
	combat.next_attack_multiplier = 2
	combat.next_attack_ignores_block = false
	RelicManager.add_relic(load("res://resources/relics/idolo_sangrante.tres"))
	var attack := new_card("golpe_consagrado")
	combat._preview_card = attack
	combat._on_damage_preview_target_changed(combat.enemy)
	check(attack.get_effect_description().contains("Daño: 30 · 24 a vida / 6 bloqueado"), "target preview includes every attack modifier and shield")
	check(attack.description_label.get_parsed_text().contains("30 DAÑO"), "rendered label matches computed preview")
	before = combat.enemy.current_health
	await combat.play_card(attack, combat.enemy)
	check(before - combat.enemy.current_health == 24 and combat.enemy.block == 0, "actual Clea hit equals targeted forecast")
	RelicManager.clear_relics()
	combat._preview_card = null
	# Mechanical text must not globally replace unrelated figures.
	combat.player_strength = 10
	combat.player_weak_turns = 0
	combat.cards_played_this_turn = 0
	var text_card := new_card("golpe_consagrado")
	check(text_card.get_effect_description().contains("Daño: 20"), "strength plus first-card displayed")
	check(text_card.get_effect_description().contains("Haz 6 de daño. Si es la primera carta jugada este turno, haz 10."), "base rules retained without replacing digits inside other numbers")
	# Block, health and vulnerability share the same arithmetic in every combination.
	for n in range(250):
		var damage := randi_range(0, 60)
		var block := randi_range(0, 45)
		var hp := randi_range(1, 100)
		for bypass in [false, true]:
			var result := DamageRules.hit(damage, block, hp, bypass)
			check(result.blocked + result.block == block, "block conservation")
			check(result.lost + result.health == hp, "health conservation")
			check(result.blocked == 0 if bypass else result.blocked == min(block, damage), "block only bypassed explicitly")
			check(result.lost == min(hp, max(0, damage - result.blocked)), "only unblocked damage reaches health")
	# Single-turn weakness must affect the next player turn, not vanish before playing.
	combat.player_weak_turns = 1
	combat.sanity_manager.current_sanity = 100
	await combat._start_player_turn_logic()
	check(combat.player_weak_turns == 1, "one-turn weak survives start of player turn")
	# Forecast the ordered boss/minion sequence, including a vulnerability applied first.
	combat.enemy.enemy_data = EnemyData.new()
	combat.enemy.enemy_data.enemy_name = "Forecast test"
	combat.enemy.enemy_data.intentions.assign([{"name":"Debuff", "type":"DEBUFF", "value":2, "description":"", "murmur":""}])
	combat.enemy.current_intention_index = 0
	combat.enemy.current_health = 50
	combat.enemy.strength = 0
	combat.enemy.weak_turns = 0
	combat._spawn_minions()
	for minion in combat.active_minions:
		minion.enemy_data = minion.enemy_data.duplicate()
		minion.enemy_data.intentions.assign([{"name":"Attack", "type":"ATTACK", "value":7, "description":"", "murmur":""}])
	combat.player_current_health = 1000
	combat.player_block = 7
	combat.player_vulnerable_turns = 0
	combat._refresh_enemy_previews()
	check(combat.active_minions[0].intent_value.text == "10" and combat.active_minions[1].intent_value.text == "10", "ordered previews forecast earlier enemy debuffs")
	await combat._execute_enemy_turn_logic()
	check(combat.player_current_health == 987 and combat.player_block == 0, "enemy sequence matches 20 total damage minus 7 shield")
	check(combat.player_vulnerable_turns == 2, "new vulnerability is not consumed on application turn")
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
	print("DAMAGE_RESULT ", JSON.stringify({"checks":checks, "failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
