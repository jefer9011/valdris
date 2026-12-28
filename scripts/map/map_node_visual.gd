extends Control
signal node_selected(node_data: MapNodeData)
signal node_focused(node_data: MapNodeData)
signal node_unfocused(node_data: MapNodeData)
var node_data: MapNodeData
var selected := false
var cerrada := false
var miniatura := false
var destacada := false
var vitrina
var categoria := ""
const Mirada=preload("res://scripts/map/mirada_jefe.gd")
var ojo:Mirada

func montar_3d(banco) -> void:
	vitrina=banco
	categoria=banco.marca(node_data)
	if node_data.target_enemy=="res://resources/umbral/bailarin.tres":
		glyph.texture=preload("res://art/mapa/carcosa/ojo_jefe.res")
		glyph.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		glyph.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glyph.size=Vector2(110,110)
		glyph.position=Vector2(5,-3)
		glyph.pivot_offset=Vector2(55,50)
		ojo=Mirada.new()
		add_child(ojo)
		glyph.material=ojo.material
		glyph.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not banco.textura(categoria):
		caption.position=Vector2(-7,115 if ojo else 93)
		caption.size=Vector2(134,28)
		state_label.position.y=145 if ojo else 123
		update_visuals()
		return
	miniatura=true
	var lado:float={"B":144.,"E":166.,"R":106.,"T":108.,"A":107.}[categoria]
	glyph.position=Vector2(60.-lado*.5,83.-lado*(.765 if categoria=="E" else ( .805 if categoria=="B" else .93)))
	glyph.size=Vector2.ONE*lado
	glyph.pivot_offset=Vector2(60,75)-glyph.position
	button.offset_top=-40
	button.offset_left=-16
	button.offset_right=16
	caption.position=Vector2(-7,115 if ojo else 93)
	caption.size=Vector2(134,28)
	caption.add_theme_font_override("font",RitualDesign.heading_font())
	caption.add_theme_font_size_override("font_size",19)
	state_label.position.y=145 if ojo else 123
	caption.add_theme_constant_override("outline_size",5)
	caption.add_theme_color_override("font_outline_color",Color("100b11"))
	resaltar(false)

func resaltar(valor:bool) -> void:
	if not miniatura: return
	if not valor: caption.hide()
	if not valor and _hover_tween:
		_hover_tween.kill()
		glyph.scale=Vector2.ONE
	destacada=valor
	glyph.texture=vitrina.textura("foco" if valor else categoria)
	update_visuals()

var controller:Node
var hovered := false
var sobre_elite := false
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
	glyph.self_modulate = Color.WHITE if node_data.target_enemy=="res://resources/umbral/bailarin.tres" else color.lightened(.25) if node_data.is_available else Color("c1a984")
	caption.add_theme_color_override("font_color",RitualDesign.IVORY if node_data.is_available else (Color("#decea9") if preload("res://scripts/map/verde.gd").green() else RitualDesign.MUTED.darkened(.25)))
	if miniatura:
		glyph.self_modulate=Color.WHITE if destacada or node_data.is_available else (Color("908880") if node_data.is_visited else Color("f4ece0"))
	if cerrada:
		glyph.self_modulate=Color("858786") if destacada else Color("666e72")
	caption.visible=destacada if miniatura else (hovered or button.has_focus())
	if vitrina:
		var placa:=StyleBoxFlat.new()
		placa.bg_color=Color("100e0bee")
		placa.set_border_width_all(1)
		placa.border_color=Color("cbab70") if destacada else Color("796549")
		placa.set_corner_radius_all(3)
		caption.add_theme_stylebox_override("normal",placa)
		if destacada: caption.add_theme_color_override("font_color",Color("ffdc9b"))
	state_label.text = "AQUÍ" if selected else ("✦" if node_data.is_visited else ("✧" if node_data.is_available else ""))
	state_label.add_theme_font_size_override("font_size",15 if selected else 11)
	state_label.add_theme_color_override("font_color",Color("ffdf98") if selected else RitualDesign.GOLD)
	queue_redraw()

func _draw() -> void:
	if not node_data: return
	var center := Vector2(60,48)
	var active:=node_data.is_available and not node_data.is_visited
	var lit:=(button.has_focus() or hovered) and not cerrada
	var gold:=Color("ffda89")
	var edge:=gold if lit or selected else (Color("b5dad7") if active else Color("ae9269"))
	if cerrada: edge=Color("495052")
	if miniatura:
		var base:=Vector2(60,73)
		if destacada and (lit or vitrina.seleccion>=0.):
			draw_set_transform(Vector2(60,25),0,Vector2(1.18,.86))
			for i in 14:
				draw_circle(Vector2.ZERO,65.-i*3.,Color(.98,.62,.21,.028*maxf(glow,1. if vitrina.seleccion>=0. else 0.)))
			draw_set_transform(Vector2.ZERO)
		var aro:=gold if destacada or selected else Color("b5dad7")
		var radio:=49. if categoria!="E" else 54.
		for k in 7:
			draw_set_transform(base,0,Vector2(1,.42))
			draw_circle(Vector2.ZERO,radio+9.-k*4,Color(.015,.015,.013,.18),true,-1,true)
		if active or (destacada and not cerrada) or selected:
			draw_arc(Vector2.ZERO,radio+4.,0,TAU,64,aro,3.4,true)
			draw_arc(Vector2.ZERO,radio+8.,0,TAU,64,Color(aro,.6),1.5,true)
		draw_set_transform(Vector2.ZERO)
		if active or (destacada and not cerrada) or selected:
			for lado in [-1,1]:
				preload("res://scripts/ui/ritual/astro41.gd").star(self,base+Vector2((radio+6)*lado,0),7,aro)
		return
	draw_circle(center,38,Color("181510fa"),true,-1,true)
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
	if categoria=="E" and (not from_focus or (controller and controller.pad>=0)):
		sobre_elite=true
	var avisar:bool=node_data.is_available and not node_data.is_visited and (not from_focus or (controller!=null and controller.pad>=0))
	hovered = true
	caption.show()
	if _hover_tween: _hover_tween.kill()
	_hover_tween = create_tween().set_parallel(true)
	if ojo and avisar:ojo.observar(true)
	_hover_tween.tween_property(self,"glow",1.0,.15)
	_hover_tween.tween_property(glyph,"scale",Vector2.ONE if miniatura else Vector2(1.08,1.08),.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_method(func(_v): queue_redraw(),0.0,1.0,.15)
	node_focused.emit(node_data)
	queue_redraw()

func _on_button_mouse_exited() -> void:
	if button.is_hovered(): return
	sobre_elite=false
	hovered = false
	caption.visible=destacada
	if _hover_tween: _hover_tween.kill()
	_hover_tween = create_tween().set_parallel(true)
	if ojo:ojo.observar(false)
	_hover_tween.tween_property(self,"glow",0.0,.12)
	_hover_tween.tween_property(glyph,"scale",Vector2.ONE,.12)
	_hover_tween.tween_method(func(_v): queue_redraw(),0.0,1.0,.12)
	node_unfocused.emit(node_data)
	queue_redraw()
