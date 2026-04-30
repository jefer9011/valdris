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

func _ready() -> void:
	visible = false
	line.points = []
	for i in range(points_count):
		line.add_point(Vector2.ZERO)

func _process(_delta: float) -> void:
	if not is_active: return
	
	target_pos = get_local_mouse_position()
	update_curve()
	_check_for_targets()

func _check_for_targets() -> void:
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsPointQueryParameters2D.new()
	query.position = get_global_mouse_position()
	query.collide_with_areas = true
	query.collision_mask = target_mask
	
	var results = space_state.intersect_point(query)
	var new_target = null
	
	if not results.is_empty():
		# Buscamos el objeto visual que contiene esta área
		var collider = results[0].collider
		if collider is Area2D:
			var potential_target = collider.get_parent()
			# Verificamos si es un objetivo válido (Enemigo o Jugador)
			if potential_target.has_signal("targeted"):
				new_target = potential_target
	
	if new_target != current_target:
		if current_target and current_target.has_method("_highlight"):
			current_target._highlight(false)
		
		current_target = new_target
		target_changed.emit(current_target)
		
		if current_target and current_target.has_method("_highlight"):
			current_target._highlight(true)

func start_targeting(from_pos: Vector2) -> void:
	start_pos = from_pos
	global_position = Vector2.ZERO
	is_active = true
	visible = true
	current_target = null

func stop_targeting() -> Node:
	var final_target = current_target
	is_active = false
	visible = false
	if current_target and current_target.has_method("_highlight"):
		current_target._highlight(false)
	current_target = null
	return final_target

func update_curve() -> void:
	var mid_point = (start_pos + target_pos) / 2.0
	# El punto de control se desplaza hacia arriba para crear el arco
	# La altura del arco escala un poco con la distancia
	var dist = start_pos.distance_to(target_pos)
	var dynamic_height = clamp(dist * 0.5, 50, curve_height)
	var control_point = mid_point + Vector2.UP * dynamic_height
	
	for i in range(points_count):
		var t = float(i) / (points_count - 1)
		var q0 = start_pos.lerp(control_point, t)
		var q1 = control_point.lerp(target_pos, t)
		var bezier_point = q0.lerp(q1, t)
		line.set_point_position(i, bezier_point)
	
	# Actualizar la punta de la flecha
	head.position = target_pos
	
	# Rotar la punta hacia la dirección del último segmento
	if points_count >= 2:
		var last_dir = (target_pos - line.get_point_position(points_count - 2)).normalized()
		head.rotation = last_dir.angle() + PI/2
