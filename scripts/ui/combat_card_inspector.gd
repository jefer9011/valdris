extends Node
## Visor compartido por la mano, las pilas y las recompensas de combate.
## La identidad de cada ejemplar es su nodo, incluso si comparte el recurso.

var ui: CombatUI
var cards: Array[CardVisual] = []
var index := -1
var temporary := false
var _previous_focus: Control
var _fade: Tween
const CARD := preload("res://scenes/cards/card_visual.tscn")

func setup(combat_ui: CombatUI) -> void:
	ui = combat_ui
	ui.detail_prev_btn.pressed.connect(step.bind(-1))
	ui.detail_next_btn.pressed.connect(step.bind(1))
	ui.detail_overlay.gui_input.connect(_on_backdrop)
	ui.detail_prev_btn.offset_left = -620
	ui.detail_prev_btn.offset_right = -540
	ui.detail_next_btn.offset_left = 540
	ui.detail_next_btn.offset_right = 620
	set_process_input(false)

func open(source: CardVisual, transient := false) -> void:
	if ui.detail_overlay.visible or not source.is_visible_in_tree(): return
	cards.clear()
	for child in source.get_parent().get_children():
		if child is CardVisual and child.visible and child.card_data and not child.is_leaving and not child.is_queued_for_deletion():
			cards.append(child)
	index = cards.find(source)
	if index < 0: return
	temporary = transient
	_previous_focus = get_viewport().gui_get_focus_owner()
	if is_instance_valid(_previous_focus): _previous_focus.release_focus()
	ui.detail_overlay.show()
	set_process_input(true)
	_render()
	ui.detail_overlay.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(ui.detail_overlay, "modulate:a", 1.0, 0.12)

func step(direction: int) -> void:
	if cards.is_empty(): return
	index = posmod(index + direction, cards.size())
	_render()

func _clear_row() -> void:
	var center := ui.detail_overlay.get_node("CenterContainer")
	for child in center.get_children():
		center.remove_child(child)
		child.queue_free()

func _render() -> void:
	var source := cards[index]
	if not is_instance_valid(source) or not source.is_visible_in_tree() or source.is_queued_for_deletion():
		close()
		return
	_clear_row()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.detail_overlay.get_node("CenterContainer").add_child(row)
	var art=source.base_card_data.art_texture if source.base_card_data else null
	if full_art and art:
		var image:=TextureRect.new()
		image.texture=art
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		var ratio:=float(art.get_width())/art.get_height()
		var h:=minf(810.,1040./ratio)
		image.custom_minimum_size=Vector2(h*ratio,h)
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://scripts/ui/ritual/arte41.gdshader")
		image.material=mat
		row.add_child(image)
		preload("res://scripts/ui/ritual/astro41.gd").mount(image,"painting")
	else:
		var detail: CardVisual = CARD.instantiate()
		row.add_child(detail)
		source.copy_for_inspection(detail)
		if source.base_card_data and source.base_card_data.id.begins_with("bv_"):
			preload("res://scripts/ui/ritual/astro41.gd").mount(detail,"detail").z_index=20
		var reading := CardReadingPanel.new()
		reading.custom_minimum_size = Vector2(480, 700)
		row.add_child(reading)
		reading.display(detail)
	var many := cards.size() > 1
	ui.detail_prev_btn.visible = many
	ui.detail_next_btn.visible = many
	var hint: Label = ui.detail_overlay.get_node("CloseLabel")
	hint.add_theme_color_override("font_color", RitualDesign.GOLD)
	hint.text = ("‹   %d / %d   ›     Flechas para recorrer     ·     " % [index + 1, cards.size()] if many else "")
	hint.text += "Suelta Z para cerrar" if temporary else "V  Arte / Carta    ·    Clic derecho o Esc para cerrar"

var full_art:=false

func toggle_art():
	full_art=not full_art
	_render()

func close() -> void:
	full_art=false
	if not ui.detail_overlay.visible: return
	if _fade and _fade.is_valid(): _fade.kill()
	set_process_input(false)
	ui.detail_overlay.hide()
	_clear_row()
	cards.clear()
	index = -1
	temporary = false
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()
	_previous_focus = null

func _on_backdrop(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		ui.detail_overlay.accept_event()
		close()

func _input(event: InputEvent) -> void:
	# Interceptar antes del foco de botones, del archivo y del menú de pausa.
	var right: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	var released: bool = temporary and event is InputEventKey and event.keycode == KEY_Z and not event.pressed
	if right or released or event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_left"):
		step(-1)
	elif event.is_action_pressed("ui_right"):
		step(1)
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V):
		toggle_art()
	else:
		return
	get_viewport().set_input_as_handled()
