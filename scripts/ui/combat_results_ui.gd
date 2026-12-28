class_name CombatResultsUI
extends ColorRect
signal continue_pressed
signal restart_pressed
signal reward_selected(card: CardData)
signal relic_reward_selected(relic: RelicData)
signal skip_pressed
@onready var title_label: Label = %TitleLabel
@onready var message_label: Label = %MessageLabel
@onready var continue_btn: Button = %ContinueButton
@onready var skip_btn: Button = %SkipButton
@onready var restart_btn: Button = %RestartButton
@onready var results_container: Control = %ResultsContainer
@onready var results_panel: PanelContainer = $ResultsContainer/Panel
@onready var rewards_vbox: VBoxContainer = %RewardsVBox
@onready var cards_container: HBoxContainer = %CardsContainer
@onready var summary_label: Label = %SummaryLabel
@onready var unlock_label: Label = %UnlockLabel
@onready var reward_status: Label = %RewardStatus
const CARD_SCENE = preload("res://scenes/cards/card_visual.tscn")
const Epilogue=preload("res://scripts/ui/ritual/epilogo.gd")
const Journal=preload("res://scripts/ui/ritual/journal.gd")
const Green=preload("res://scripts/map/verde.gd")
const SELECTION_PAUSE := 0.9
const RewardExit = preload("res://scripts/ui/reward_exit.gd")
var compact_offer := false
var ultima_opcion := 0
var reward_hint: VBoxContainer
var selected_card: CardData
var _navigation_started: bool = false

func enlazar_codice(abrir:Callable):
	var acceso=MapRitualDesign.button("Códice",preload("res://art/ui/map/codex.svg"))
	acceso.name="CodicePendiente"
	add_child(acceso)
	acceso.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	acceso.offset_left=-292
	acceso.offset_right=-132
	acceso.offset_top=13
	acceso.offset_bottom=59
	acceso.pressed.connect(abrir)
	preload("res://scripts/ui/ritual/sello_codice.gd").montar(acceso)
	ProgressionManager.unread_changed.connect(_pendientes)
	_pendientes()

func _pendientes():
	$CodicePendiente.visible=not ProgressionManager.unread_achievements.is_empty()

func _ready() -> void:
	hide()

# Carcasas sin datos ni interacción. La oferta y su orden se deciden
# únicamente en la resolución normal de la victoria.
var _prepared: Array[CardVisual] = []
var _preparing := false

func _warm_reward_art(key: int) -> void:
	if key < 0 or DisplayServer.get_name() == "headless": return
	# Hasta cuatro recursos. Se liberan con la pantalla incluso si se interrumpe
	# la victoria. El mazo y los desbloqueos se consultan de nuevo al resolver.
	var cache = preload("res://scripts/map/encounter_cache.gd").new()
	const Vows = preload("res://scripts/combat/votos.gd")
	for i in Vows.offer_indices(RunState.current_deck, 4, key):
		var path := "res://resources/letania/%s.tres" % Vows.KEYS[i]
		if not ResourceLoader.has_cached(path): cache.wanted[path] = true
	if cache.wanted.is_empty():
		cache.free()
		return
	RunState.add_child(cache)
	tree_exiting.connect(cache.finish, CONNECT_ONE_SHOT)

func prepare_reward_views(key: int = -1) -> void:
	if _preparing or visible: return
	_preparing = true
	_warm_reward_art(key)
	for i in 4:
		await get_tree().process_frame
		if not is_inside_tree() or not _preparing or visible: return
		var visual: CardVisual = CARD_SCENE.instantiate()
		cards_container.add_child(visual)
		visual.preparar_folio()
		_prepared.append(visual)

