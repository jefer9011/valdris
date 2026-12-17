extends Control
signal node_selected(node_data: MapNodeData)
signal node_focused(node_data: MapNodeData)
signal node_unfocused(node_data: MapNodeData)
var node_data: MapNodeData
var selected := false
var controller:Node
var hovered := false
var glow := 0.0
var _hover_tween: Tween
@onready var button: Button = $Button
@onready var glyph: TextureRect = $Glyph
@onready var caption: Label = $Caption
@onready var state_label: Label = $State

func _ready() -> void:
	theme = RitualDesign.get_theme()
	button.focus_entered.connect(_on_button_mouse_entered.bind(true))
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
	if node_data.visual_symbol=="?":color=RitualDesign.GOLD
	glyph.self_modulate = color.lightened(.25) if node_data.is_available else Color("b9b5ce")
	caption.add_theme_color_override("font_color",RitualDesign.IVORY if node_data.is_available else (Color("#decea9") if preload("res://scripts/map/verde.gd").green() else RitualDesign.MUTED.darkened(.25)))
	state_label.text = "AQUÍ" if selected else ("✦" if node_data.is_visited else ("✧" if node_data.is_available else ""))
	state_label.add_theme_color_override("font_color",RitualDesign.GOLD)
	queue_redraw()

func _draw() -> void:
	if not node_data: return
	var center := Vector2(60,48)
	var active:=node_data.is_available and not node_data.is_visited
	var lit:=button.has_focus() or hovered
	var gold:=Color("ffda89")
	var edge:=gold if lit or selected else (Color("8ddefa") if active else Color("877e98"))
	draw_circle(center,38,Color("090815ec"),true,-1,true)
	draw_arc(center,36,0,TAU,64,edge,1.5,true)
	for i in 4:
		var angle:=i*PI/2.
		draw_arc(center,40,angle+.13,angle+1.44,18,Color(edge,.58),1.,true)
		preload("res://scripts/ui/ritual/astro41.gd").star(self,center+Vector2.from_angle(angle)*40,5 if lit else 3,edge)
	if active or lit:
		draw_arc(center,38,0,TAU,64,Color(edge,.13),11,true)
		draw_arc(center,32,0,TAU,64,Color(edge,.65),1.,true)
	if button.has_focus():
		preload("res://scripts/ui/ritual/astro41.gd").star(self,center-Vector2(0,49),9,gold)

func _draw_focus() -> void:
	queue_redraw()

func _on_button_pressed() -> void:
	if node_data.is_available and not node_data.is_visited: node_selected.emit(node_data)
	else: node_focused.emit(node_data)

func _on_button_mouse_entered(from_focus:=false) -> void:
	if not from_focus and controller and controller.pad>=0:return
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
