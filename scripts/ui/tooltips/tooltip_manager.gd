extends CanvasLayer
const T = preload("res://scripts/ui/theme/ui_tokens.gd")
const PANEL = preload("res://scenes/ui/tooltips/tooltip_panel.tscn")
var anchor:Control
var data:TooltipData
var panels:Array[Control] = []
var elapsed := 0.0
var blocked:Array[Rect2] = []
var expanded := false
var pending := false
var fades:Dictionary = {}

func _ready():
	layer = 100
	set_process(false)

func request(node:Control, info:TooltipData, exclusions:Array[Rect2]=[]) -> void:
	dismiss()
	anchor = node
	data = info
	blocked = exclusions
	elapsed = 0
	expanded = false
	set_process(true)

func dismiss(source:Control=null):
	if source != null and source != anchor: return
	set_process(false)
	anchor = null
	pending = false
	for panel in panels:
		if fades.has(panel): fades[panel].kill()
		var fade := panel.create_tween()
		fade.tween_property(panel,"modulate:a",0.,T.FADE_OUT_DURATION)
		fade.tween_callback(panel.queue_free)
	panels.clear()
	fades.clear()

func _spawn(info:TooltipData):
	var panel = PANEL.instantiate()
	add_child(panel)
	panel.modulate.a = 0
	panel.configure(info)
	if info.kind=="intent": panel.minimum_size_changed.connect(panel.reset_size,CONNECT_DEFERRED)
	panels.append(panel)
	pending = true

func _process(delta:float):
	if not is_instance_valid(anchor) or not anchor.is_visible_in_tree():
		dismiss()
		return
	elapsed += delta
	var delay := T.HOVER_DELAY_FAST if data.kind in ["intent","card"] else T.HOVER_DELAY_STANDARD
	if elapsed < delay: return
	if panels.is_empty(): _spawn(data)
	if not expanded and (elapsed>=T.HOVER_DELAY_SATELLITE or Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_SHIFT)):
		expanded = true
		for extra in data.satellites: _spawn(extra)
	if pending:
		pending = false
		for panel in panels: panel.reset_size()
		return
	var target := anchor.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,anchor.size)
	var avoid := blocked.duplicate()
	avoid.append(target)
	var column := Vector2.ZERO
	if data.kind=="card":
		var span := Vector2.ZERO
		for item in panels:
			span.x = maxf(span.x,item.size.x)
			span.y += item.size.y
		span.y += T.SATELLITE_GAP*(panels.size()-1)
		column = _place(target,span,avoid,false)
	for i in panels.size():
		var panel := panels[i]
		var base := panels[0].get_global_rect() if i else target
		if data.kind=="card":
			panel.position = column
			column.y += panel.size.y + T.SATELLITE_GAP
		else:
			panel.position = _place(base,panel.size,avoid,i>0)
		avoid.append(panel.get_global_rect())
		if not panel.has_meta("shown"):
			panel.set_meta("shown",true)
			fades[panel] = panel.create_tween()
			fades[panel].tween_property(panel,"modulate:a",1.,T.FADE_IN_DURATION)

func _place(r:Rect2,s:Vector2,avoid:Array[Rect2],satellite:bool) -> Vector2:
	if data.kind=="intent" and not satellite and data.title.begins_with("La Portadora de Vidrio"):
		var margin:=Vector2.ONE*T.VIEWPORT_MARGIN
		var top:=get_viewport().get_visible_rect().size-margin-s
		var pos:=Vector2(r.position.x-322.-s.x,r.position.y)
		if pos.x>=margin.x and top.y>=margin.y:return pos.round().clamp(margin,top)
	var gap := T.SATELLITE_GAP if satellite else (16 if data.kind=="intent" else T.TOOLTIP_GAP_FROM_TARGET)
	var edge := Vector2.ONE*T.VIEWPORT_MARGIN
	var upper := get_viewport().get_visible_rect().size-edge-s
	var left := Vector2(r.position.x-gap-s.x,r.position.y)
	var right := Vector2(r.end.x+gap,r.position.y)
	var above := Vector2(r.get_center().x-s.x*.5,r.position.y-gap-s.y)
	var below := Vector2(r.position.x,r.end.y+gap)
	var options := [right,left,above,below]
	if not satellite:
		match data.kind:
			"card":
				# Mantener juntas las definiciones al cambiar de lado.
				for zone in blocked:
					if zone.position.y>r.position.y and zone.size.y>150:
						right.x=maxf(right.x,zone.end.x+gap)
						left.x=minf(left.x,zone.position.x-gap-s.x)
				options = [right,left]
				for side in [right,left]:
					for zone in blocked:
						if Rect2(side,s).intersects(zone):
							options.append(Vector2(side.x,zone.position.y-gap-s.y))
				options.append_array([above,below])
			"intent":
				for zone in blocked:
					if zone.size.y>=450 and zone.has_point(Vector2(r.get_center().x,zone.get_center().y)):
						left.x=minf(left.x,zone.position.x-gap-s.x)
				options = [left,right,above,below]
			"passive": options = [Vector2(edge.x,below.y),below,Vector2(r.end.x+220,r.position.y-gap-s.y),right,left,above]
			"relic": options = [below,right,left,above]
			"status": options = [above,above-Vector2(0,76),right,left,below]
		if data.kind=="status" and data.title.begins_with("EL OJO"):
			options.push_front(Vector2(r.end.x+150,r.position.y-92-s.y))
	else:
		options.insert(1,Vector2(right.x,right.y+panels[1].size.y+gap))
		options.insert(3,Vector2(left.x,left.y+panels[1].size.y+gap))
	# Si la mano ocupa ambos lados, buscar un hueco sobre la fila.
	options.append(Vector2(get_viewport().get_visible_rect().size.x*.5-s.x*.5,r.position.y-s.y-gap))
	var best := edge
	var score := INF
	for option in options:
		var p:Vector2 = option.round().clamp(edge,upper)
		var cost:float = p.distance_to(option.round())
		for zone in avoid: cost += Rect2(p,s).intersection(zone).get_area()
		if cost==0: return p
		if cost<score:
			best = p
			score = cost
	return best
