extends Node
var checks: int = 0
var failures: Array[String] = []
var rendered: bool = false
var capture_dir: String = ""
var combat: Node
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error("EYE HAND CHECK FAILED: " + message)
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	rendered = "--capture" in OS.get_cmdline_user_args()
	capture_dir = OS.get_user_data_dir().path_join("captures")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-dir="): capture_dir = argument.trim_prefix("--capture-dir=")
	if rendered: DirAccess.make_dir_recursive_absolute(capture_dir)
	run.call_deferred()
func frames(n: int = 12) -> void:
	for i in n: await get_tree().process_frame
func ready_turn() -> void:
	for i in range(10000):
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN and not combat._eye_action_pending and not combat._action_in_progress: return
		await get_tree().process_frame
	check(false,"turn did not settle")
func capture(name: String, hold: bool = false) -> void:
	if not rendered: return
	var previous: float = Engine.time_scale
	if hold:
		Engine.time_scale = 0.0
		combat.madness_eye._process(0.12)
	else: await frames(150)
	await frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(name+".png"))
	Engine.time_scale = previous
func sealed_cards() -> Array:
	return combat.combat_ui.hand_container.get_children().filter(func(c): return c is CardVisual and c.is_madness_blocked and not c.is_leaving)
func spawn_combat() -> void:
	combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(combat)
	await ready_turn()
func run() -> void:
	Engine.time_scale = 1.0 if rendered else 40.0
	var data: CardData = CardPoolManager.get_card("golpe_consagrado")
	# A short deck must still yield one real sealed card, for every selection seed.
	for seed_value in 16:
		seed(seed_value)
		var deck := DeckManager.new()
		add_child(deck)
		var counts := {"drawn":0,"blocked":0}
		deck.card_drawn.connect(func(_card,_index,blocked):
			counts.drawn += 1
			if blocked: counts.blocked += 1
		)
		var initial: Array[CardData] = [data,data]
		deck.setup(initial)
		await deck.draw_cards(5,0,true)
		check(counts.drawn == 2 and counts.blocked == 1,"short deck gets one real seal seed %d" % seed_value)
		deck.discard_card(data)
		await deck.draw_cards(1,2,true)
		check(counts.blocked == 1,"extra draw cannot create a second seal")
		deck.queue_free()
	var deck := DeckManager.new()
	add_child(deck)
	var one: Array[CardData] = [data]
	deck.setup(one)
	await deck.draw_cards(5,10,true)
	check(not deck.madness_card_blocked_this_turn,"full hand does not spend seal")
	await deck.draw_cards(5,0,true)
	check(deck.madness_card_blocked_this_turn and deck.draw_pile.is_empty(),"single remaining card receives the seal")
	deck.queue_free()
	ProgressionManager.load_progression(100)
	RunState.current_slot = 100
	RunState.reset_run_state()
	RunState.current_enemy_path = "res://resources/enemies/el_cosechador.tres"
	await spawn_combat()
	if combat._skip_intro_callable.is_valid(): combat._skip_intro_callable.call()
	for card in combat.combat_ui.hand_container.get_children():
		combat.combat_ui.hand_container.remove_child(card)
		card.queue_free()
	for i in 4: combat._add_card_to_hand(data)
	combat.sanity_manager.current_sanity = 30
	await frames(30)
	check(combat.madness_eye.presence == MadnessEyeProcedural.Presence.WATCHING,"30 sanity is observation")
	check(sealed_cards().is_empty(),"observation adds no hand penalty")
	await capture("eye-hand-30")
	var hp: int = combat.player_current_health
	combat.sanity_manager.current_sanity = 0
	combat.madness_eye._process(1.0)
	check(combat.madness_eye.presence == MadnessEyeProcedural.Presence.DOMINION and combat.madness_eye._dominion > 0.9,"zero has a distinct visual state")
	check(sealed_cards().size() == 1 and combat.madness_eye.claimed_count() == 1,"zero entry links exactly one actual hand card")
	var sealed: CardVisual = sealed_cards()[0]
	check(sealed.get_node("EyeClaim").visible and sealed.get_node("EyeClaim").text.contains("SELLADA"),"sealed card has readable eye ownership")
	check(combat._eye_banner_title.text == "DOMINIO DEL OJO","zero state explained above hand")
	var energy: int = combat.energy
	var played: int = combat.cards_played_this_turn
	await combat.play_card(sealed,combat.enemy)
	check(combat.energy == energy and combat.cards_played_this_turn == played,"sealed card really cannot be played")
	combat._on_blocked_card_interacted(sealed)
	check(combat.madness_eye._event_mode == "denied","attempted play draws eye attention to seal")
	combat.sanity_manager.current_sanity = 0
	check(sealed_cards().size() == 1,"repeated sanity notifications do not add penalties")
	await capture("eye-hand-zero")
	combat._play_random_card_free()
	check(combat._eye_action_pending and combat.madness_impulse_resolved,"forced play reserves one impulse")
	var forced: CardVisual = combat.madness_eye._event_card.get_ref()
	check(forced.eye_forced and not forced.is_madness_blocked,"eye marks a different playable card before use")
	await capture("eye-hand-impulse",true)
	await combat._on_end_turn_pressed()
	check(combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN,"cannot end turn during eye cue")
	await combat.play_card(sealed,combat.enemy)
	check(combat.cards_played_this_turn == played,"no concurrent manual action during cue")
	await ready_turn()
	check(combat.cards_played_this_turn == played+1 and combat.energy == energy,"one free impulse actually resolved")
	await combat._play_random_card_free()
	check(combat.cards_played_this_turn == played+1,"same turn cannot resolve impulse twice")
	check(combat.player_current_health == hp,"new visual state adds no hidden life damage")
	combat.save_combat_state()
	check(RunState.save_run_to_slot(100) == OK,"eye state can be saved")
	combat.queue_free()
	await frames()
	RunState.combat_state = {}
	check(RunState.load_run_from_slot(100),"saved eye state loads")
	await spawn_combat()
	check(combat.madness_impulse_resolved and combat.cards_played_this_turn == played+1,"loading does not replay impulse")
	check(sealed_cards().size() == 1 and combat.madness_eye.claimed_count() == 1,"loading restores seal and visual link")
	sealed = sealed_cards()[0]
	combat.sanity_manager.current_sanity = 25
	check(not sealed.is_madness_blocked and combat.madness_eye.claimed_count() == 0,"recovering 25 breaks the seal")
	check(not sealed.get_node("EyeClaim").visible,"recovery removes ownership mark")
	await combat.play_card(sealed,combat.enemy)
	check(combat.cards_played_this_turn == played+2,"released card is playable")
	combat._stop_combat_presentation()
	check(not combat._eye_banner.visible and combat.madness_eye.claimed_count() == 0,"results clean banner and eye links")
	combat.queue_free()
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
	print("EYE_HAND_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
