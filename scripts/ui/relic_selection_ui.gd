extends CanvasLayer

## Modal para elegir entre 3 reliquias aleatorias.
## Aparece al vencer élites, eventos o jefes (fuera del combate).
## Señales:
signal relic_selected(relic: RelicData)
signal skip_pressed

var _background: ColorRect
var _main_layout: MarginContainer
var _title_lbl: RichTextLabel
var _relic_container: HBoxContainer
var _skip_btn: Button
var _skip_tip: Label

var _relics_offered: Array[RelicData] = []
var _selected_relic: RelicData = null
var _decision_taken: bool = false
var _hiding: bool = false

const CLEA_GOLD := Color(0.92, 0.76, 0.35, 1)

func _ready() -> void:
	layer = 110 # Por encima del DeckViewer si fuera necesario
	visible = false
	
	# Fondo Oscuro (Pantalla Completa)
	_background = ColorRect.new()
	_background.set_anchors_preset(Control.PRESET_FULL_RECT)
	_background.color = Color(0.025, 0.035, 0.03, 0.97)
	_background.modulate.a = 0
	add_child(_background)
	
	# Main Layout (Margins)
	_main_layout = MarginContainer.new()
	_main_layout.theme = RitualDesign.get_theme()
	_main_layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_layout.add_theme_constant_override("margin_left", 80)
	_main_layout.add_theme_constant_override("margin_top", 80)
	_main_layout.add_theme_constant_override("margin_right", 80)
	_main_layout.add_theme_constant_override("margin_bottom", 80)
	_main_layout.modulate.a = 0
	add_child(_main_layout)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 24)
	var center := CenterContainer.new()
	_main_layout.add_child(center)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 1200
	center.add_child(frame)
	var inset := MarginContainer.new()
	for side in ["left","right","top","bottom"]: inset.add_theme_constant_override("margin_"+side,24)
	frame.add_child(inset)
	inset.add_child(vbox)
	var trim := RitualOrnament.new()
	trim.compact = true
	if RunState.letania:
		trim.free()
		frame.add_theme_stylebox_override("panel",RitualDesign.reading_panel(RitualDesign.GOLD,15))
		_background.color=Color("08051196")
		preload("res://scripts/ui/ritual/firmamento.gd").mount(frame)
	else:frame.add_child(trim)
	
	# Header
	var header = VBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)
	
	_title_lbl = RichTextLabel.new()
	_title_lbl.bbcode_enabled = true
	_title_lbl.fit_content = true
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.add_theme_font_size_override("normal_font_size", 36)
	_title_lbl.add_theme_font_override("normal_font", RitualDesign.heading_font())
	_title_lbl.add_theme_color_override("default_color", CLEA_GOLD)
	header.add_child(_title_lbl)
	
	var sep_style = StyleBoxLine.new()
	sep_style.color = CLEA_GOLD
	sep_style.color.a = 0.3
	sep_style.thickness = 2
	
	var sep = HSeparator.new()
	sep.add_theme_stylebox_override("separator", sep_style)
	header.add_child(sep)
	
	# RelicContainer (Content)
	var content_center = CenterContainer.new()
	content_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(content_center)
	
	_relic_container = HBoxContainer.new()
	_relic_container.add_theme_constant_override("separation", 40)
	content_center.add_child(_relic_container)
	
	# Footer
	var footer = VBoxContainer.new()
	footer.add_theme_constant_override("separation", 15)
	vbox.add_child(footer)
	
	var sep2 = HSeparator.new()
	sep2.add_theme_stylebox_override("separator", sep_style)
	footer.add_child(sep2)
	
	_skip_btn = Button.new()
	_skip_btn.custom_minimum_size = Vector2(350, 56)
	_skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skip_btn.text = "Rechazar la oferta"
	_skip_btn.theme_type_variation = "RitualSecondary"
	_skip_btn.pressed.connect(_on_skip_pressed)
	footer.add_child(_skip_btn)
	if RunState.letania:preload("res://scripts/ui/ritual/journal.gd").link(_skip_btn)
	
	_skip_tip = Label.new()
	_skip_tip.add_theme_font_size_override("font_size", 13)
	_skip_tip.add_theme_color_override("font_color", RitualDesign.MUTED)
	_skip_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_tip.text = "El silencio del desierto es el único testigo."
	footer.add_child(_skip_tip)

