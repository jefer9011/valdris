class_name RitualCardFrame
extends Control
## Trazos con antialiasing para evitar dientes y segmentos al rotar el abanico.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	preload("res://scripts/ui/ritual/firmamento.gd").mount(self,11.)
	self.get_node("Firmamento").modulate.a=.28
func _draw() -> void:
	if size.x < 16 or size.y < 16: return
	var inset := 2.5
	var corners := PackedVector2Array([Vector2(inset,inset),Vector2(size.x-inset,inset),size-Vector2(inset,inset),Vector2(inset,size.y-inset),Vector2(inset,inset)])
	draw_polyline(corners,Color(RitualDesign.GOLD,.7),1.5,true)
	var inner := PackedVector2Array([Vector2(8,8),Vector2(size.x-8,8),size-Vector2(8,8),Vector2(8,size.y-8),Vector2(8,8)])
	draw_polyline(inner,Color(RitualDesign.BRONZE,.42),1,true)
	for point in [Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]:
		var inward := Vector2(1 if point.x == 0 else -1,1 if point.y == 0 else -1)
		draw_polyline(PackedVector2Array([point+inward*Vector2(26,2.5),point+inward*Vector2(2.5,2.5),point+inward*Vector2(2.5,26)]),RitualDesign.GOLD,2,true)