func show_victory(rewards: Array[CardData], _sanity: int, _threshold: int, _strength: int, message: String = "Todos los enemigos han sido derrotados.", _boss_relic: RelicData = null) -> void:
	_reset(rewards.size())
	title_label.text = "COMBATE SUPERADO"
	message_label.text = message
	rewards_vbox.show()
	skip_btn.show()
	continue_btn.text = "AÑADIR Y VOLVER AL MAPA"
	reward_status.text = "Puedes añadir una carta a tu mazo o continuar sin recompensa."
	if Green.green():
		results_panel.add_theme_stylebox_override("panel",RitualDesign.reading_panel(RitualDesign.GOLD,24))
		preload("res://scripts/ui/ritual/firmamento.gd").mount(results_panel)
		message_label.add_theme_font_override("font",ThemeDB.fallback_font)
		message_label.add_theme_color_override("font_color",Color("e9dcca"))
		color=Color("080511")
		title_label.text="Elige una carta"
		title_label.add_theme_font_size_override("font_size",37)
		title_label.add_theme_color_override("font_color",Color("ffe3af"))
		$ResultsContainer/Panel/Margin/VBox/Kicker.text="✧     A N I L L O   V E R D E     ·     V I C T O R I A     ✧"
		rewards_vbox.get_node("RewardHeading").hide()
		cards_container.add_theme_constant_override("separation",38)
		skip_btn.text="Continuar sin carta"
		Journal.link(skip_btn)
		skip_btn.add_theme_stylebox_override("hover",RitualDesign.reading_panel(RitualDesign.GOLD,4))
		reward_status.text=""
		reward_status.hide()
	for data in rewards:
		var visual: CardVisual
		if not _prepared.is_empty():
			visual = _prepared.pop_front()
		else:
			visual = CARD_SCENE.instantiate()
			cards_container.add_child(visual)
		visual.card_data = data
		visual.view_mode = CardVisual.ViewMode.REWARD
		# Una recompensa es la carta base; no hereda estados del combate terminado.
		visual.update_sanity_values(100, 0)
		if Green.green() and data.uses_folio():
			var width := 381.0 if rewards.size() >= 4 else 412.0
			visual.custom_minimum_size = Vector2(width, roundf(width * 438.0 / 316.0))
			visual.size = visual.custom_minimum_size
		visual.mouse_filter=Control.MOUSE_FILTER_STOP
		visual.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for decoration in visual.find_children("*","Control",true,false):
			decoration.mouse_filter=Control.MOUSE_FILTER_IGNORE
		visual.focus_mode = Control.FOCUS_ALL
		visual.gui_input.connect(_on_card_gui_input.bind(visual))
		visual.focus_entered.connect(_on_card_focus.bind(visual, true))
		visual.focus_exited.connect(_on_card_focus.bind(visual, false))
	if Green.green() and not rewards.is_empty():
		compact_offer = true
		$ResultsContainer/Panel/Margin/VBox.add_theme_constant_override("separation", 26)
		summary_label.custom_minimum_size.y = 56
		summary_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		rewards_vbox.add_theme_constant_override("separation", 33)
		message_label.hide()
		$ResultsContainer/Panel/Margin/VBox/Kicker.hide()
		if reward_hint == null:
			reward_hint = preload("res://scripts/ui/reward_hint.gd").new()
			reward_hint.mount(self)
		reward_hint.offer()

	if rewards.is_empty():
		rewards_vbox.hide()
		continue_btn.text = "VOLVER AL MAPA"
		continue_btn.show()
		skip_btn.hide()
	_show()

func set_summary(text: String) -> void:
	if compact_offer:
		var stats = text.split("·")
		text = stats[0].strip_edges() + "     ·     " + stats[1].get_slice("(",0).strip_edges() if stats.size() >= 2 else ""
	summary_label.text = text
	summary_label.visible = not text.is_empty()

func show_run_victory(summary: Dictionary) -> void:
	_reset()
	title_label.text = "EXPEDICIÓN COMPLETADA"
	message_label.text = summary.get("message", "La Congregación ha caído. No quedan enemigos en pie.")
	set_summary(summary.get("stats", ""))
	unlock_label.text = summary.get("unlocks", "Tu progreso se conserva para la próxima expedición.")
	unlock_label.show()
	continue_btn.text = "VOLVER AL MENÚ"
	continue_btn.show()
	if Green.green():Epilogue.present(self,true)
	_show()

func show_defeat(message: String = "La expedición ha terminado.") -> void:
	_reset()
	title_label.text = "EXPEDICIÓN TERMINADA"
	message_label.text = message
	restart_btn.show()
	restart_btn.text = "VOLVER AL MENÚ"
	if Green.green():Epilogue.present(self,false)
	_show()

func _reset(needed: int = 0) -> void:
	if _deal and _deal.is_valid():_deal.kill()
	Epilogue.clear_page(self)
	if compact_offer:
		compact_offer = false
		results_panel.self_modulate.a = 1.
		if results_panel.has_node("Firmamento"): results_panel.get_node("Firmamento").modulate.a = 1.
		color.a = .68
		for item in [skip_btn, reward_hint, title_label, summary_label]:
			if item: item.modulate.a = 1.
		$ResultsContainer/Panel/Margin/VBox.add_theme_constant_override("separation", 18)
		summary_label.custom_minimum_size.y = 0
		rewards_vbox.add_theme_constant_override("separation", 14)
		message_label.show()
		$ResultsContainer/Panel/Margin/VBox/Kicker.show()
	if reward_hint: reward_hint.hide()
	_preparing = false
	while _prepared.size() > needed:
		_prepared.pop_back()
	ultima_opcion = 0
	selected_card = null
	_navigation_started = false
	for button in [continue_btn, skip_btn, restart_btn]:
		button.hide()
		button.disabled = false
	rewards_vbox.hide()
	unlock_label.hide()
	summary_label.hide()
	for child in cards_container.get_children():
		if child in _prepared: continue
		cards_container.remove_child(child)
		child.queue_free()