## Muestra el modal con 3 reliquias aleatorias.
func show_modal(source: String = "elite") -> void:
	# Limpiar ofertas previas
	for child in _relic_container.get_children():
		_relic_container.remove_child(child)
		child.queue_free()
	_relics_offered.clear()
	_selected_relic = null
	_decision_taken = false
	_hiding = false
	_skip_btn.disabled = false
	
	var is_madness = RunState.player_current_sanity < 25
	var title_text = ""
	
	match source:
		"boss":
			title_text = "EL TRIUNFO DEL MARTIRIO" if is_madness else "RECOMPENSA DEL JEFE"
		"elite":
			title_text = "DESPOJOS DE LA BATALLA" if not is_madness else "DESPOJOS DE LA CARNICERÍA"
		"event":
			title_text = "UNA TENTACIÓN INESPERADA" if not is_madness else "UN REGALO DEL ABISMO"
		_:
			title_text = "ELIGE TU CARGA"

	if is_madness:
		_title_lbl.text = "[center]%s[/center]" % title_text
		_title_lbl.add_theme_color_override("default_color", RitualDesign.BLOOD)
		_skip_btn.text = "Huir de la tentación"
	else:
		_title_lbl.text = "[center]%s[/center]" % title_text
		_title_lbl.add_theme_color_override("default_color", CLEA_GOLD)
		_skip_btn.text = "Rechazar la oferta"
	
	# Pool — 'offered' evita repetir la misma reliquia dentro de este modal
	var pool = RelicPoolManager
	var offered: Array = []
	var ring := source=="elite" and preload("res://scripts/map/verde.gd").green()
	var legacy:RelicData
	if ring:
		legacy = pool.green_legacy(RunState.current_deck,RunState.run_metrics.get("green_seed",0),RunState.last_visited_node_idx)
	_skip_tip.text = "Puedes dejar las reliquias en el altar y conservar tu camino." if ring else "El silencio del desierto es el único testigo."
	for i in range(3):
		var relic = pool.get_random_relic(offered)
		if relic == null: break
		offered.append(relic)
	if legacy:
		offered.push_front(legacy)
		offered.resize(mini(3,offered.size()))
	for item in offered:
		_relics_offered.append(item)
		_add_relic_option(item)

	visible = true
	if offered.is_empty():_skip_btn.grab_focus()
	else:_relic_container.get_child(0)._select_btn.grab_focus()
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(_background, "modulate:a", 1.0, 0.4)
	tween.tween_property(_main_layout, "modulate:a", 1.0, 0.4)
	
	_main_layout.scale = Vector2(0.98, 0.98)
	_main_layout.pivot_offset = get_viewport().get_visible_rect().size / 2
	tween.tween_property(_main_layout, "scale", Vector2.ONE, 0.5)

func _add_relic_option(relic: RelicData) -> void:
	var panel = PanelContainer.new()
	panel.set_script(preload("res://scripts/ui/components/relic_option_panel.gd"))
	_relic_container.add_child(panel)
	panel.setup(relic)
	panel.selected.connect(_on_relic_selected.bind(relic))

func _on_relic_selected(relic: RelicData) -> void:
	if not _relics_offered.has(relic) or not _claim_decision(): return
	_selected_relic = relic
	relic_selected.emit(relic)
	
	for child in _relic_container.get_children():
		if child.has_method("is_selected") and not child.is_selected(relic):
			create_tween().tween_property(child, "modulate:a", 0.05, 0.3)
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	await get_tree().create_timer(0.6).timeout
	hide_modal()

func hide_modal() -> void:
	if _hiding: return
	_hiding = true
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_background, "modulate:a", 0.0, 0.3)
	tween.tween_property(_main_layout, "modulate:a", 0.0, 0.3)
	await tween.finished
	visible = false

func _claim_decision() -> bool:
	if _decision_taken or not visible: return false
	_decision_taken = true
	_skip_btn.disabled = true
	for button in _relic_container.find_children("*","Button",true,false): button.disabled = true
	return true

func _on_skip_pressed() -> void:
	if not _claim_decision(): return
	skip_pressed.emit()
	hide_modal()

func _input(event:InputEvent)->void:
	if not visible or _hiding or _decision_taken:return
	if not event is InputEventJoypadButton or not event.pressed:return
	var buttons:Array=_relic_container.get_children().map(func(panel):return panel._select_btn)
	if buttons.is_empty():return
	var focus:=get_viewport().gui_get_focus_owner()
	var index:=buttons.find(focus)
	match event.button_index:
		JOY_BUTTON_DPAD_LEFT:buttons[posmod(index-1,buttons.size())].grab_focus()
		JOY_BUTTON_DPAD_RIGHT:buttons[(index+1)%buttons.size()].grab_focus()
		JOY_BUTTON_DPAD_DOWN:_skip_btn.grab_focus()
		JOY_BUTTON_DPAD_UP:buttons[maxi(0,index)].grab_focus()
		JOY_BUTTON_A:
			if index<0 and focus!=_skip_btn:return
			if not focus.disabled:focus.pressed.emit()
		_:return
	get_viewport().set_input_as_handled()
