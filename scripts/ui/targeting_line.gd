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
var target_validator: Callable

const VALID_COLOR := Color(0.95, 0.76, 0.28, 0.95)
const INVALID_COLOR := Color(1.0, 0.18, 0.12, 0.95)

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
	var new_hover_target = null
	
	if not results.is_empty():
		# Buscamos el objeto visual que contiene esta área
		var collider = results[0].collider
		if collider is Area2D:
			var potential_target = collider.get_parent()
			# Verificamos si es un objetivo válido (Enemigo o Jugador)
			if potential_target.has_signal("targeted"):
				new_hover_target = potential_target
	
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
	is_active = false
	visible = false
	_clear_hover_feedback()
	current_target = null
	current_hover_target = null
	current_hover_is_valid = false
	target_validator = Callable()
	return final_target

func is_over_invalid_target() -> bool:
	return is_instance_valid(current_hover_target) and not current_hover_is_valid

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

func _clear_hover_feedback() -> void:
	if current_hover_is_valid and is_instance_valid(current_hover_target) and current_hover_target.has_method("_highlight"):
		current_hover_target._highlight(false)
	elif not current_hover_is_valid and is_instance_valid(current_hover_target) and current_hover_target.has_method("_highlight_invalid"):
		current_hover_target._highlight_invalid(false)

func _update_color() -> void:
	var color := INVALID_COLOR if is_over_invalid_target() else VALID_COLOR
	line.default_color = color
	head.color = Color(color.r, color.g, color.b, 1.0)
