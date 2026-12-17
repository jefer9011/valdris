extends Control
signal node_selected(node_data: MapNodeData)
signal node_focused(node_data: MapNodeData)
signal node_unfocused(node_data: MapNodeData)
var node_data: MapNodeData
var selected := false
var hovered := false
var glow := 0.0
var _hover_tween: Tween
@onready var button: Button = $Button
@onready var glyph: TextureRect = $Glyph
@onready var caption: Label = $Caption
@onready var state_label: Label = $State

func _ready() -> void:
	theme = RitualDesign.get_theme()
	button.focus_entered.connect(_on_button_mouse_entered)
	button.focus_exited.connect(_on_button_mouse_exited)
	button.draw.connect(_draw_focus)
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())

func setup(data: MapNodeData) -> void:
	node_data = data
	glyph.texture = MapRitualDesign.ICONS[data.type]
	caption.text = MapRitualDesign.caption(data.type)
	if preload("res://scripts/map/verde.gd").green():
		for label in [caption,state_label]:
			label.add_theme_constant_override("outline_size",6)
			label.add_theme_color_override("font_outline_color",Color("#140f0b"))
	button.accessibility_name = MapRitualDesign.title(data.type)
	update_visuals()

func is_visible_for_sanity(sanity: int) -> bool:
	return sanity >= node_data.sanity_requirement_min and sanity <= node_data.sanity_requirement_max

func update_visuals() -> void:
	# Un destino futuro puede inspeccionarse; el controlador valida antes de viajar.
	button.disabled = false
	button.focus_mode = Control.FOCUS_ALL if node_data.is_available and not node_data.is_visited else Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if node_data.is_available and not node_data.is_visited else Control.CURSOR_HELP
	var color := MapRitualDesign.accent(node_data.type)
	glyph.self_modulate = color if node_data.is_available else RitualDesign.MUTED.darkened(.3)
	caption.add_theme_color_override("font_color",RitualDesign.IVORY if node_data.is_available else (Color("#decea9") if preload("res://scripts/map/verde.gd").green() else RitualDesign.MUTED.darkened(.25)))
	state_label.text = "AQUÍ" if selected else ("RECORRIDO" if node_data.is_visited else ("ELEGIR" if node_data.is_available else ""))
	state_label.add_theme_color_override("font_color",RitualDesign.GOLD)
	queue_redraw()

func _draw() -> void:
	if not node_data: return
	var center := Vector2(60,48)
	var outline := RitualDesign.BRONZE.darkened(.25)
	if node_data.is_available or selected: outline = MapRitualDesign.accent(node_data.type)
	if hovered: outline = RitualDesign.GOLD
	if node_data.is_available and not node_data.is_visited:
		draw_circle(center,46,Color(outline,.055 + glow*.06))
		draw_arc(center,45,0,TAU,48,Color(outline,.35 + glow*.35),1,true)
	var points := PackedVector2Array()
	for i in 8: points.append(center+Vector2.from_angle(TAU*i/8+PI/8)*37)
	draw_colored_polygon(points,RitualDesign.STONE if node_data.is_available else RitualDesign.INK)
	points.append(points[0])
	draw_polyline(points,outline,2 if node_data.is_available or selected or hovered else 1,true)
	if selected:
		draw_circle(center+Vector2(0,-48),3,RitualDesign.GOLD)
	if node_data.is_visited:
		draw_line(center+Vector2(18,22),center+Vector2(23,27),RitualDesign.GOLD,2,true)
		draw_line(center+Vector2(23,27),center+Vector2(33,16),RitualDesign.GOLD,2,true)

func _draw_focus() -> void:
	if button.has_focus():
		button.draw_style_box(theme.get_stylebox("focus","RitualChoice"),Rect2(Vector2(2,2),button.size-Vector2(4,4)))

func _on_button_pressed() -> void:
	if node_data.is_available and not node_data.is_visited: node_selected.emit(node_data)
	else: node_focused.emit(node_data)

func _on_button_mouse_entered() -> void:
	hovered = true
	if _hover_tween: _hover_tween.kill()
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.tween_property(self,"glow",1.0,.15)
	_hover_tween.tween_property(glyph,"scale",Vector2(1.08,1.08),.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_method(func(_v): queue_redraw(),0.0,1.0,.15)
	node_focused.emit(node_data)
	queue_redraw()

func _on_button_mouse_exited() -> void:
	if button.has_focus() or Rect2(Vector2.ZERO,size).has_point(get_local_mouse_position()): return
	hovered = false
	if _hover_tween: _hover_tween.kill()
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.tween_property(self,"glow",0.0,.12)
	_hover_tween.tween_property(glyph,"scale",Vector2.ONE,.12)
	_hover_tween.tween_method(func(_v): queue_redraw(),0.0,1.0,.12)
	node_unfocused.emit(node_data)
	queue_redraw()
