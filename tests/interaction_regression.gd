extends Node
## Usa el despacho de entrada real del viewport y un perfil de pruebas aislado.
var failures: Array[String] = []
var checks := 0
var point := Vector2.ZERO

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error("CHECK FAILED: " + message)

func frames(n := 6) -> void:
	for i in n: await get_tree().process_frame

func move(to: Vector2, dragging := false) -> void:
	var motion := InputEventMouseMotion.new()
	motion.relative = to - point
	point = to
	motion.position = point
	motion.global_position = point
	if dragging: motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(motion, true)

func button(code: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = code
	event.position = point
	event.global_position = point
	event.pressed = pressed
	get_viewport().push_input(event, true)

func right_click() -> void:
	button(MOUSE_BUTTON_RIGHT, true)
	button(MOUSE_BUTTON_RIGHT, false)

func key(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	get_viewport().push_input(event, true)

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()

func run() -> void:
	Engine.time_scale = 20
	RunState.current_slot = 100
	ProgressionManager.load_progression(100)
	RunState.reset_run_state()
	RunState.current_enemy_path = "res://resources/enemies/el_cosechador.tres"
	var combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(combat)
	for i in 1200:
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
		await frames(1)
	await frames(45)
	var ui: CombatUI = combat.combat_ui
	var hand := ui.hand_container
	var count := hand.get_child_count()
	var energy: int = combat.energy
	var card: CardVisual = hand.get_child(count - 1)
	var other: CardVisual = hand.get_child(count - 2)
	var data: CardData = preload("res://resources/cards/escudo_de_la_fe.tres").duplicate()
	data.flavor_text = ""
	card.card_data = data
	other.card_data = data
	other.is_madness_blocked = true
	card.set_playable(false)
	card.set_conviction_discount(true, 0)
	var center := card.get_global_rect().get_center()
	center.y = minf(center.y, get_viewport().get_visible_rect().size.y - 65)
	var previous_speed := Engine.time_scale
	Engine.time_scale = 1.0
	move(center)
	await get_tree().create_timer(UITokens.HOVER_DELAY_CARD * .5).timeout
	check(card.is_hovered and not card.is_locked, "Mouse reaches the actual card in hand")
	check(is_zero_approx(card.glow_node.modulate.a),"Unavailable card stays unlit during hover")
	check(combat.active_tooltips.is_empty(), "Card hover precedes help")
	await get_tree().create_timer(UITokens.HOVER_DELAY_CARD).timeout
	Engine.time_scale = previous_speed
	check(combat.active_tooltips.size() >= 2, "No lore required for keyword help")
	var bounds := get_viewport().get_visible_rect()
	for tip in combat.active_tooltips:
		check(bounds.encloses(tip.get_global_rect()), "Card help fits inside the viewport")
		check(not tip.get_global_rect().intersects(card.visual_root.get_global_rect()), "Card help leaves the hand unobstructed")
	right_click()
	await frames()
	check(ui.detail_overlay.visible and combat.inspector.index == count - 1, "Right click identifies the right copy")
	check(combat.active_tooltips.is_empty(), "No help behind inspection")
	var holder := ui.detail_overlay.get_node("CenterContainer")
	if holder.get_child_count():
		var copy: CardVisual = holder.get_child(0).get_child(0)
		check(copy.cost_label.text == "0" and not copy.is_madness_blocked, "Exact discounted copy")
		key(KEY_LEFT)
		await frames()
		check(holder.get_child(0).get_child(0).is_madness_blocked, "Previous copy retains its own seal")
		key(KEY_RIGHT)
		key(KEY_RIGHT)
		check(combat.inspector.index == 0 and holder.get_child_count() == 1, "Circular navigation leaves one detail")
	right_click()
	check(not ui.detail_overlay.visible, "Right click closes from anywhere")
	move(Vector2(35, 400))
	move(center)
	await frames()
	key(KEY_Z)
	check(ui.detail_overlay.visible, "Z opens temporary inspection")
	key(KEY_Z, false)
	check(not ui.detail_overlay.visible, "Releasing Z closes temporary inspection")
	move(center)
	await frames()
	card.set_playable(true)
	button(MOUSE_BUTTON_LEFT, true)
	check(card.is_dragging and combat.targeting_line.is_active, "Drag starts aiming")
	move(Vector2(500, 400), true)
	await get_tree().create_timer(0.44, false, false, true).timeout
	check(not ui.detail_overlay.visible, "Moving cancels long press")
	right_click()
	check(not card.is_dragging and not combat.targeting_line.is_active and not ui.detail_overlay.visible, "Right click cancels aiming")
	button(MOUSE_BUTTON_LEFT, false)
	move(center)
	await frames()
	button(MOUSE_BUTTON_LEFT, true)
	key(KEY_ESCAPE)
	button(MOUSE_BUTTON_LEFT, false)
	check(not card.is_dragging and not is_instance_valid(combat._pause_menu), "Escape cancels before pause")
	move(center)
	await frames()
	button(MOUSE_BUTTON_LEFT, true)
	await get_tree().create_timer(0.48, false, false, true).timeout
	button(MOUSE_BUTTON_LEFT, false)
	check(ui.detail_overlay.visible and not combat.targeting_line.is_active, "Stationary long press inspects instead of playing")
	key(KEY_ESCAPE)
	check(not ui.detail_overlay.visible and not is_instance_valid(combat._pause_menu), "Escape closes just the detail")
	check(hand.get_child_count() == count and combat.energy == energy and combat.cards_played_this_turn == 0 and combat.player_block == 0, "Interactions never play the shield")
	move(Vector2(400, 400))
	combat._on_status_tooltip_requested("strength", 4, Vector2(20, 8))
	combat._on_status_tooltip_requested("weak", 2, bounds.end - Vector2(2, 2))
	await frames()
	check(combat.active_tooltips.size() == 1 and bounds.encloses(combat.active_tooltips[0].get_global_rect()), "Latest status stays in bounds")
	combat._on_enemy_intent_tooltip("Juicio: Daño: 8")
	card.tooltip_dismissed.emit()
	await frames()
	check(not combat.active_tooltips.is_empty(), "A stale exit cannot dismiss another entity's tooltip")
	check(combat.active_tooltips.size() == 1 and combat.active_tooltips[0].get_node("%PrimaryText").get_parsed_text() == "Daño: 8", "Intent retains its full description")
	var pile: Array[CardData] = [data, data]
	var deck: DeckViewer = combat.deck_viewer
	deck.open(pile, 100, 0, 0, "MAZO", "selection")
	await frames(20)
	var grid: CardVisual = deck.grid_container.get_child(0)
	move(grid.get_global_rect().get_center())
	right_click()
	check(ui.detail_overlay.visible and not deck._selection_made, "Inspecting a pile never selects a card")
	key(KEY_ESCAPE)
	check(deck.visible and not ui.detail_overlay.visible and not deck._closing, "Inspector closes before the pile")
	deck.close()
	await frames(16)
	var results: CombatResultsUI = combat.results_ui
	# Observar la continuación automática sin cambiar de escena en esta prueba.
	results.continue_pressed.disconnect(combat._on_victory_continue)
	results.show_victory(pile, 100, 0, 0)
	for reward in results.cards_container.get_children():
		reward.inspection_requested.connect(combat._show_card_detail)
	await frames(18)
	var reward: CardVisual = results.cards_container.get_child(0)
	move(reward.get_global_rect().get_center())
	right_click()
	key(KEY_ENTER)
	check(ui.detail_overlay.visible and results.selected_card == null, "Inspecting a reward does not claim it")
	key(KEY_ESCAPE)
	check(results.visible and not ui.detail_overlay.visible, "Escape returns to rewards")
	button(MOUSE_BUTTON_LEFT, true)
	button(MOUSE_BUTTON_LEFT, false)
	check(results.selected_card == data, "Explicit left click can still claim the reward")
	await results.continue_pressed
	combat.queue_free()
	await frames(16)
	print("INTERACTION_RESULT ", JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
