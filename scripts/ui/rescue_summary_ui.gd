class_name RescueSummaryUI
extends ColorRect

signal closed

const SKY = preload("res://scripts/ui/ritual/firmamento.gd")
const CARD = preload("res://scenes/cards/card_visual.tscn")
const PAGE := 4
const GOLD := RitualDesign.GOLD
@onready var panel: Panel = $Panel
@onready var close_btn: Button = %CloseButton
@onready var eyebrow := _line(46, 21, GOLD)
@onready var title := _line(86, 56, RitualDesign.IVORY, true)
@onready var feat := _line(164, 26, RitualDesign.MUTED, true)
@onready var caption := _line(217, 22, GOLD)
@onready var counter := _line(705, 21, GOLD)
@onready var hints := _line(849, 21, RitualDesign.IVORY)
var _queue: Array[Dictionary]
var _cards: Array[CardData]
var _slots: Array[Button]
var _index := 0
var _selected := 0
var _marker := RitualDesign.label("✦", 23, GOLD)
var _zoom: ColorRect
var _left: Button
var _right: Button
var _axes := Vector2.ZERO
var _pad := -1

func _line(y: int, px: int, tone: Color, serif := false) -> Label:
	var label := RitualDesign.label("", px, tone, serif)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(40, y)
	label.size.x = 1480
	panel.add_child(label)
	return label

func _ready() -> void:
	hide()
	panel.add_theme_stylebox_override("panel", RitualDesign.reading_panel(GOLD, 0))
	SKY.mount(panel, 100)
	panel.add_child(_marker)
	close_btn.pressed.connect(_advance)
	close_btn.focus_entered.connect(_help)
	_style(close_btn)
	_left = _arrow(-1)
	_right = _arrow(1)
	_zoom = ColorRect.new()
	add_child(_zoom)
	_zoom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zoom.color = Color("06050bea")
	_zoom.hide()
	_zoom.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed: _inspect()
	)

func _style(btn: Button) -> void:
	btn.add_theme_font_override("font", RitualDesign.heading_font())
	btn.add_theme_font_size_override("font_size", 29)
	btn.add_theme_color_override("font_color", RitualDesign.IVORY)
	for state in ["normal", "hover", "pressed", "focus"]:
		var lit: bool = state != "normal"
		btn.add_theme_stylebox_override(state, RitualDesign.box(Color("382919") if lit else Color("17141b"), GOLD if lit else RitualDesign.BRONZE, 2 if lit else 1, 0))

func _arrow(direction: int) -> Button:
	var btn := Button.new()
	panel.add_child(btn)
	btn.position = Vector2(26 if direction < 0 else 1474, 442)
	btn.size = Vector2(60, 72)
	btn.text = "‹" if direction < 0 else "›"
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(_move.bind(direction))
	_style(btn)
	return btn

func show_summary(achievements: Array[Dictionary]) -> void:
	if achievements.is_empty():
		closed.emit()
		return
	_queue = achievements
	_index = 0
	_axes = Vector2.ZERO
	var devices := Input.get_connected_joypads()
	_pad = devices[0] if devices.size() else -1
	show()
	_display_current()

func _display_current() -> void:
	var ach := _queue[_index]
	eyebrow.text = "✦    LEGADO DE CLEA     /     LOGRO %d DE %d    ✦" % [_index + 1, _queue.size()]
	title.text = ach.title
	feat.text = ach.feat
	_cards.clear()
	for id in ach.unlocked_cards:
		var data = CardPoolManager.get_card(id)
		if data:
			# Copia de presentación. El catálogo y las cartas del mazo no cambian.
			var preview: CardData = data.duplicate()
			preview.folio_face = true
			_cards.append(preview)
	caption.text = "Cartas desbloqueadas para futuras expediciones" if _cards.size() else "Logro registrado"
	close_btn.text = "Volver al menú" if _index + 1 == _queue.size() else "Siguiente logro"
	_selected = 0
	_page()

func _card(parent: Control, idx: int, detail: bool) -> void:
	var card: CardVisual = CARD.instantiate()
	parent.add_child(card)
	card.card_data = _cards[idx]
	card.view_mode = CardVisual.ViewMode.DETAIL if detail else CardVisual.ViewMode.REWARD
	card.pivot_offset = Vector2.ZERO
	card.scale = Vector2.ONE * minf(parent.size.x / card.size.x, parent.size.y / card.size.y)
	card.position = (parent.size - card.size * card.scale) / 2
	card.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	card.focus_mode = Control.FOCUS_NONE

