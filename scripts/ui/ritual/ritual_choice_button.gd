class_name RitualChoiceButton
extends Button
## Fila de elección legible con consecuencia persistente, cursor y teclado equivalentes.
var _copy: VBoxContainer
var _number: Label
var _body: Label
var _hint: Label
var _last_width: float = -1.0

func setup(title: String, consequence: String, index: String, danger: bool = false) -> void:
	theme_type_variation = "RitualDanger" if danger else "RitualChoice"
	custom_minimum_size.y = 82
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	tooltip_text = title + "\n" + consequence
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side, 18)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side, 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	_number = RitualDesign.label(index, 16, RitualDesign.BLOOD if danger else RitualDesign.GOLD)
	_number.custom_minimum_size.x = 26
	row.add_child(_number)
	_copy = VBoxContainer.new()
	_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_copy.add_theme_constant_override("separation", 5)
	_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_copy)
	_body = RitualDesign.label(title, 19)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_copy.add_child(_body)
	_hint = RitualDesign.label(consequence, 15, RitualDesign.BLOOD if danger else RitualDesign.MUTED)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.visible = not consequence.is_empty()
	_copy.add_child(_hint)
	resized.connect(_fit_height)
	_copy.minimum_size_changed.connect(_fit_height)
	mouse_entered.connect(_highlight.bind(true))
	mouse_exited.connect(_highlight.bind(false))
	focus_entered.connect(_highlight.bind(true))
	focus_exited.connect(_highlight.bind(false))

func recursos(efectos:Dictionary):
	var iconos=[]
	if efectos.has("hp") or efectos.has("max_hp"):iconos.append("vida")
	if efectos.has("sanity") or efectos.has("max_sanity"):iconos.append("cordura")
	if efectos.has("gold"):iconos.append("oro")
	if iconos.is_empty():return
	var nota:=_hint.text.to_lower()
	iconos.sort_custom(func(a,b):return nota.find(a)<nota.find(b))
	_number.hide()
	var fila:=VBoxContainer.new()
	fila.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fila.alignment=BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation",4)
	_number.get_parent().add_child(fila)
	_number.get_parent().move_child(fila,0)
	for clave in iconos:
		preload("res://scripts/ui/ritual/pulso.gd").montar(fila,clave,30 if iconos.size()==1 else 22)

func _fit_height() -> void:
	if _copy: custom_minimum_size.y = maxf(82.0, _copy.get_combined_minimum_size().y + 24.0)

func _highlight(active: bool) -> void:
	if disabled: return
	_body.modulate = Color("#FFF2C9") if active or has_focus() else Color.WHITE
