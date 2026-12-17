extends Node
var checks := 0
var failures: Array[String] = []
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error("CHECK FAILED: " + message)
func frames(count: int = 12) -> void:
	for i in count: await get_tree().process_frame
func buttons(parent: Node) -> Array[Button]:
	var found: Array[Button] = []
	for child in parent.get_children():
		if child is Button: found.append(child)
		found.append_array(buttons(child))
	return found
func wait_continue(event: EventUI) -> void:
	for i in 10000:
		for button in buttons(event):
			if button.text == "ACEPTAR" and not button.disabled:
				button.pressed.emit()
		if event._can_continue: return
		await get_tree().process_frame
	check(false, "Event completed")
func make_event(option: EventOptionData) -> EventUI:
	var event := EventUI.new()
	add_child(event)
	var data := EventData.new()
	data.options.assign([option])
	event._current_event = data
	event.visible = true
	event._show_options()
	return event
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()
func run() -> void:
	Engine.time_scale = 40.0
	RunState.current_slot = 100
	ProgressionManager.load_progression(100)
	RunState.reset_run_state()
	RunState.current_deck.clear()
	RunState.pending_strength_bonus = 0
	RunState.player_max_health = 100
	RunState.player_current_health = 50
	var option := EventOptionData.new()
	option.option_text = "Recompensa"
	option.effects = {"strength":3,"hp":5,"add_card":"res://resources/cards/golpe_consagrado.tres"}
	var other := EventOptionData.new()
	other.option_text = "Otra opción"
	other.effects = {"strength":100}
	var event := make_event(option)
	event._current_event.options.append(other)
	event._create_option_button(other)
	event.options_container.get_child(0).pressed.emit()
	check(event._resolution_claimed, "First click reserves resolution before awaiting")
	check(buttons(event.options_container).all(func(b): return b.disabled), "All alternatives disabled immediately")
	for i in 25:
		event._on_option_selected(option)
		event._on_option_selected(other)
		event._on_decline_pressed()
		event._on_mini_game_finished("win", {"strength":100})
		event._close_event()
	await wait_continue(event)
	check(RunState.pending_strength_bonus == 3, "Rapid mixed choices grant strength once")
	check(RunState.player_current_health == 55 and RunState.player_max_health == 100, "Reward once, no competing decline penalty")
	check(RunState.current_deck.size() == 1, "Only one rewarded card through notification modal")
	check(buttons(event.options_container).size() == 1, "Only one continue button")
	var signals := {"closed":0}
	event.event_finished.connect(func(): signals.closed += 1)
	for i in 25: event._close_event()
	await frames(100)
	check(signals.closed == 1, "Repeated continue emits completion once")
	event.queue_free()
	await frames()
	# Decline cannot apply its penalty twice, or be followed by a reward.
	event = make_event(option)
	for i in 25: event._on_decline_pressed()
	event._on_option_selected(option)
	await wait_continue(event)
	check(RunState.player_max_health == 85, "Decline penalty applied exactly once")
	check(RunState.current_deck.size() == 1, "Decline cannot also claim option")
	event.queue_free()
	await frames()
	# A duplicate mini-game result must not grant multiple payouts.
	event = make_event(option)
	for i in 25: event._on_mini_game_finished("win", {"strength":2})
	await wait_continue(event)
	check(RunState.pending_strength_bonus == 5, "Mini-game result grants once")
	event.queue_free()
	await frames()
	# Shared reward chooser has the same race during its fade-out.
	var card := CardPoolManager.get_card("golpe_consagrado")
	var choices: Array[CardData] = [card]
	var modal := RewardModal.new()
	add_child(modal)
	modal.show_reward(choices)
	var result := {"accepted":0,"skipped":0}
	modal.reward_accepted.connect(func(_c): result.accepted += 1)
	modal.reward_skipped.connect(func(): result.skipped += 1)
	for i in 25:
		modal._on_card_chosen(card)
		modal._on_skip_pressed()
	await frames(100)
	check(RunState.current_deck.size() == 2 and result.accepted == 1 and result.skipped == 0, "Chooser accepts one card and cannot also skip")
	modal = RewardModal.new()
	add_child(modal)
	modal.show_reward(choices)
	modal.reward_skipped.connect(func(): result.skipped += 1)
	for i in 25:
		modal._on_skip_pressed()
		modal._on_card_chosen(card)
	await frames(100)
	check(RunState.current_deck.size() == 2 and result.skipped == 1, "Skip closes once without granting card")
	AudioManager.stop_all()
	for player in AudioManager._players: player.stream = null
	AudioManager._sounds.clear()
	AudioManager._sfx_variants.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1.0
	await frames(30)
	print("EVENT_CHOICE_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
