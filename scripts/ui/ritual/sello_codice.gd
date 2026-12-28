extends Control

static func montar(boton:Button):
	if boton.has_node("SelloCodice"):return
	var sello=load("res://scripts/ui/ritual/sello_codice.gd").new()
	sello.name="SelloCodice"
	boton.add_child(sello)
	sello.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

var brillo:=0.
func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	add_to_group("sellos_codice")
	ProgressionManager.unread_changed.connect(actualizar)
	actualizar()

func actualizar():
	visible=not ProgressionManager.unread_achievements.is_empty()
	queue_redraw()

func destino()->Vector2:
	return Vector2(size.x-7,7)

func alimentar():
	brillo=1.
	create_tween().tween_property(self,"brillo",0.,.8)

func _process(_delta):
	if visible and MapRitualDesign.motion_enabled:queue_redraw()

func _draw():
	var oro=Color("eab864")
	var p=destino()
	var luz=.5+.23*sin(Time.get_ticks_msec()*.003)+brillo if MapRitualDesign.motion_enabled else .65
	draw_rect(Rect2(Vector2.ONE,size-Vector2.ONE*2),Color(oro,.46+.24*luz),false,1.)
	for i in 6:draw_circle(p,8.+i*2.,Color(oro,.051*luz))
	draw_circle(p,9.,Color("260e0c"))
	draw_circle(p,7.,Color("862e1e"))
	draw_arc(p,7.,0,TAU,24,oro,1.3,true)
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-5),p+Vector2(3,0),p+Vector2(0,5),p-Vector2(3,0)]),Color("ffe6aa"))
