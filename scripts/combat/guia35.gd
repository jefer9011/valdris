extends Control
var focus:Control
var t:=0.
var welcome:=false

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _process(dt):
	t+=dt
	queue_redraw()

func _draw():
	if welcome:
		draw_rect(Rect2(Vector2.ZERO,size),Color("07050ca6"))
		return
	if not is_instance_valid(focus) or not focus.is_visible_in_tree():return
	var box:=get_global_transform_with_canvas().affine_inverse()*focus.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,focus.size)
	var bounds:=Rect2(Vector2.ZERO,size)
	box=box.grow(9).intersection(bounds)
	if not box.has_area():return
	for i in 6:
		var r:=box.grow(i*3).intersection(bounds)
		var veil:=Color(.025,.016,.047,.10)
		draw_rect(Rect2(0,0,size.x,r.position.y),veil)
		draw_rect(Rect2(0,r.end.y,size.x,size.y-r.end.y),veil)
		draw_rect(Rect2(0,r.position.y,r.position.x,r.size.y),veil)
		draw_rect(Rect2(r.end.x,r.position.y,size.x-r.end.x,r.size.y),veil)
	var gold:=Color("ffdb84")
	for corner in [box.position,box.end,Vector2(box.end.x,box.position.y),Vector2(box.position.x,box.end.y)]:
		var dir:Vector2=(box.get_center()-corner).sign()
		draw_polyline(PackedVector2Array([corner+Vector2(dir.x*16,0),corner,corner+Vector2(0,dir.y*16)]),gold,2.,true)
	var p:=Vector2(box.get_center().x,box.position.y-22.+sin(t*3.)*3.)
	for i in 15:
		var u:=fmod(t*.63+i*.371,1.)
		var q:=p+Vector2(10*sin(i*4.+t*3.+u*3.)*(1.-u),-u*44)
		draw_circle(q,2.7*(1.-u),Color(gold,1.-u))
	for j in 4:
		draw_circle(p,18-j*4,Color(1.,.64,.18,.09))
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-13),p+Vector2(3,-3),p+Vector2(10,0),p+Vector2(3,3),p+Vector2(0,13),p+Vector2(-3,3),p+Vector2(-10,0),p+Vector2(-3,-3)]),Color("fff0ba"))
