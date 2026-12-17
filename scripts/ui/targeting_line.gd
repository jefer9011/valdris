extends Node2D
class_name TargetingLine

signal target_changed(target: Node)

@onready var line: Line2D = $Line2D
@onready var head: Polygon2D = $ArrowHead

@export var curve_height: float = 150.0
@export var points_count: int = 30
@export_flags_2d_physics var target_mask: int = 1 # Ajustar según capas de colisión

var start_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var is_active: bool = false
var current_target: Node = null
var current_hover_target: Node = null
var current_hover_is_valid: bool = false
var zones: Callable
var target_validator: Callable

const VALID_COLOR := Color(0.95, 0.76, 0.28, 0.95)
const INVALID_COLOR := Color(1.0, 0.18, 0.12, 0.95)

func _ready() -> void:
	visible = false
	line.hide()
	head.hide()
	line.points = []
	for i in range(points_count):
		line.add_point(Vector2.ZERO)

func _input(event:InputEvent):
	if is_active and event is InputEventMouseMotion:
		target_pos = get_global_transform_with_canvas().affine_inverse()*event.position

func _process(_delta: float) -> void:
	if not is_active: return
	
	_check_for_targets(target_pos)
	update_curve()

func _check_for_targets(at: Vector2 = get_global_mouse_position()) -> void:
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collide_with_areas = true
	query.collision_mask = target_mask
	
	var results = space_state.intersect_point(query)
	var new_hover_target = null
	
	if not results.is_empty():
		# Buscamos el objeto visual que contiene esta área
		var collider = results[0].collider
		if collider is Area2D:
			var potential_target = collider.get_parent()
			# Verificamos si es un objetivo válido (Enemigo o Jugador)
			if potential_target.has_signal("targeted"):
				new_hover_target = potential_target
	
	if zones.is_valid():
		var zone = zones.call(at)
		if zone != null: new_hover_target = zone
	if is_instance_valid(neck) and not friendly and neck.empty_host(at):
		new_hover_target=null
	if not new_hover_target:
		for candidate in anchors:
			if is_instance_valid(candidate) and at.distance_to(anchors[candidate]) < 51:
				new_hover_target = candidate
				break
	var new_hover_is_valid := false
	if is_instance_valid(new_hover_target):
		new_hover_is_valid = true
		if target_validator.is_valid():
			new_hover_is_valid = target_validator.call(new_hover_target)
	var new_target = new_hover_target if new_hover_is_valid else null

	if new_hover_target != current_hover_target or new_hover_is_valid != current_hover_is_valid:
		_clear_hover_feedback()
		
		current_hover_target = new_hover_target
		current_hover_is_valid = new_hover_is_valid
		current_target = new_target
		target_changed.emit(current_target)
		
		if is_instance_valid(current_hover_target):
			if current_hover_is_valid and current_hover_target.has_method("_highlight"):
				current_hover_target._highlight(true)
			elif not current_hover_is_valid and current_hover_target.has_method("_highlight_invalid"):
				current_hover_target._highlight_invalid(true)
	
	_update_color()

func start_targeting(from_pos: Vector2, validator: Callable = Callable()) -> void:
	start_pos = from_pos
	target_pos=from_pos
	global_position = Vector2.ZERO
	target_validator = validator
	is_active = true
	visible = true
	current_target = null
	current_hover_target = null
	current_hover_is_valid = false
	_update_color()

func stop_targeting() -> Node:
	var final_target = current_target
	if is_active and not friendly and not final_target and is_instance_valid(neck) and neck.empty_host(target_pos):
		neck.flash("FALLO · Sin vínculo")
	is_active = false
	visible = false
	_clear_hover_feedback()
	current_target = null
	current_hover_target = null
	current_hover_is_valid = false
	target_validator = Callable()
	anchors.clear()
	origin = Callable()
	return final_target

func is_over_invalid_target() -> bool:
	return is_instance_valid(current_hover_target) and not current_hover_is_valid

var anchors:Dictionary = {}
var origin:Callable
var friendly:=false
var neck:Node
var eye:Node

func update_curve() -> void:
	if origin.is_valid(): start_pos=origin.call()
	queue_redraw()

