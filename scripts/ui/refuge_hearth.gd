class_name RefugeHearth
extends Control
## Brasero dibujado en Godot; el área interactiva permanece estable.
var time := 0.0
var sanity := 100
var motion_enabled := true
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(delta: float) -> void:
	if not motion_enabled: return
	time += delta
	queue_redraw()
func _draw() -> void:
	var center := size*Vector2(.5,.64)
	var unit := minf(size.x/560,size.y/550)
	# Muros y arco de un puesto de expedición abandonado.
	for row in 8:
		for column in 5:
			var pos := Vector2(column*116-((row%2)*58),row*65)
			var start := maxf(0,pos.x)
			var width := maxf(0,minf(size.x,pos.x+110)-start)
			draw_rect(Rect2(Vector2(start,pos.y),Vector2(width,59)),Color(RitualDesign.BRONZE,.045),false,1)
	for radius in [200,216,234]:
		draw_arc(center-Vector2(0,65)*unit,radius*unit,PI,TAU,64,Color(RitualDesign.BRONZE,.23),2,true)
	for side in [-1,1]:
		draw_line(center+Vector2(side*234,-65)*unit,center+Vector2(side*234,75)*unit,Color(RitualDesign.BRONZE,.23),2,true)
	var flicker := sin(time*7)*.025+sin(time*11)*.018
	for i in range(15,0,-1):
		draw_circle(center-Vector2(0,50)*unit,(40+i*12)*unit,Color(1,.45,.1,.007+flicker*.03))
	for side in [-1,1]:
		draw_line(center+Vector2(-105,side*15)*unit,center+Vector2(105,-side*15)*unit,Color("#38281D"),28*unit,true)
		draw_line(center+Vector2(-105,side*15-4)*unit,center+Vector2(105,-side*15-4)*unit,Color("#755036"),2*unit,true)
	for layer in 5:
		var width := (45-layer*7)*unit
		var height := (170-layer*20)*unit
		var shift := sin(time*2.2+layer)*12*unit
		var points := PackedVector2Array()
		for i in 25:
			var t := float(i)/24
			var sway := sin(time*3+layer+t*2)*t*12*unit
			points.append(center+Vector2(shift+sway-width*pow(1-t,.65),-height*t-8))
		for i in range(23,-1,-1):
			var t := float(i)/24
			var sway := sin(time*3+layer+t*2)*t*12*unit
			points.append(center+Vector2(shift+sway+width*pow(1-t,.65),-height*t-8))
		var colors := [Color("#71341E"),Color("#AC4C22"),Color("#DA7B32"),Color("#E9AC54"),Color("#F0D18A")]
		draw_colored_polygon(points,colors[layer])
	for ember in 16:
		var travel := fmod(time*.18+float(ember)*.139,1.0)
		var x := sin(ember*3.7+time*.6)*65*unit
		var pos := center+Vector2(x,-25-travel*210)*unit
		draw_circle(pos,(1.2+sin(ember))*unit,Color(1,.65,.24,(1-travel)*.6))
	if sanity < 50:
		var eye := center-Vector2(0,220)*unit
		var strength := clampf((50.0-sanity)/50,.05,.6)
		for side in [-1,1]:
			var points := PackedVector2Array()
			for i in 33:
				var t := float(i)/32
				points.append(eye+Vector2((t*2-1)*55,sin(t*PI)*15*side)*unit)
			draw_polyline(points,Color(RitualDesign.GOLD,strength),1.5,true)
		draw_line(eye-Vector2(0,10)*unit,eye+Vector2(0,10)*unit,Color(RitualDesign.GOLD,strength),2,true)
	for i in 3: draw_line(center+Vector2(-140-i*12,35+i*13)*unit,center+Vector2(140+i*12,35+i*13)*unit,Color(RitualDesign.BRONZE,.45),2,true)