func _on_card_gui_input(event: InputEvent, visual: CardVisual) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
		_select_card(visual)

func _on_card_focus(visual: CardVisual, active: bool) -> void:
	if active and compact_offer: ultima_opcion = visual.get_index()
	if is_instance_valid(visual.glow_node): visual.glow_node.modulate.a = 1.0 if active else 0.0

func _select_card(visual: CardVisual) -> void:
	if selected_card or _navigation_started: return
	var price := 0
	var combat = null
	if Green.green():
		combat = get_parent()
		while combat and not combat.has_method("save_combat_state"): combat = combat.get_parent()
		if not combat: return
		price = 8 if visual.get_index() == 3 else 0
		if compact_offer and visual.modulate.a<.35:return
		if price > combat.sanity_manager.current_sanity:
			reward_status.show()
			reward_status.text = "Eco · Necesitas 8 de cordura para elegir la cuarta carta."
			return
	if compact_offer:
		if not _begin_navigation(): return
		if price: combat.sanity_manager.change_sanity(-price)
		selected_card = visual.base_card_data
		AudioManager.folio("alzar")
		reward_selected.emit(selected_card)
		await _settle_offer()
		await RewardExit.play(self, visual, combat.combat_ui.draw_pile_container)
		if is_inside_tree(): continue_pressed.emit()
		return
	if price: combat.sanity_manager.change_sanity(-price)
	if reward_hint: reward_hint.hide()
	selected_card = visual.base_card_data
	AudioManager.folio("alzar")
	reward_selected.emit(selected_card)
	for other in cards_container.get_children():
		other.modulate.a = 1.0 if other == visual else 0.4
	if is_instance_valid(visual.glow_node): visual.glow_node.modulate.a = 1.0
	reward_status.show()
	reward_status.text = "Elegida: " + selected_card.card_name
	continue_btn.hide()
	skip_btn.hide()
	# La elección es definitiva: se deja ver un instante la carta marcada y se continúa.
	await get_tree().create_timer(SELECTION_PAUSE).timeout
	if is_inside_tree(): _on_continue_button_pressed()

var _deal:Tween

func _deal_cards() -> void:
	if not MapRitualDesign.motion_enabled:
		AudioManager.folio("oferta")
		return
	_deal=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_deal.tween_callback(AudioManager.folio.bind("oferta",.94)).set_delay(.21)
	for card in cards_container.get_children():
		card.modulate.a=0.
		var delay:=.21+.125*card.get_index()
		_deal.tween_property(card,"modulate:a",1.,.39).set_delay(delay)
		_deal.tween_method(func(amount:float):
			card.pivot_offset=card.size*Vector2(.5,.72)
			card.scale=Vector2.ONE*amount
		,.91,1.,.51).set_delay(delay)
	for item in [summary_label,reward_hint,skip_btn]:
		item.modulate.a=0.
		_deal.tween_property(item,"modulate:a",1.,.36).set_delay(.54 if item!=skip_btn else .73)

func _show() -> void:
	show()
	modulate.a = 0.0
	var ending:=results_container.has_node("Desenlace")
	var fade:=.62 if ending else (.46 if compact_offer else .2)
	create_tween().tween_property(self, "modulate:a", 1.0, fade if MapRitualDesign.motion_enabled else .2)
	if compact_offer:_deal_cards()
	await get_tree().process_frame
	if not is_inside_tree() or not is_visible_in_tree() or _navigation_started: return
	if continue_btn.visible: continue_btn.grab_focus()
	elif restart_btn.visible: restart_btn.grab_focus()
	elif skip_btn.visible:
		var choices:=cards_container.get_children().filter(func(n):return n is CardVisual and not n.is_queued_for_deletion())
		if choices.is_empty():preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(skip_btn)
		else:preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(choices[0])

# Con una elección temprana, cerrar el reparto sin saltar de escala o de opacidad.
func _settle_offer() -> void:
	if _deal and _deal.is_running():
		_deal.set_speed_scale(5.)
		await _deal.finished

func _begin_navigation() -> bool:
	if _navigation_started: return false
	if results_container.has_node("Desenlace"):
		var action:=continue_btn if continue_btn.visible else restart_btn
		if action.modulate.a<.1:return false
	_navigation_started = true
	for button in [continue_btn, skip_btn, restart_btn]: button.disabled = true
	return true

func _on_continue_button_pressed() -> void:
	if _begin_navigation(): continue_pressed.emit()
func _on_skip_button_pressed() -> void:
	if compact_offer and skip_btn.modulate.a<.35:return
	if not _begin_navigation(): return
	if compact_offer:
		await _settle_offer()
		await RewardExit.play(self, null, null)
	if is_inside_tree(): skip_pressed.emit()
func _on_restart_button_pressed() -> void:
	if _begin_navigation(): restart_pressed.emit()
