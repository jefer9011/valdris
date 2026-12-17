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
signal memory_choice(index:int)
var deciding:=false
var selected_card: CardData
var _navigation_started: bool = false

func _ready() -> void:
	hide()

func show_victory(rewards: Array[CardData], _sanity: int, _threshold: int, _strength: int, message: String = "Todos los enemigos han sido derrotados.", _boss_relic: RelicData = null) -> void:
	_reset()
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
		color=Color("08051183")
		title_label.text="Elige una carta"
		title_label.add_theme_font_size_override("font_size",48)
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
		var visual: CardVisual = CARD_SCENE.instantiate()
		cards_container.add_child(visual)
		visual.card_data = data
		visual.view_mode = CardVisual.ViewMode.REWARD
		# Una recompensa es la carta base; no hereda estados del combate terminado.
		visual.update_sanity_values(100, 0)
		visual.mouse_filter=Control.MOUSE_FILTER_STOP
		visual.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for decoration in visual.find_children("*","Control",true,false):
			decoration.mouse_filter=Control.MOUSE_FILTER_IGNORE
		visual.focus_mode = Control.FOCUS_ALL
		visual.gui_input.connect(_on_card_gui_input.bind(visual))
		visual.focus_entered.connect(_on_card_focus.bind(visual, true))
		visual.focus_exited.connect(_on_card_focus.bind(visual, false))
	if rewards.is_empty():
		rewards_vbox.hide()
		continue_btn.text = "VOLVER AL MAPA"
		continue_btn.show()
		skip_btn.hide()
	_show()

func set_summary(text: String) -> void:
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

func _reset() -> void:
	selected_card = null
	_navigation_started = false
	for button in [continue_btn, skip_btn, restart_btn]:
		button.hide()
		button.disabled = false
	rewards_vbox.hide()
	unlock_label.hide()
	summary_label.hide()
	for child in cards_container.get_children():
		cards_container.remove_child(child)
		child.queue_free()

func _on_card_gui_input(event: InputEvent, visual: CardVisual) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
		_select_card(visual)

func _on_card_focus(visual: CardVisual, active: bool) -> void:
	if is_instance_valid(visual.glow_node): visual.glow_node.modulate.a = 1.0 if active else 0.0

func _select_card(visual: CardVisual) -> void:
	if selected_card or _navigation_started or deciding: return
	if Green.green():
		var combat=get_parent()
		while combat and not combat.has_method("save_combat_state"): combat=combat.get_parent()
		if not combat: return
		var price:=8 if visual.get_index()==3 else 0
		if price>combat.sanity_manager.current_sanity:
			reward_status.show()
			reward_status.text="Eco · Necesitas 8 de cordura para elegir la cuarta carta."
			return
		deciding=true
		AudioManager.cue_162("elegir")
		var index:int=await _choose_memory(visual.base_card_data,price)
		deciding=false
		if index==-2: return
		if price: combat.sanity_manager.change_sanity(-price)
		if index>=0: RunState.current_deck.remove_at(index)
	selected_card = visual.base_card_data
	AudioManager.cue_162("robo")
	reward_selected.emit(selected_card)
	for other in cards_container.get_children():
		other.modulate.a = 1.0 if other == visual else 0.4
	reward_status.show()
	reward_status.text = "Añadida al mazo: " + selected_card.card_name
	continue_btn.show()
	skip_btn.hide()
	continue_btn.grab_focus()

func _choose_memory(card:CardData,price:int)->int:
	var overlay:=CanvasLayer.new()
	overlay.name="MemoryChoice"
	overlay.layer=140
	add_child(overlay)
	var shade:=ColorRect.new()
	overlay.add_child(shade)
	shade.color=Color("#080609ee")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	center.add_child(panel)
	Journal.frame(panel,46)
	var box:=VBoxContainer.new()
	panel.add_child(box)
	box.theme=RitualDesign.get_theme()
	box.custom_minimum_size.x=650
	box.add_child(RitualDesign.label("ANILLO VERDE    ·    RECOMPENSA",16,RitualDesign.MUTED))
	box.grow_horizontal=Control.GROW_DIRECTION_BOTH
	box.grow_vertical=Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation",14)
	box.add_child(RitualDesign.label(card.card_name+("   ·   Eco −8 cordura" if price else ""),38,RitualDesign.GOLD,true))
	var options:=OptionButton.new()
	options.add_item("Añadir sin sustituir")
	options.custom_minimum_size.y=54
	preload("res://scripts/ui/ritual/metal.gd").button(options)
	var indices:=[-1]
	var seen:=[]
	for i in RunState.current_deck.size():
		var old:=RunState.current_deck[i]
		if old.id=="bv_ofrenda" or old.id in seen: continue
		seen.append(old.id)
		options.add_item("Sustituir "+old.card_name)
		indices.append(i)
	options.get_popup().add_theme_font_size_override("font_size",21)
	options.custom_minimum_size.y=58
	options.add_theme_font_size_override("font_size",22)
	box.add_child(options)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	box.add_child(row)
	for text in ["Confirmar","Volver"]:
		var b:=Button.new()
		b.text=text
		preload("res://scripts/ui/ritual/metal.gd").button(b,text=="Confirmar")
		b.custom_minimum_size.y=52
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(b)
		b.pressed.connect(func(): memory_choice.emit(indices[options.selected] if b.text=="Confirmar" else -2))
	options.grab_focus()
	var pick:int=await memory_choice
	overlay.queue_free()
	return pick

func _show() -> void:
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	await get_tree().process_frame
	if not is_inside_tree() or not is_visible_in_tree() or _navigation_started: return
	if continue_btn.visible: continue_btn.grab_focus()
	elif restart_btn.visible: restart_btn.grab_focus()
	elif skip_btn.visible:
		var choices:=cards_container.get_children().filter(func(n):return n is CardVisual and not n.is_queued_for_deletion())
		if choices.is_empty():skip_btn.grab_focus()
		else:choices[0].grab_focus()

func _begin_navigation() -> bool:
	if deciding or _navigation_started: return false
	_navigation_started = true
	for button in [continue_btn, skip_btn, restart_btn]: button.disabled = true
	return true

func _on_continue_button_pressed() -> void:
	if _begin_navigation(): continue_pressed.emit()
func _on_skip_button_pressed() -> void:
	if _begin_navigation(): skip_pressed.emit()
func _on_restart_button_pressed() -> void:
	if _begin_navigation(): restart_pressed.emit()
