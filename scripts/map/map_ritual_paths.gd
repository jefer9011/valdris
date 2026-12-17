class_name MapRitualPaths
extends Control
## Trazado único: no altera posiciones ni conexiones de la partida guardada.
var routes: Array[Dictionary] = []
var levels: Array[Dictionary] = []
var hover_node: MapNodeData
var time := 0.0
var motion_enabled := true
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(delta: float) -> void:
	if not motion_enabled: return
	time += delta
	queue_redraw()
const ATLAS=preload("res://art/votos/atlas.png")
func _draw() -> void:
	var green:=preload("res://scripts/map/verde.gd").green()
	if green:
		draw_texture_rect(ATLAS,Rect2(Vector2.ZERO,size),false,Color(.69,.72,.75))
		for j in 80:
			var phase:=j*3.71
			var spot:=Vector2(size.x*(.5+.48*sin(phase))+10*sin(time*.4+phase),size.y*(.5+.49*cos(phase*.67))+20*cos(time*.5+phase))
			draw_circle(spot,1.9,Color(1,.83,.43,.33+.22*sin(time*1.3+phase)))
	# Relieves de arcilla: curvas deterministas, sin consumir el azar de la run.
	for band in 16:
		var contour := PackedVector2Array()
		for step in 70:
			var y := float(step)*size.y/69
			var x := float(band)*size.x/15+sin(y*.003+band*.8)*38+sin(y*.008+band)*14
			contour.append(Vector2(x,y))
		draw_polyline(contour,Color(RitualDesign.BRONZE,.055),1,true)
	for level in levels:
		var y: float = level.y
		draw_line(Vector2(34,y),Vector2(size.x-34,y),Color(RitualDesign.BRONZE,.12),1,true)
		draw_string(RitualDesign.heading_font(),Vector2(14,y-10),"%02d" % (level.column+1),HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color(RitualDesign.MUTED,.5))
	for route in routes:
		var a: MapNodeData = route.from
		var b: MapNodeData = route.to
		var points: PackedVector2Array = route.points
		var travelled := a.is_visited and b.is_visited
		var available := a.is_visited and b.is_available
		var highlighted := hover_node != null and (b == hover_node or a == hover_node)
		if green: draw_polyline(points,Color(.025,.012,.01,.55),5,true)
		var color := Color(RitualDesign.GOLD,.60) if green else Color(RitualDesign.BRONZE,.42)
		if travelled: color = Color(RitualDesign.GOLD,.65)
		if available: color = RitualDesign.GOLD
		if highlighted: color = RitualDesign.IVORY if b.is_available else Color(RitualDesign.GOLD,.7)
		if travelled or available or highlighted:
			draw_polyline(points,Color(color,.065),10,true)
			draw_polyline(points,color,2.3,true)
		else:
			for i in range(0,points.size()-1,3): draw_line(points[i],points[mini(i+1,points.size()-1)],color,1.3,true)
		var middle := points.size()/2
		var direction := (points[middle+1]-points[middle]).normalized()
		var side := direction.orthogonal()
		var tip := points[middle]+direction*4
		draw_polyline(PackedVector2Array([tip-direction*8+side*4,tip,tip-direction*8-side*4]),color,1.3,true)
		if available and motion_enabled:
			var index := int(fmod(time*.3+route.offset,1.0)*float(points.size()-1))
			draw_circle(points[index],2.5,RitualDesign.GOLD)

static func curve(start: Vector2,end: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var handle := absf(end.y-start.y)*.45
	var a := start+Vector2(0,-handle)
	var b := end+Vector2(0,handle)
	for i in 33: points.append(start.bezier_interpolate(a,b,end,float(i)/32))
	return points
