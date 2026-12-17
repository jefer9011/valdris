class_name BattleRitualBackdrop
extends Control
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0C110F"))
	var bronze := Color("#514D36")
	bronze.a = .20
	var center := Vector2(size.x*.62,size.y*.38)
	for i in 4:
		draw_arc(center,130+i*28,PI,TAU,80,bronze,1,true)
	for side in [-1,1]:
		var x: float = center.x+side*300
		draw_line(Vector2(x,180),Vector2(x,size.y*.55),bronze,2)
		draw_line(Vector2(x+side*16,200),Vector2(x+side*16,size.y*.55),bronze,1)
	for i in 4:
		var y := size.y*.56+i*12
		draw_line(Vector2(410-i*20,y),Vector2(size.x-60+i*8,y),Color(.4,.4,.3,.07),1)
	var floor_y := size.y-405
	draw_rect(Rect2(Vector2(24,floor_y),Vector2(size.x-48,381)),Color(.07,.085,.07,.85))
	draw_line(Vector2(24,floor_y),Vector2(size.x-24,floor_y),Color(.45,.4,.27,.45),1)
	for i in 10:
		var x := 400+i*(size.x-700)/9
		draw_line(Vector2(x,size.y-24),Vector2(center.x+(x-center.x)*.5,floor_y),Color(.4,.4,.3,.035),1)
