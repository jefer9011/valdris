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
	var escuelas = preload("res://scripts/cards/escuela.gd")
	var grupo: int = escuelas.grupo(cards[0].id)
	var esperado := cards.filter(func(c):return escuelas.grupo(c.id)==grupo)
	deck.keyword_container.get_node("Filtro"+escuelas.NAMES[grupo]).pressed.emit()
	check(deck.grid_container.get_child_count()==esperado.size() and deck.grid_container.get_children().all(func(c):return escuelas.grupo(c.base_card_data.id)==grupo),"School filter preserves matching copies")
	deck._on_tab_pressed("DESCARTE")
	await frames(80)
	check(deck.escuela_activa==grupo and deck.grid_container.get_child_count()==1,"School remains active across piles")
	deck._on_tab_pressed("AGOTADAS")
	await frames(80)
	check(deck.get_node("%EmptyMessage").visible,"Empty school on exhausted pile")
	deck._on_tab_pressed("MAZO")
	await frames(80)
	deck.filtros.get_child(grupo+1).pressed.emit()
	check(deck.escuela_activa==-1 and deck.grid_container.get_child_count()==cards.size(),"Selecting a school twice clears filter")
	deck.filtros.get_child(grupo+1).pressed.emit()
	deck.search_input.text = "NO_EXISTE"
	deck.search_input.text_changed.emit(deck.search_input.text)
	check(deck.grid_container.get_child_count()==0 and deck.escuela_activa==grupo,"School combines with search")
	deck.search_input.text = ""
	deck.filtros.get_child(0).pressed.emit()
	check(deck.grid_container.get_child_count()==cards.size(),"All schools button restores pile")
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
	var grabados := preload("res://scripts/ui/ritual/grabados_lacre.gd")
	var tallas := {}
	for id in ProgressionManager.JOURNAL:
		var valido := grabados.MATRICES.has(id) and grabados.textura(id) != null
		check(valido, "Seal renders for " + id)
		if valido: tallas[str(grabados.MATRICES[id])] = true
	check(tallas.size() == ProgressionManager.JOURNAL.size(), "Every achievement uses a distinct engraving")
	ProgressionManager.unlocked_achievements.assign(["AV_PERFECTO","AV_ESPIGA","AV_PALIDO"])
	ProgressionManager.unread_achievements.assign(["AV_ESPIGA","AV_PALIDO"])
	ProgressionManager.mark_journal_read("AV_ESPIGA")
	ProgressionManager.load_progression(100)
	check(ProgressionManager.unread_achievements == ["AV_PALIDO"], "Interrupted stamping keeps remaining seals pending on disk")
	codex.open()
	await frames(40)
	check(codex._pendientes == ["AV_PALIDO"], "Previously stamped entries do not replay")
	check(ProgressionManager.unread_achievements.is_empty(), "Visible seal marks the achievement read")
	ProgressionManager.load_progression(100)
	check(ProgressionManager.unread_achievements.is_empty(), "Completed stamp survives reload")
	check(codex.get_node("%AchievementsScroll").is_visible_in_tree(), "Codex opens on achievements")
	var ilustraciones := {}
	for id in ProgressionManager.JOURNAL:
		var fila := codex.achievements_container.get_node(id)
		fila.grab_focus()
		var imagen: Texture2D = codex.get_node("%Papel").actual
		check(imagen != null and imagen == codex._lamina(id) and codex.get_node("%Leyenda").text == ProgressionManager.JOURNAL[id].title, "Illustration and caption for " + id)
		var papel = codex.get_node("%Papel").get_child(0).material
		check(papel.get_shader_parameter("revelar") == (1. if id in ProgressionManager.unlocked_achievements else 0.),"Ink state for " + id)
		ilustraciones[imagen] = true
	check(ilustraciones.size() == ProgressionManager.JOURNAL.size(),"Every entry has a distinct plate")
	var surco := codex.achievements_container.get_node("AV_ESPIGA")
	get_viewport().gui_release_focus()
	surco.mouse_entered.emit()
	check(codex.get_node("%Papel").actual.resource_path.ends_with("AV_ESPIGA.res"),"Hover shows the Espigadora")
	surco.mouse_exited.emit()
	await frames(2)
	check(codex.get_node("%Papel").actual == preload("res://art/events/grajo.png"),"Leaving restores the crow")
	codex.get_node("%Cartas").button_pressed = true
	check(codex.get_node("%EmptyCollection").is_visible_in_tree(), "Codex empty collection explained")
	ProgressionManager.unlocked_cards.assign(ids)
	codex.open()
	await frames(40)
	codex.get_node("%Cartas").button_pressed = true
	check(codex._pendientes.is_empty(), "Reopening shows only permanent seals")
	check(codex.get_node("%CardsScroll").is_visible_in_tree() and not codex.get_node("%AchievementsScroll").visible, "Card tab replaces records")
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
	var toggle: Button = codex.get_node("%SynergyButton")
	toggle.button_pressed = true
	check(codex._fuentes.size() == cards.size(), "Outside a run, combinations use rescued cards")
	var original_map = RunState.current_map
	var original_deck = RunState.current_deck.duplicate()
	RunState.current_map = preload("res://scripts/map/verde.gd").generate(162)
	RunState.current_deck.assign([preload("res://resources/letania/voto.tres"), preload("res://resources/letania/juicio.tres"), preload("res://resources/letania/voto.tres")])
	codex.open()
	check(not toggle.button_pressed, "Reopening returns to the collection")
	toggle.button_pressed = true
	check(codex.cards_container.get_child_count() == 2, "Show both sides of a combination once")
	codex._show_card_detail(codex.cards_container.get_child(1))
	await frames()
	var links := codex.detail_container.find_children("*","Button",true,false).filter(func(b): return b.text == "Voto del alba")
	check(links.size() == 1, "Juicio links to Voto only once")
	if not links.is_empty():
		links[0].mouse_entered.emit()
		check(links[0].get_child(0).visible, "Hover shows the linked card")
		links[0].mouse_exited.emit()
		check(not links[0].get_child(0).visible, "Leaving hides the linked card")
	RunState.current_map = original_map
	RunState.current_deck.assign(original_deck)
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