func _draw():
	if not is_active:return
	var t:=Time.get_ticks_msec()*.001
	var ink:=Color("8ce3d8") if friendly else Color("ffd788")
	var dest:=target_pos
	var gap:=2.
	for actor in anchors:
		if not is_instance_valid(actor):continue
		var focus:bool=actor==current_target
		var center:Vector2=anchors[actor]
		var r:=42. if actor==neck else 50.
		if actor.has_meta("mask52") and not focus:continue
		if focus:
			dest=center
			r=43. if actor==neck else (83. if actor==eye else 58.)
			if actor==neck: ink=Color("e2bdff")
			if actor.has_meta("mask52"):r=38.
			gap=r+15.
			_constellation(center,r,ink,t)
		var col:=ink if focus else Color("f0d39b")
		for i in 4:
			var a:=i*PI/2+.12*sin(t*2)
			var v:=Vector2.from_angle(a)
			var side:=v.orthogonal()*4
			var p:=center+v*(r+2.)
			draw_arc(center,r,a-.37,a+.37,16,Color("0c0810ee"),8,true)
			draw_arc(center,r,a-.37,a+.37,16,col,3 if focus else 2,true)
			draw_colored_polygon(PackedVector2Array([p-v*9,p-side,p+v*13,p+side]),col)
	var d:=dest-start_pos
	if d.length()<42:return
	var bend:=minf(250.,d.length()*.38)
	var a:=start_pos+Vector2(.16*d.x,-bend)
	var b:=dest-Vector2(.32*d.x,minf(100.,bend*.35)+.39*d.y)
	var axis:=(dest-b).normalized()
	var tip:=dest-axis*gap
	var points:=PackedVector2Array()
	for i in 49: points.append(start_pos.bezier_interpolate(a,b,tip,i/48.))
	for layer in [[23.,Color("06051036")],[15.,Color("0a0712b9")],[10.,Color("100a0efa")],[6.,ink],[3.,ink.darkened(.52)],[1.25,Color("fffbe6")]]:
		draw_polyline(points,layer[1],layer[0],true)
	for i in 23:
		var u:=fposmod(i*.618+t*(.22+.03*(i%3)),1.)
		var base:=start_pos.bezier_interpolate(a,b,tip,u)
		var normal:=start_pos.bezier_derivative(a,b,tip,u).normalized().orthogonal()
		var flare:=sin(u*PI)
		var p:=base+normal*flare*(9.+7.*sin(t*2.+i))*(1. if i%2 else -1.)
		_star(p,ink,flare*(2.6 if i%4==0 else 1.45))
	var wing:=axis.orthogonal()*16
	var arrow:=PackedVector2Array([tip,tip-axis*40-wing,tip-axis*28,tip-axis*40+wing])
	draw_colored_polygon(arrow,ink)
	arrow.append(tip)
	draw_polyline(arrow,Color("261707"),2.5,true)

func _clear_hover_feedback() -> void:
	if current_hover_is_valid and is_instance_valid(current_hover_target) and current_hover_target.has_method("_highlight"):
		current_hover_target._highlight(false)
	elif not current_hover_is_valid and is_instance_valid(current_hover_target) and current_hover_target.has_method("_highlight_invalid"):
		current_hover_target._highlight_invalid(false)

func _update_color() -> void:
	var color := INVALID_COLOR if is_over_invalid_target() else VALID_COLOR
	line.default_color = color
	head.color = Color(color.r, color.g, color.b, 1.0)

func _star(p:Vector2,col:Color,r:float):
	if r<.3:return
	draw_circle(p,r*3.4,Color(col,.13),true,-1,true)
	draw_circle(p,r,col.lightened(.33),true,-1,true)
	if r>2.:
		for v in [Vector2.RIGHT,Vector2.DOWN]:
			draw_line(p-v*r*2.5,p+v*r*2.5,col,1.1,true)

func _constellation(center:Vector2,r:float,ink:Color,t:float):
	draw_arc(center,r+7.,0,TAU,96,Color("0e0810c9"),10.,true)
	draw_arc(center,r+7.,0,TAU,96,Color(ink,.83),1.65,true)
	for i in 3:
		var theta:=TAU*i/3.+t*.51
		draw_arc(center,r+11.,theta-.86,theta,24,ink,2.,true)
		var previous:=Vector2.ZERO
		for k in 5:
			var angle:=theta-k*.263
			var p:=center+Vector2.from_angle(angle)*(r+12.+sin(t*1.6+k*2.)*5.)
			if k:draw_line(previous,p,Color(ink,.6),1.,true)
			_star(p,ink,3. if k==0 else 1.45)
			previous=p
