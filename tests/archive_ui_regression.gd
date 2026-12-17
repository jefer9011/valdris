extends Node
var checks := 0
var failures: Array[String] = []
var rendered := false
var capture_dir := ""
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures.append(message)
		push_error("CHECK FAILED: " + message)
func frames(count: int = 30) -> void:
	for i in count: await get_tree().process_frame
func capture(name: String) -> void:
	if not rendered: return
	await frames(8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(name+".png"))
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
	var ids := ["golpe_consagrado","letania_de_cassilda","cenizas_de_ur","martirio_de_bronce","egida_del_rey","doctrina_palida","golpe_ciego","guardia_de_zigurats"]
	var cards: Array[CardData] = []
	for id in ids:
		var card := CardPoolManager.get_card(id)
		if card: cards.append(card)
	var deck: DeckViewer = load("res://scenes/ui/deck_viewer.tscn").instantiate()
	add_child(deck)
	deck.open_all_piles(cards, [cards[0]], [], 80, 0, 0)
	await frames(50)
	check(deck.visible and deck.grid_container.get_child_count() == cards.size(), "Deck preserves every card")
	check(deck.main_layout.theme == RitualDesign.get_theme(), "Deck shared theme")
	await capture("mazo-ritual")
	deck._on_card_hovered(deck.grid_container.get_child(0))
	await frames(40)
	check(deck.inspection_card.visible and not deck._inspection_placeholder.visible, "Inspection replaces archive ornament")
	await capture("mazo-inspeccion")
	deck.search_input.text = "NO_EXISTE"
	deck.search_input.text_changed.emit(deck.search_input.text)
	await frames()
	check(deck.grid_container.get_child_count() == 0 and deck.get_node("%EmptyMessage").visible, "Search has empty state")
	deck._on_tab_pressed("DESCARTE")
	await frames()
	check(deck.grid_container.get_child_count() == 1, "Pile tabs preserve counts and reset search")
	var state := {"selected":0,"closed":0}
	deck.closed.connect(func(): state.closed += 1)
	for i in 20: deck.close()
	await frames(80)
	check(state.closed == 1, "Deck closes once")
	deck.open(cards,80,0,0,"ELIGE UNA CARTA","selection")
	await frames()
	deck.card_selected.connect(func(_c): state.selected += 1)
	var accept := InputEventAction.new()
	accept.action = "ui_accept"
	accept.pressed = true
	for i in 20: deck._on_card_gui_input(accept,deck.grid_container.get_child(0))
	await frames(80)
	check(state.selected == 1, "Deck selection is keyboard accessible and singular")
	deck.queue_free()
	await frames()
	var codex: CodexUI = load("res://scenes/ui/codex_ui.tscn").instantiate()
	add_child(codex)
	ProgressionManager.unlocked_cards.clear()
	codex.open()
	await frames(40)
	check(codex.get_node("%EmptyCollection").visible, "Codex empty collection explained")
	ProgressionManager.unlocked_cards.assign(ids)
	codex.open()
	await frames(40)
	check(codex.cards_container.get_child_count() == cards.size() and not codex.get_node("%EmptyCollection").visible, "Codex shows rescued collection")
	check(codex.get_node("%CloseButton").get_global_rect().end.x <= get_viewport().get_visible_rect().size.x, "Codex close fits viewport")
	await capture("codice-ritual")
	codex._show_card_detail(codex.cards_container.get_child(0))
	await frames(30)
	check(codex.detail_overlay.visible, "Codex keeps card detail")
	await capture("codice-detalle")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	codex._input(cancel)
	await frames(30)
	check(not codex.detail_overlay.visible and codex.visible, "Escape closes detail before archive")
	codex.queue_free()
	await frames()
	RunState.current_enemy_path = "res://resources/enemies/el_cosechador.tres"
	var combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(combat)
	for i in 10000:
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
		await get_tree().process_frame
	combat._show_pause_menu()
	await frames(40)
	check(is_instance_valid(combat._pause_menu), "Pause opens")
	var pause_buttons: Array = combat._pause_menu.find_children("*","Button",true,false)
	check(pause_buttons.size() == 3 and pause_buttons.all(func(b): return b.size.y >= 82), "Pause has clear accessible actions")
	await capture("pausa-ritual")
	check(combat._claim_pause_action() and not combat._claim_pause_action(), "Pause exit action reserves once")
	combat._hide_pause_menu()
	await frames()
	check(not is_instance_valid(combat._pause_menu), "Resume cleans pause overlay")
	combat.queue_free()
	await frames()
	RelicManager.active_relics.clear()
	RunState.player_current_sanity = 0
	var loot = load("res://scripts/ui/relic_selection_ui.gd").new()
	add_child(loot)
	loot.show_modal("elite")
	await frames(80)
	check(loot._relics_offered.size() > 0, "Loot offers available relics")
	check(not loot._title_lbl.text.contains("shake"), "Loot title stays readable at zero sanity")
	await capture("despojos-ritual")
	var result := {"selected":0,"skipped":0}
	loot.relic_selected.connect(func(_r): result.selected += 1)
	loot.skip_pressed.connect(func(): result.skipped += 1)
	for i in 20:
		loot._on_relic_selected(loot._relics_offered[0])
		loot._on_skip_pressed()
	await frames(100)
	check(result.selected == 1 and result.skipped == 0, "Loot cannot collect and reject together")
	loot.queue_free()
	await frames()
	AudioManager.stop_all()
	for player in AudioManager._players: player.stream = null
	AudioManager._sounds.clear()
	AudioManager._sfx_variants.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1
	await frames(30)
	print("ARCHIVE_UI_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
