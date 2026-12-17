class_name RefugeUI
extends Control
signal finished
signal save_exit_requested
var hearth: RefugeHearth
var choices: VBoxContainer
var title: Label
var body: Label
var status: Label
var page_title: Label
var current_stats: Label
var heal_button: Button
var sanity_button: Button
var remove_button: Button
var confirm_button: Button
var selected_card: CardData
var _resolved := false
var _closing := false
var _fade: Tween
var _action_buttons: Array[Button] = []
var content: VBoxContainer

func _ready() -> void:
	theme = RitualDesign.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	AudioManager.set_context("map")
	show_choices()
	modulate.a = 0
	create_tween().tween_property(self,"modulate:a",1,.3)

func _build() -> void:
	var background := ColorRect.new();add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color("#0C100E");background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new();add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,100)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,72)
	var panel := PanelContainer.new();margin.add_child(panel)
	var row := HBoxContainer.new();row.add_theme_constant_override("separation",50);panel.add_child(row)
	var left := VBoxContainer.new();left.custom_minimum_size.x = 560;row.add_child(left)
	left.add_theme_constant_override("separation",16)
	left.add_child(RitualDesign.label("PUESTO DE EXPEDICIÓN",14,RitualDesign.GOLD))
	left.add_child(RitualDesign.label("El refugio",46,RitualDesign.IVORY,true))
	hearth = RefugeHearth.new();hearth.custom_minimum_size = Vector2(560,490)
	hearth.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hearth.sanity = RunState.player_current_sanity
	hearth.motion_enabled = MapRitualDesign.motion_enabled
	left.add_child(hearth)
	var flavor := RitualDesign.label(_flavor(),20,RitualDesign.MUTED,true)
	flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(flavor)
	var right_scroll := ScrollContainer.new();right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL;row.add_child(right_scroll)
	content = VBoxContainer.new();content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",18);right_scroll.add_child(content)
	current_stats = RitualDesign.label("",18,RitualDesign.GOLD);content.add_child(current_stats)
	page_title = RitualDesign.label("Una pausa entre las ruinas",34,RitualDesign.IVORY,true)
	page_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;content.add_child(page_title)
	body = RitualDesign.label("Puedes realizar una acción antes de continuar. La otra oportunidad se pierde al partir.",18,RitualDesign.MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;content.add_child(body)
	choices = VBoxContainer.new();choices.add_theme_constant_override("separation",14);content.add_child(choices)
	status = RitualDesign.label("",17,RitualDesign.GOLD);status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;content.add_child(status)

func _flavor() -> String:
	if RunState.player_current_sanity < 25: return "Las brasas se cierran cuando intentas contar sus ojos. El calor sigue siendo real."
	if RunState.player_current_sanity < 50: return "En la pared hay una sombra más que asientos alrededor del fuego."
	if RunState.player_current_sanity < 75: return "Alguien dejó las vendas dobladas. Nadie responde cuando das las gracias."
	return "Quedan ceniza, agua y vendas de otra expedición. Por un momento, el fuego solo es fuego."
func _clear() -> void:
	for child in choices.get_children(): choices.remove_child(child);child.queue_free()
	_action_buttons.clear();status.text = ""
func _choice(label: String,hint: String,number: String,action: Callable) -> Button:
	var button := RitualChoiceButton.new()
	choices.add_child(button);button.setup(label,hint,number)
	button.tooltip_text = ""
	button.pressed.connect(action)
	_action_buttons.append(button)
	return button
func _simple(label: String,action: Callable) -> Button:
	var button := MapRitualDesign.button(label)
	choices.add_child(button);button.pressed.connect(action);_action_buttons.append(button)
	return button
func _focus_first() -> void:
	var eligible: Array[Button] = []
	for button in _action_buttons:
		if not button.disabled: eligible.append(button)
	for i in eligible.size():
		eligible[i].focus_next = eligible[i].get_path_to(eligible[(i+1)%eligible.size()])
		eligible[i].focus_previous = eligible[i].get_path_to(eligible[(i+eligible.size()-1)%eligible.size()])
	if not eligible.is_empty(): eligible[0].grab_focus()
func show_choices() -> void:
	if _resolved or _closing: return
	selected_card = null;_clear()
	page_title.text = "Una pausa entre las ruinas"
	body.text = "Elige una acción. Puedes curar tus heridas, recobrar el aliento o aligerar tu mazo."
	current_stats.text = "VIDA %d/%d    ·    CORDURA %d/%d" % [RunState.player_current_health,RunState.player_max_health,RunState.player_current_sanity,RunState.player_max_sanity]
	var heal_text := "Recupera %d de vida · 25 %% de tu vida máxima." % RestRules.healing()
	if RunState.letania:
		heal_text = "Recupera %d de vida." % RestRules.healing()
		if RunState.pacto_grano: heal_text += " El pacto limita la cura a 11."
	heal_button = _choice("Restañar las heridas",heal_text,"I",func(): resolve("heal"))
	heal_button.disabled = RestRules.healing() == 0
	sanity_button = _choice("Recobrar el aliento","Recupera %d de cordura · Hasta %d puntos." % [RestRules.composure(),24 if RunState.letania else 15],"II",func(): resolve("sanity"))
	sanity_button.disabled = RestRules.composure() == 0
	remove_button = _choice("Abandonar una carga","Retira una carta normal. Conserva al menos 5 cartas; las maldiciones permanecen.","III",show_cards)
	remove_button.disabled = RestRules.eligible_cards().is_empty()
	_simple("CONTINUAR SIN DESCANSAR",func(): resolve("leave"))
	_simple("GUARDAR Y SALIR",_request_save_exit)
	_focus_first()
func show_cards() -> void:
	if _resolved or _closing: return
	_clear();page_title.text = "Abandonar una carga"
	body.text = "Elige una copia para retirarla del mazo durante esta expedición. Puedes volver sin gastar tu acción."
	var scroll := ScrollContainer.new();scroll.custom_minimum_size.y = 380
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;choices.add_child(scroll)
	var list := VBoxContainer.new();list.size_flags_horizontal = Control.SIZE_EXPAND_FILL;list.add_theme_constant_override("separation",10);scroll.add_child(list)
	for card in RestRules.eligible_cards():
		var button := RitualChoiceButton.new();list.add_child(button)
		button.setup(card.card_name,card.description,str(list.get_child_count()))
		button.tooltip_text = "";button.pressed.connect(_confirm_card.bind(card));_action_buttons.append(button)
	_simple("VOLVER A LAS OPCIONES",show_choices);_focus_first()
func _confirm_card(card: CardData) -> void:
	if _resolved or _closing: return
	selected_card = card;_clear();page_title.text = "Dejar atrás"
	body.text = "Retirarás una copia de «%s» de tu mazo. Esta será tu única acción en el refugio." % card.card_name
	confirm_button = _simple("CONFIRMAR RETIRO",func(): resolve("remove",selected_card))
	confirm_button.theme_type_variation = "RitualDanger"
	_simple("ELEGIR OTRA CARTA",show_cards)
	_simple("VOLVER A LAS OPCIONES",show_choices);_focus_first()
func resolve(action: String,card: CardData = null) -> void:
	if _resolved or _closing: return
	_resolved = true
	for button in _action_buttons: button.disabled = true
	var result := RestRules.resolve(action,card)
	if not result.ok:
		_resolved = false;show_choices();status.text = result.message;return
	AudioManager.play("button_click")
	_clear();page_title.text = "El camino continúa"
	body.text = result.message
	current_stats.text = "VIDA %d/%d    ·    CORDURA %d/%d" % [RunState.player_current_health,RunState.player_max_health,RunState.player_current_sanity,RunState.player_max_sanity]
	hearth.sanity = RunState.player_current_sanity;hearth.queue_redraw()
	_simple("RETOMAR EL CAMINO",close_refuge);_focus_first()
func close_refuge() -> void:
	if _closing or not _resolved: return
	_closing = true
	AudioManager.play("refuge_departure")
	for button in _action_buttons: button.disabled = true
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(self,"modulate:a",0,.4)
	_fade.chain().tween_callback(func():
		finished.emit();queue_free()
	)
func _request_save_exit() -> void:
	if _closing: return
	_closing = true
	AudioManager.play("refuge_departure")
	for button in _action_buttons: button.disabled = true
	save_exit_requested.emit()

func _input(event: InputEvent) -> void:
	if _closing or not event.is_action_pressed("ui_cancel"): return
	if _resolved: close_refuge()
	elif page_title.text != "Una pausa entre las ruinas": show_choices()
	else: status.text = "Elige una acción, continúa sin descansar o guarda para volver más tarde."
	get_viewport().set_input_as_handled()
