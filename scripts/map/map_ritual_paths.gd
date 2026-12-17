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
	var vista:=get_global_transform_with_canvas().affine_inverse()*get_viewport_rect()
	vista=vista.grow(34.)
	var green:=preload("res://scripts/map/verde.gd").green()
	if green:
		draw_texture_rect(ATLAS,Rect2(Vector2.ZERO,size),false,Color(.29,.34,.51))
		draw_rect(Rect2(Vector2.ZERO,size),Color("0b0a21a0"))
		for j in 360:
			var phase:=j*3.71
			var spot:=Vector2(size.x*(.5+.48*sin(phase))+10*sin(time*.4+phase),size.y*(.5+.49*cos(phase*.67))+20*cos(time*.5+phase))
			if motion_enabled and not vista.has_point(spot):continue
			var light:=Color(1,.88,.64,.49+.31*sin(time*1.3+phase))
			if j%8==0:preload("res://scripts/ui/ritual/astro41.gd").star(self,spot,3.,light)
			else:draw_circle(spot,1.25,light)
	for level in levels:
		var y: float = level.y
		if motion_enabled and (y<vista.position.y or y>vista.end.y):continue
		draw_line(Vector2(34,y),Vector2(size.x-34,y),Color(RitualDesign.BRONZE,.12),1,true)
		draw_string(RitualDesign.heading_font(),Vector2(14,y-10),"%02d" % (level.column+1),HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color(RitualDesign.MUTED,.5))
	for route in routes:
		var a: MapNodeData = route.from
		var b: MapNodeData = route.to
		var points: PackedVector2Array = route.points
		if motion_enabled and (minf(points[0].y,points[-1].y)>vista.end.y or maxf(points[0].y,points[-1].y)<vista.position.y):continue
		var travelled := a.is_visited and b.is_visited
		var available := a.is_visited and b.is_available
		var highlighted := hover_node != null and (b == hover_node or a == hover_node)
		var color:=Color("938bb694")
		if travelled:color=Color("be9767")
		if highlighted:color=Color("d6bfed")
		if available:color=Color("85daf9") if not highlighted else Color("ffdb88")
		draw_polyline(points,Color(color,.09 if highlighted or available else .035),9,true)
		draw_polyline(points,color,2.4 if available else 1.45,true)
		for i in [9,16,23]:
			preload("res://scripts/ui/ritual/astro41.gd").star(self,points[i],4. if i==16 else 2.,color)
		if (available or highlighted) and motion_enabled:
			var progress:=fposmod(time*.38+float(route.offset),1.)*(points.size()-1)
			var index:=int(progress)
			var spot:=points[index].lerp(points[index+1],progress-index)
			preload("res://scripts/ui/ritual/astro41.gd").star(self,spot,6.,Color("ffefbc"))

static func curve(start: Vector2,end: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var handle := absf(end.y-start.y)*.45
	var a := start+Vector2(0,-handle)
	var b := end+Vector2(0,handle)
	for i in 33: points.append(start.bezier_interpolate(a,b,end,float(i)/32))
	return points