func _page() -> void:
	for slot in _slots:
		panel.remove_child(slot)
		slot.queue_free()
	_slots.clear()
	var start := _selected - _selected % PAGE
	var count := mini(PAGE, _cards.size() - start)
	for i in count:
		var slot := Button.new()
		panel.add_child(slot)
		_slots.append(slot)
		slot.size = Vector2(312, 424)
		slot.position = Vector2(624 + (i - (count - 1) * 0.5) * 338, 273)
		slot.focus_mode = Control.FOCUS_ALL
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal","hover","pressed","focus"]:
			slot.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_card(slot, start + i, false)
		slot.focus_entered.connect(_highlight.bind(start + i))
		slot.mouse_entered.connect(slot.grab_focus)
		slot.pressed.connect(_inspect)
	_left.visible = count > 1 or start > 0
	_right.visible = _left.visible
	if count: _slots[_selected % PAGE].grab_focus()
	else: close_btn.grab_focus()
	_highlight(_selected)

func _highlight(idx: int) -> void:
	_selected = idx
	for i in _slots.size():
		var active := i == idx % PAGE
		_slots[i].position.y = 261 if active else 273
		_slots[i].modulate = Color.WHITE if active else Color("c1b8b1")
	counter.text = "—     %d   /   %d     —" % [idx + 1, _cards.size()] if _cards.size() else ""
	_help()

func _help() -> void:
	_marker.visible = not close_btn.has_focus() and not _slots.is_empty()
	if _marker.visible:
		_marker.position = Vector2(_slots[_selected % PAGE].position.x + 145, 680)
	var device := Input.get_joy_name(_pad).to_lower() if _pad >= 0 else ""
	var accept := "Intro" if _pad < 0 else "A"
	var back := "Esc" if _pad < 0 else "B"
	if "dual" in device or "playstation" in device or "ps5" in device:
		accept = "×"
		back = "○"
	elif "switch" in device or "nyxi" in device or "nintendo" in device:
		accept = "B"
		back = "A"
	hints.text = "←  →    Cartas          %s    Ampliar          ↓    Continuar          %s    %s" % [accept, back, close_btn.text] if _cards.size() else accept + "    " + close_btn.text
	if close_btn.has_focus() and _cards.size():
		hints.text = "↑    Volver a las cartas          %s    %s" % [accept, close_btn.text]

func _move(delta: int) -> void:
	if _cards.is_empty(): return
	var next := posmod(_selected + delta, _cards.size())
	var refresh := next / PAGE != _selected / PAGE
	_selected = next
	if refresh: _page()
	else: _slots[next % PAGE].grab_focus()
	if _zoom.visible: _detail()

func _detail() -> void:
	for child in _zoom.get_children(): child.queue_free()
	var frame := Control.new()
	_zoom.add_child(frame)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size = Vector2(640, 896)
	frame.position = (_zoom.size - frame.size) / 2
	_card(frame, _selected, true)
	var label := RitualDesign.label("←  →     Cambiar carta         ·         Pulsar de nuevo para volver", 23)
	_zoom.add_child(label)
	label.size.x = _zoom.size.x
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position.y = frame.position.y + 920

func _inspect() -> void:
	if _cards.is_empty(): return
	_zoom.visible = not _zoom.visible
	if _zoom.visible: _detail()
	else: _slots[_selected % PAGE].grab_focus()

func _advance() -> void:
	if _zoom.visible:
		_inspect()
		return
	_index += 1
	if _index < _queue.size(): _display_current()
	else:
		hide()
		closed.emit()

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	var key := -1
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if e is InputEventJoypadButton:
			if not e.pressed: return
			key = e.button_index
		else:
			if e.axis not in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]: return
			if absf(e.axis_value) < .32: _axes[e.axis] = 0
			if absf(e.axis_value) < .62 or _axes[e.axis] == signf(e.axis_value): return
			_axes[e.axis] = signf(e.axis_value)
			if e.axis == JOY_AXIS_LEFT_X: key = JOY_BUTTON_DPAD_LEFT if e.axis_value < 0 else JOY_BUTTON_DPAD_RIGHT
			else: key = JOY_BUTTON_DPAD_UP if e.axis_value < 0 else JOY_BUTTON_DPAD_DOWN
		_pad = e.device
	elif e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo: return
		_pad = -1
		key = {KEY_LEFT:JOY_BUTTON_DPAD_LEFT,KEY_RIGHT:JOY_BUTTON_DPAD_RIGHT,KEY_DOWN:JOY_BUTTON_DPAD_DOWN,KEY_UP:JOY_BUTTON_DPAD_UP,KEY_ENTER:JOY_BUTTON_A,KEY_SPACE:JOY_BUTTON_A,KEY_ESCAPE:JOY_BUTTON_B}.get(e.keycode,-1)
	else: return
	_help()
	match key:
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER: _move(-1)
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER: _move(1)
		JOY_BUTTON_DPAD_DOWN:
			if not _zoom.visible: close_btn.grab_focus()
		JOY_BUTTON_DPAD_UP:
			if _slots.size(): _slots[_selected % PAGE].grab_focus()
		JOY_BUTTON_B: _advance()
		JOY_BUTTON_X: _inspect()
		JOY_BUTTON_A:
			if close_btn.has_focus(): _advance()
			else: _inspect()
