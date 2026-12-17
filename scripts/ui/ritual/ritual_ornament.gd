class_name RitualOrnament
extends Control
## Grabado vectorial; adorno sin entrada ni dependencia de imágenes externas.
var sanity: float = 100.0:
	set(value):
		sanity = value
		queue_redraw()
var compact: bool = false
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
func _draw() -> void:
	var bounds := Rect2(Vector2(8,8), size - Vector2(16,16))
	if bounds.size.x <= 0 or bounds.size.y <= 0: return
	var bronze := RitualDesign.BRONZE
	bronze.a = 0.5
	draw_rect(bounds, bronze, false, 1)
	for corner in [Vector2(0,0),Vector2(size.x,0),Vector2(0,size.y),size]:
		var inward := Vector2(1 if corner.x == 0 else -1, 1 if corner.y == 0 else -1)
		draw_line(corner+inward*Vector2(2,2),corner+inward*Vector2(30,2),RitualDesign.GOLD,2)
		draw_line(corner+inward*Vector2(2,2),corner+inward*Vector2(2,30),RitualDesign.GOLD,2)
	if compact: return
	var center := size * Vector2(0.5,0.43)
	var unit := minf(size.x*.40,size.y*.27)
	var accent := RitualDesign.GOLD if sanity >= 25 else RitualDesign.BLOOD
	# Incisiones de piedra, deterministas y discretas.
	var rng := RandomNumberGenerator.new()
	rng.seed = 111
	for i in 85:
		var point := Vector2(rng.randf_range(18,size.x-18),rng.randf_range(18,size.y-18))
		draw_line(point,point+Vector2(rng.randf_range(3,24),rng.randf_range(-1,1)),Color(.5,.5,.4,.045),1)
	for i in 5:
		var radius := unit*(.65+i*.09)
		draw_arc(center,radius,0,TAU,100,Color(accent,.06+i*.025),1,true)
	# Ojo inscrito en un eclipse, tallado sobre el altar.
	for side in [-1,1]:
		var path := PackedVector2Array()
		for j in 49:
			var t := float(j)/48
			path.append(center+Vector2((t*2-1)*unit*.79,sin(t*PI)*unit*.32*side))
		draw_polyline(path,Color(accent,.8),1.5,true)
	draw_circle(center,unit*.21,Color(accent,.11))
	draw_arc(center,unit*.21,0,TAU,64,accent,1.5,true)
	draw_line(center-Vector2(0,unit*.18),center+Vector2(0,unit*.18),accent,3,true)
	# Tres escalones de ziguratt y columna de inscripción.
	for i in 4:
		var y := center.y+unit*.62+i*16
		var width := unit*(.35+i*.17)
		draw_line(Vector2(center.x-width,y),Vector2(center.x+width,y),Color(accent,.35),1)
	for side in [-1,1]:
		var x: float = center.x+side*unit*.88
		draw_line(Vector2(x,center.y-unit*.7),Vector2(x,center.y+unit*.5),bronze,1)
		for i in 6:
			var point := Vector2(x,center.y-unit*.6+i*unit*.17)
			draw_line(point,point+Vector2(side*8,5),bronze,1)
