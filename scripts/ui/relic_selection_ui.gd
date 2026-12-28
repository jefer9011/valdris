extends CanvasLayer

signal relic_selected(relic: RelicData)
signal skip_pressed

const Pliego = preload("res://scripts/ui/ritual/pliego.gd")
const OPTION = preload("res://scripts/ui/components/relic_option_panel.gd")
const CLEA_GOLD := Color("ead0a1")
const CANVAS := Vector2(1920,1080)
var _background := ColorRect.new()
var _main_layout := Control.new()
var _title_lbl := Label.new()
var _relic_container := Control.new()
var _skip_btn := Button.new()
var _empty := Label.new()
var _relics_offered: Array[RelicData] = []
var _selected_relic: RelicData = null
var _decision_taken := false
var _hiding := false

var palanca := preload("res://scripts/ui/palanca_lectura.gd").new()

func _ready() -> void:
	add_child(palanca)
	visibility_changed.connect(palanca.parar)
	layer = 110
	visible = false
	_background.color = Color("090705")
	_background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_background)
	_main_layout.theme = RitualDesign.get_theme()
	_main_layout.size = CANVAS
	_main_layout.pivot_offset = CANVAS / 2
	_background.add_child(_main_layout)
	_background.resized.connect(_center)
	_center()
	var wood := TextureRect.new()
	wood.texture = preload("res://art/relics/retablo.png")
	wood.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wood.size = CANVAS
	_main_layout.add_child(wood)
	var border:=Control.new()
	border.mouse_filter=Control.MOUSE_FILTER_IGNORE
	border.position=Vector2(32,24)
	border.size=CANVAS-border.position*2
	_main_layout.add_child(border)
	Pliego.overlay(border,"frame","",Pliego.GOLD)
	var rule:=Control.new()
	rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rule.position=Vector2(600,105)
	rule.size=Vector2(720,14)
	_main_layout.add_child(rule)
	Pliego.overlay(rule,"rule","",Pliego.GOLD)
	_title_lbl.position = Vector2(0,40)
	_title_lbl.size = Vector2(1920,62)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", RitualDesign.heading_font())
	_title_lbl.add_theme_font_size_override("font_size", 46)
	_main_layout.add_child(_title_lbl)
	_main_layout.add_child(_relic_container)
	_relic_container.size = CANVAS
	_empty.text = "El relicario está vacío."
	_empty.position = Vector2(800,580)
	_empty.size = Vector2(320,60)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.add_theme_font_override("font",RitualDesign.heading_font())
	_empty.add_theme_font_size_override("font_size",26)
	_main_layout.add_child(_empty)
	_skip_btn.position = Vector2(788,969)
	_skip_btn.size = Vector2(344,58)
	OPTION.style_button(_skip_btn)
	_skip_btn.pressed.connect(_on_skip_pressed)
	_main_layout.add_child(_skip_btn)

func _center() -> void:
	_main_layout.position = (_background.size - CANVAS) / 2
	_main_layout.scale = Vector2.ONE * minf(_background.size.x / CANVAS.x, _background.size.y / CANVAS.y)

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

	_title_lbl.text = title_text.left(1)+title_text.substr(1).to_lower()
	_title_lbl.visible_ratio = 1.
	if MapRitualDesign.motion_enabled:
		_title_lbl.visible_ratio = 0.
		_title_lbl.create_tween().tween_property(_title_lbl,"visible_ratio",1.,.57).set_trans(Tween.TRANS_SINE)
	_title_lbl.add_theme_color_override("font_color", RitualDesign.BLOOD if is_madness else CLEA_GOLD)
	_skip_btn.text = "Huir de la tentación" if is_madness else "Rechazar la oferta"

	# Pool — 'offered' evita repetir la misma reliquia dentro de este modal
	var pool = RelicPoolManager
	var offered: Array = []
	var ring := source=="elite" and preload("res://scripts/map/verde.gd").green()
	var legacy:RelicData
	if ring:
		legacy = pool.green_legacy(RunState.current_deck,RunState.run_metrics.get("green_seed",0),RunState.last_visited_node_idx)
	for i in range(3):
		var relic = pool.get_random_relic(offered)
		if relic == null: break
		offered.append(relic)
	if legacy:
		offered.push_front(legacy)
		offered.resize(mini(3,offered.size()))
	# Centros de los arcos en el retablo. Con dos piezas queda libre el central.
	var slots := [456,960,1464]
	if offered.size()==2: slots = [456,1464]
	elif offered.size()==1: slots = [960]
	for i in offered.size():
		var item:RelicData = offered[i]
		_relics_offered.append(item)
		var panel := OPTION.new()
		panel.position = Vector2(slots[i]-170,312)
		_relic_container.add_child(panel)
		panel.setup(item)
		panel.selected.connect(_on_relic_selected.bind(item))
	_empty.visible = offered.is_empty()
	_background.modulate.a = 0.
	visible = true
	if offered.is_empty():preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(_skip_btn)
	else:preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(_relic_container.get_child(0)._select_btn)
	create_tween().tween_property(_background,"modulate:a",1.,.42).set_trans(Tween.TRANS_SINE)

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
	palanca.parar()
	if _hiding: return
	_hiding = true
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_background, "modulate:a", 0.0, 0.3)
	await tween.finished
	visible = false

func _claim_decision() -> bool:
	if _decision_taken or not visible: return false
	palanca.parar()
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
	if palanca.entrada(event, null, _relic_container): return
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
