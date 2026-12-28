extends Node
var checks := 0
var failures: Array[String] = []
var capture_dir := ""
func check(ok: bool,message: String) -> void:
	checks += 1
	if not ok: failures.append(message);push_error("CHECK FAILED: "+message)
func frames(n: int = 16) -> void:
	for i in n: await get_tree().process_frame
func capture(name: String) -> void:
	if capture_dir.is_empty(): return
	await frames();await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(name+".png"))
func spawn(id: String, reset: bool = true) -> Node:
	if reset:
		RunState.reset_run_state()
		RunState.current_enemy_path = "res://resources/enemies/"+id+".tres"
	var combat = load("res://scenes/combat/combat_prototype.tscn").instantiate();add_child(combat)
	for i in 10000:
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
		await get_tree().process_frame
	await frames()
	return combat
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"): get_tree().quit(2);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="): capture_dir = arg.trim_prefix("--capture-dir=")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	run.call_deferred()
func run() -> void:
	Engine.time_scale = 35
	ProgressionManager.load_progression(101);RunState.current_slot = 101
	var combat = await spawn("cortejo_del_ultimo_coro")
	check(combat.active_minions.size() == 2 and combat.encounter_names.size() == 3,"Trio starts with all three enemies")
	var fallen: EnemyVisual = combat.active_minions[0]
	var guard: EnemyVisual = combat.active_minions[1]
	check(fallen.enemy_data.second_wind == 1 and guard.enemy_data.combat_role == "Custodio","Composition has distinct tactical roles")
	await capture("valdris-cortejo-tres-enemigos")
	await combat._execute_enemy_turn_logic()
	check(combat.enemy.block == 6 and fallen.block == 6 and guard.block == 6,"Guardian acts last so its shield protects the group during the next player turn")
	check(combat.player_current_health == 38,"Trio opens with twelve announced physical damage, not three full-strength solo attacks")
	for member in combat._encounter_targets(): member.set_block(0);member.current_intention_index = 0

	combat._action_in_progress = true
	var kills_before: int = int(ProgressionManager.stats.get("enemies_killed",0))
	var lost := fallen.take_damage(999,true,false)
	check(lost == 29 and fallen.current_health == 1 and fallen.is_downed,"Lethal damage leaves one explicit remate point")
	check(fallen.returns_used == 1 and fallen.active_intention().type == "REVIVE_SELF","Return is consumed and announced")
	check(fallen.intent_icon.text == "REVIVIR" and fallen.mechanic_label.text.contains("REMATAR"),"Downed state is legible")
	check(int(ProgressionManager.stats.get("enemies_killed",0)) == kills_before,"Falling does not award a kill")
	check(not combat._check_all_enemies_dead(),"A downed enemy prevents victory")
	await capture("valdris-enemigo-rematable")
	combat.enemy.current_intention_index = 1
	await combat._execute_enemy_action(combat.enemy,combat.enemy.active_intention())
	check(not fallen.is_downed and fallen.current_health == 11,"Oficiante raises an unfinished fallen ally")
	check(fallen.returns_used == 1,"Ally revival cannot reset the return budget")
	fallen.take_damage(999,true,false)
	check(fallen.current_health == 0 and not fallen.is_downed,"A spent return cannot loop")
	check(int(ProgressionManager.stats.get("enemies_killed",0)) == kills_before+1,"Only definitive death awards a kill")
	combat._action_in_progress = false
	await frames(45)
	check(not is_instance_valid(fallen),"Finished corpse is removed")
	combat.enemy.current_health = 20
	await combat._execute_enemy_action(combat.enemy,combat.enemy.active_intention())
	check(combat.enemy.current_health == 26,"No corpse means bounded healing instead of resurrection")
	await combat._execute_enemy_action(guard,guard.active_intention())
	check(guard.block == 6 and combat.enemy.block == 6,"Custodian protects all surviving allies")
	combat.enemy.current_health = 28;guard.current_health = 29
	await combat._execute_enemy_action(combat.enemy,combat.enemy.active_intention())
	check(guard.current_health == 30 and combat.enemy.current_health == 28,"Healing finds a wounded ally even when its current life exceeds the healer's maximum")
	combat.queue_free();await frames()
	combat = await spawn("guardia_funeraria")
	check(combat.active_minions.size() == 1,"Pair starts with two targets")
	combat._action_in_progress = true
	combat.enemy.take_damage(999,true,false)
	check(combat.enemy.is_downed,"Pair leader can be downed")
	combat.save_combat_state()
	check(RunState.combat_state.enemy.downed and RunState.combat_state.enemy.returns_used == 1,"Snapshot captures return state")
	check(RunState.save_run_to_slot(101) == OK,"Save tactical encounter")
	combat.queue_free();await frames()
	check(RunState.load_run_from_slot(101),"Load tactical encounter")
	combat = await spawn("",false)
	check(combat.enemy.is_downed and combat.enemy.returns_used == 1,"Reload retains pending remate and used return")
	check(combat.active_minions.size() == 1,"Reload does not duplicate initial companions")
	combat._action_in_progress = true
	combat.enemy.take_damage(1,true,false)
	check(combat.enemy.current_health == 0 and not combat._check_all_enemies_dead(),"Remate defeats leader but surviving guardian prevents victory")
	await frames(45)
	combat.save_combat_state();check(RunState.save_run_to_slot(101) == OK,"Save after leader is definitively removed")
	combat.queue_free();await frames();check(RunState.load_run_from_slot(101),"Load encounter with defeated leader")
	combat = await spawn("",false)
	check(combat.enemy.current_health == 0 and not combat.enemy.visible and combat.active_minions.size() == 1,"Reload cannot resurrect a finished leader or lose the remaining guardian")
	combat.queue_free();await frames()
	combat = await spawn("el_insepulto")
	combat._action_in_progress = true
	combat.enemy.take_damage(999,true,false)
	await combat._execute_enemy_action(combat.enemy,combat.enemy.active_intention())
	check(combat.enemy.current_health == 11 and not combat.enemy.is_downed,"Unfinished solo enemy revives on its action")
	combat.enemy.take_damage(999,true,false)
	check(combat.enemy.current_health == 0,"Solo return can occur only once")
	await combat.enemy.death
	await frames()
	combat.queue_free();await frames()
	combat = await spawn("penitente_del_bronce")
	var penitent: EnemyVisual = combat.enemy
	check(combat.active_minions.is_empty(),"Penitent appears as a defensive duel")
	check(penitent.mechanic_label.get_combined_minimum_size().x <= 300,"Penitent rules fit the portrait width")
	check(penitent.take_damage(100,true,false) == 0 and penitent.current_health == 30,"Ignore-block attacks cannot bypass immunity")
	check(penitent.strength == 1 and penitent.get_intent_value(penitent.active_intention()) == 7,"Absorbed direct hit increases strength and visible intention")
	penitent.take_damage(0)
	check(penitent.strength == 1,"Zero damage does not grant strength")
	combat.player_block = 5;combat.player_current_health = 50
	await combat._execute_enemy_action(penitent,penitent.active_intention())
	check(penitent.current_health == 25 and combat.player_current_health == 48 and combat.player_block == 0,"Seven damage splits into five recoil and two life")
	check(penitent.strength == 1,"Recoil does not trigger strength")
	combat.player_block = 0
	await combat._execute_enemy_action(penitent,penitent.active_intention())
	check(penitent.current_health == 25 and combat.player_current_health == 41,"Unblocked damage causes no recoil")
	penitent.weak_turns = 1;combat.player_block = 20;penitent.set_block(100);penitent.vulnerable_turns = 2
	await combat._execute_enemy_action(penitent,penitent.active_intention())
	check(penitent.current_health == 20 and combat.player_current_health == 41,"Recoil equals actual shield loss, unaffected by own block or vulnerability")
	var card: CardVisual = load("res://scenes/cards/card_visual.tscn").instantiate();card.card_data = CardPoolManager.get_card("golpe_consagrado");add_child(card)
	card.set_combat_preview({"first":true,"strength":4,"sanity":100,"target_immune":true,"target_block":0,"target_health":20})
	check(card.description_label.get_parsed_text().contains("0 DAÑO") and card.description_label.get_parsed_text().contains("+1 de Fuerza"),"Target preview explains immunity and its price")
	check(card.get_effect_description().contains("Daño: 0") and not card.get_effect_description().contains("a vida /"),"Expanded preview does not promise impossible damage")
	card.queue_free()
	await capture("valdris-penitente-bronce")
	combat.save_combat_state();check(RunState.save_run_to_slot(101) == OK,"Save penitent after provoking")
	combat.queue_free();await frames();check(RunState.load_run_from_slot(101),"Load penitent")
	combat = await spawn("",false);penitent = combat.enemy
	check(penitent.strength == 1 and penitent.current_health == 20,"Reload preserves provocation and recoil damage")
	penitent.current_health = 3;penitent.weak_turns = 0;combat.player_block = 20
	await combat._execute_enemy_turn_logic()
	check(combat.fsm.current_state == CombatStateMachine.State.VICTORY,"Last enemy can die to shield recoil during its turn")
	for i in 600:
		if combat.results_ui.visible: break
		await frames(1)
	check(combat.results_ui.visible,"Recoil victory reaches results")
	combat.queue_free();await frames()
	for id in ["teatro_hali","el_pozo_de_voces","mercader_susurros","el_oraculo_de_hueso"]:
		var event: EventData = load("res://resources/events/"+id+".tres")
		check(event.illustration != null,"Illustration assigned to "+id)
		if not capture_dir.is_empty():
			var ui := EventUI.new();add_child(ui)
			await ui.show_event(event)
			await capture("valdris-augurio-"+id)
			ui.queue_free();await frames()

	AudioManager.stop_all()
	for player in AudioManager._players: player.stream = null
	AudioManager._sounds.clear();AudioManager._sfx_variants.clear();AudioManager._external_cache.clear()
	Engine.time_scale = 1;await frames(30)
	print("TACTICAL_ENEMIES_RESULT "+JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
