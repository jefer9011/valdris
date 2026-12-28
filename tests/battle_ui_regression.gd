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
func spawn_combat() -> Node:
	var combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(combat)
	for i in 10000:
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: return combat
		await get_tree().process_frame
	check(false,"Combat ready")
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
	RunState.current_enemy_path = "res://resources/enemies/el_cosechador.tres"
	RelicManager.add_relic(RelicPoolManager.all_relics.obolo_del_nino)
	var combat = await spawn_combat()
	await frames(80)
	var ui: CombatUI = combat.combat_ui
	check(combat.enemy.intent_container.visible and combat.enemy.get_node("IntentPlate").visible,"Classic enemies retain their intent")
	check(ui.ritual_layout != null and ui.ritual_layout.pause_button.visible,"Battle has shared ritual layout and explicit pause")
	check(ui.turn_button.text == "TERMINAR TURNO","Turn action is separate from counter")
	var health: HealthBarUI = combat.player_visual.health_bar_ui
	combat.gain_block(12)
	await frames(50)
	check(health.current_block == 12 and not health.block_container.visible and health.block_bar.visible,"Shield overlays life while active")
	check(not health.block_container.visible,"No separate blue shield badge")
	check(health.health_text.text == "50 / 50" and health.shield_label.text == "ESC 12","Life and shield have their own text")
	check(is_equal_approx(health.block_bar.anchor_right,12.0/50),"Shield fill shows its proportion")
	check(health.health_text.offset_right == 0,"No extra shield badge reserves space on the right")
	combat.enemy.set_block(18)
	check(combat.enemy.health_bar_ui.block_bar.visible,"Enemy uses the same shield overlay")
	check(combat.enemy.status_container.get_child_count() == 0,"Enemy does not repeat shield as a status")
	check(health.block_bar.get_global_rect().encloses(health.shield_label.get_global_rect()),"Shield text sits on the blue fill")
	check(not health.health_text.get_global_rect().intersects(health.shield_label.get_global_rect()),"Shield and health text do not overlap")
	await capture("batalla-ritual")
	health.update_block(150)
	check(is_equal_approx(health.block_bar.anchor_right,1.0) and health.shield_label.text == "ESC 150","Large shield fill caps but its number stays exact")
	health.update_block(1)
	check(health.block_bar.size.x >= health.shield_label.get_minimum_size().x,"Small shield has room for its value")
	health.update_block(0)
	check(not health.block_bar.visible and not health.block_container.visible and health.health_text.offset_right == 0,"Zero shield hides entirely")
	combat.enemy.set_block(0)
	check(not combat.enemy.health_bar_ui.block_container.visible,"Enemy zero shield also hides")
	await capture("batalla-sin-escudo")
	health.update_block(12)
	var hit := HitFeedback.spawn(combat.player_visual,7,3)
	# La posición se fija al crear el aviso. El tween puede liberarlo en
	# el mismo fotograma si la prueba llega con la escala de tiempo a 40.
	check(hit.position.y >= 120,"Damage feedback stays below the header")
	Engine.time_scale = 0
	await frames(4)
	await capture("batalla-impacto")
	Engine.time_scale = 40
	combat._on_enemy_intent_tooltip(combat.enemy.get_intent_description(combat.enemy.enemy_data.get_intention(0)))
	await frames(40)
	check(combat.active_tooltips.size() > 0,"Intent remains inspectable")
	await capture("batalla-intencion")
	combat._clear_tooltips()
	var inspected: CardVisual = ui.hand_container.get_child(0)
	combat._on_card_tooltip_requested(inspected.card_data.flavor_text,"LORE",300,inspected)
	await frames(40)
	for i in combat.active_tooltips.size():
		var tip: Control = combat.active_tooltips[i]
		check(tip.get_global_rect().end.y <= get_viewport().get_visible_rect().size.y,"Help stays within viewport")
		for j in range(i+1,combat.active_tooltips.size()):
			check(not tip.get_global_rect().intersects(combat.active_tooltips[j].get_global_rect()),"Help panels do not overlap")
	await capture("batalla-ayudas")
	combat._clear_tooltips()
	combat._show_card_detail(inspected)
	await frames(40)
	check(ui.detail_overlay.visible,"Card inspection remains available")
	await capture("batalla-detalle")
	combat._hide_card_detail()
	await frames()
	ui.toggle_log()
	await frames(30)
	check(ui.log_panel.visible and ui.log_panel.mouse_filter == Control.MOUSE_FILTER_STOP,"Log is readable and captures panel interactions")
	await capture("batalla-registro")
	var scroll := ui.combat_log.get_parent() as ScrollContainer
	var count := ui.combat_log.get_child_count()
	for i in 48:
		ui.log_event("Entrada de prueba %d" % i)
	await frames(4)
	check(ui.combat_log.get_child_count() == count + 48, "Log preserves simultaneous messages")
	var bar := scroll.get_v_scroll_bar()
	check(bar.max_value > bar.page and bar.value >= bar.max_value - bar.page - 1, "Log scrolls to the latest message")
	ui.toggle_log()
	combat.sanity_manager.current_sanity = 0
	await frames(100)
	check(combat.player_visual.panel.self_modulate == Color.WHITE,"Low sanity does not tint the whole player dossier")
	check(combat.madness_eye.presence == MadnessEyeProcedural.Presence.DOMINION,"Eye remains linked to zero-sanity mechanics")
	await capture("batalla-dominio")
	# A large hand stays within the space between the two action rails.
	for i in 5: combat._add_card_to_hand(CardPoolManager.get_card("golpe_consagrado"))
	await frames(80)
	for card in ui.hand_container.get_children():
		if card is CardVisual and not card.is_leaving:
			var rect: Rect2 = card.get_global_rect()
			check(rect.position.x > 340 and rect.end.x < get_viewport().get_visible_rect().size.x-290,"Hand fits between action rails")
	await capture("batalla-mano-amplia")
	# Cerrar en el mismo fotograma con desplazamiento pendiente.
	for i in 3: ui.log_event("Fin del combate")
	combat.queue_free()
	await frames()
	RunState.reset_run_state()
	RunState.current_enemy_path = "res://resources/enemies/la_congregacion.tres"
	combat = await spawn_combat()
	await frames(80)
	combat._spawn_minions()
	await frames(80)
	var targets: Array = combat.active_minions.duplicate()
	targets.append(combat.enemy)
	for i in targets.size():
		for j in range(i+1,targets.size()):
			check(not targets[i].get_global_rect().intersects(targets[j].get_global_rect()),"Enemy targets remain separated")
	await capture("batalla-tres-enemigos")
	combat.queue_free()
	await frames()
	# La entrada directa monta el fondo antes que Lectura. Al restaurar, el
	# modelo vuelve a refrescar su interfaz aunque la intención ya tenga medallón.
	RunState.reset_run_state()
	RunState.iniciar_letania()
	RunState.run_metrics.listener_roll = 6
	RunState.current_map = preload("res://scripts/map/verde.gd").generate(3)
	RunState.run_metrics.shadow209 = {"id":"bv_rito","name":"Rito de ceniza","damage":0,"block":0,"phase":"duel","room":4}
	RunState.current_enemy_path = preload("res://sombra209.gd").PATH
	combat = await spawn_combat()
	await frames(10)
	var ritual = combat.combat_ui.ritual_layout
	var model = combat.enemy
	model.current_intention_index = 1
	model.refresh_display()
	check(not model.intent_container.visible and not model.get_node("IntentPlate").visible,"Refreshing the shadow keeps the old intent hidden")
	await frames(5)
	check(ritual.reading.chips.size() == 1 and ritual.reading.chips[0].visible,"Shadow has a single intent medallion")
	if ritual.reading.chips.size() == 1:
		var entry: Dictionary = ritual.reading.chips[0].get_meta("entry",{})
		check(entry.get("icon") == "sword" and entry.get("value") == 9,"Shadow announces nine damage")
	var fixtures := 0
	for layer in ritual.backdrop.get_children():
		if layer.get_script() and layer.get_script().resource_path.get_file() in ["vigilia.gd","claroscuro.gd"]:
			fixtures += 1
	check(fixtures == 0,"Shadow background excludes chapel fixtures")
	await capture("batalla-sombra")
	combat.queue_free()
	await frames()
	RunState.reset_run_state()
	AudioManager.stop_all()
	for player in AudioManager._players: player.stream = null
	AudioManager._sounds.clear()
	AudioManager._sfx_variants.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1
	await frames(30)
	print("BATTLE_UI_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
