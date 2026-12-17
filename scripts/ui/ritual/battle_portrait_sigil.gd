class_name BattlePortraitSigil
extends Control
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
func _draw() -> void:
	var center := Vector2(size.x*.5,45)
	var accent := Color(RitualDesign.GOLD,.65)
	draw_arc(center,26,0,TAU,64,Color(accent,.2),1,true)
	var crown := PackedVector2Array([center+Vector2(-30,-8),center+Vector2(-16,5),center+Vector2(0,-22),center+Vector2(16,5),center+Vector2(30,-8),center+Vector2(23,20),center+Vector2(-23,20),center+Vector2(-30,-8)])
	draw_polyline(crown,accent,1.4,true)
	draw_line(center+Vector2(-18,13),center+Vector2(18,13),accent,1,true)
