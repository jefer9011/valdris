class_name MadnessEyeProcedural
extends Control
## Ojo de locura procedural dibujado con _draw().
## Esfera negra con esclerótica blanca ovalada, iris dorado y pupila que sigue al mouse.
## Partículas atmosféricas alrededor.

# Nodos de partículas
var _smoke_particles: GPUParticles2D
var _ember_particles: GPUParticles2D

# Estado
var _target_visible = false
var _opacity = 0.0
var _pupil_offset = Vector2.ZERO
var _eye_center = Vector2.ZERO
var _pulse_time = 0.0
var _crack_flash = 0.0
var _iris_glow = 0.0
var _crack_timer = 0.0
var _next_crack = 0.0

# Configuración del ojo
const EYE_RADIUS = 350.0
const SCLERA_RX = 280.0  # Radio horizontal de la esclerótica
const SCLERA_RY = 160.0  # Radio vertical de la esclerótica
const IRIS_RADIUS = 70.0
const PUPIL_RADIUS = 30.0
const MAX_PUPIL_MOVE = 25.0

# Colores
const COLOR_BG = Color(0.02, 0.01, 0.01)
const COLOR_SCLERA = Color(0.92, 0.88, 0.82)
const COLOR_IRIS = Color(0.85, 0.65, 0.15)
const COLOR_IRIS_DARK = Color(0.45, 0.35, 0.08)
const COLOR_PUPIL = Color(0.03, 0.02, 0.01)
const COLOR_VEIN = Color(0.6, 0.15, 0.1)
const COLOR_GLOW = Color(1.0, 0.75, 0.2)
const COLOR_CRACK = Color(1.0, 0.55, 0.15)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eye_center = Vector2(960.0, 540.0)
	_next_crack = randf_range(4.0, 9.0)
	_setup_particles()

func _setup_particles() -> void:
	# Humo oscuro que sube desde los bordes del ojo
	_smoke_particles = GPUParticles2D.new()
	_smoke_particles.amount = 40
	_smoke_particles.lifetime = 4.0
	_smoke_particles.one_shot = false
	_smoke_particles.emitting = false
	_smoke_particles.position = Vector2.ZERO
	
	var smoke_material = ParticleProcessMaterial.new()
	smoke_material.direction = Vector3(0, -1, 0)
	smoke_material.spread = 90.0
	smoke_material.initial_velocity_min = 15.0
	smoke_material.initial_velocity_max = 40.0
	smoke_material.gravity = Vector3(0, -5, 0)
	smoke_material.damping_min = 0.5
	smoke_material.damping_max = 0.5
	smoke_material.scale_min = 0.5
	smoke_material.scale_max = 2.5
	smoke_material.color = Color(0.1, 0.05, 0.03, 0.3)
	
	var smoke_tex = _make_circle_texture(16, Color(1, 1, 1, 0.4))
	_smoke_particles.process_material = smoke_material
	_smoke_particles.texture = smoke_tex
	add_child(_smoke_particles)

	# Brasas/brasas doradas que flotan cerca del iris
	_ember_particles = GPUParticles2D.new()
	_ember_particles.amount = 20
	_ember_particles.lifetime = 3.0
	_ember_particles.one_shot = false
	_ember_particles.emitting = false
	_ember_particles.position = _eye_center
	
	var ember_material = ParticleProcessMaterial.new()
	ember_material.direction = Vector3(0, -1, 0)
	ember_material.spread = 180.0
	ember_material.initial_velocity_min = 5.0
	ember_material.initial_velocity_max = 20.0
	ember_material.gravity = Vector3(0, -8, 0)
	ember_material.scale_min = 0.2
	ember_material.scale_max = 0.8
	ember_material.color = Color(1.0, 0.7, 0.2, 0.8)
	
	var ember_tex = _make_circle_texture(8, Color(1, 1, 1, 1.0))
	_ember_particles.process_material = ember_material
	_ember_particles.texture = ember_tex
	add_child(_ember_particles)

func _make_circle_texture(size: int, color: Color) -> ImageTexture:
	var img = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center = size / 2.0
	for x in range(size):
		for y in range(size):
			var dist = Vector2(x, y).distance_to(Vector2(center, center))
			var alpha = clamp(1.0 - (dist / center), 0.0, 1.0)
			alpha = pow(alpha, 0.8)
			img.set_pixel(x, y, Color(color.r, color.g, color.b, alpha * color.a))
	return ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	# Transición de opacidad
	if _target_visible:
		_opacity = move_toward(_opacity, 1.0, delta * 0.4)
	else:
		_opacity = move_toward(_opacity, 0.0, delta * 1.5)

	# Pulsación del iris
	_pulse_time += delta

	# Flash de grietas ocasional
	if _crack_flash > 0.0:
		_crack_flash -= delta * 2.0

	# Timer para grietas automáticas
	if _target_visible:
		_crack_timer += delta
		if _crack_timer >= _next_crack:
			_crack_timer = 0.0
			_next_crack = randf_range(4.0, 9.0)
			_crack_flash = 1.0

	# Pupil follow
	if _target_visible:
		var mouse_pos = get_global_mouse_position()
		var dir = (mouse_pos - _eye_center).normalized()
		var dist = mouse_pos.distance_to(_eye_center)
		var influence = clamp(dist / 600.0, 0.0, 1.0)
		_pupil_offset = dir * MAX_PUPIL_MOVE * influence

	queue_redraw()

func _draw() -> void:
	if _opacity <= 0.001:
		return

	var alpha = _opacity

	# 1. Esfera negra de fondo (la "cuenc" del ojo)
	draw_circle(_eye_center, EYE_RADIUS + 30.0, Color(COLOR_BG.r, COLOR_BG.g, COLOR_BG.b, alpha * 0.9))

	# Sombra exterior difusa
	for i in range(30, 0, -1):
		var shadow_alpha = (i / 30.0) * 0.08 * alpha
		draw_circle(_eye_center, EYE_RADIUS + float(i) * 3.0, Color(0.0, 0.0, 0.0, shadow_alpha))

	# 2. Esclerótica blanca ovalada
	draw_ellipse(_eye_center, SCLERA_RX, SCLERA_RY, Color(COLOR_SCLERA.r, COLOR_SCLERA.g, COLOR_SCLERA.b, alpha * 0.85))

	# 3. Venas en la esclerótica
	_draw_veins(alpha)

	# 4. Sombra interior de la esclerótica (profundidad)
	draw_ellipse(_eye_center, SCLERA_RX - 15.0, SCLERA_RY - 10.0, Color(0.7, 0.65, 0.58, alpha * 0.2))

	# 5. Iris (círculo dorado)
	var iris_radius = IRIS_RADIUS * (1.0 + sin(_pulse_time * 1.5) * 0.04)
	
	# Gradiente del iris (exterior oscuro -> interior claro)
	for i in range(8, 0, -1):
		var t = float(i) / 8.0
		var r = iris_radius * t
		var c = Color(COLOR_IRIS_DARK.r + (COLOR_IRIS.r - COLOR_IRIS_DARK.r) * t,
					   COLOR_IRIS_DARK.g + (COLOR_IRIS.g - COLOR_IRIS_DARK.g) * t,
					   COLOR_IRIS_DARK.b + (COLOR_IRIS.b - COLOR_IRIS_DARK.b) * t,
					   alpha * 0.9)
		draw_circle(_eye_center, r, c)

	# Anillo del iris
	draw_circle(_eye_center, iris_radius, Color(COLOR_GLOW.r, COLOR_GLOW.g, COLOR_GLOW.b, alpha * 0.15))
	draw_arc(_eye_center, iris_radius, 0.0, TAU, 32, Color(COLOR_GLOW.r, COLOR_GLOW.g, COLOR_GLOW.b, alpha * 0.3), 2.0)

	# 6. Pupila que sigue al mouse
	var pupil_pos = _eye_center + _pupil_offset
	draw_circle(pupil_pos, PUPIL_RADIUS, Color(COLOR_PUPIL.r, COLOR_PUPIL.g, COLOR_PUPIL.b, alpha))

	# Brillo especular en la pupila (pequeño punto blanco)
	var specular_pos = pupil_pos + Vector2(-8.0, -8.0)
	draw_circle(specular_pos, 4.0, Color(1.0, 1.0, 1.0, alpha * 0.5))

	# 7. Grietas ocasionales
	if _crack_flash > 0.0:
		_draw_cracks(_crack_flash * alpha)

func _draw_ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points = PackedVector2Array()
	var segments = 64
	for i in range(segments + 1):
		var angle = (float(i) / segments) * TAU
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	draw_colored_polygon(points, color)

func _draw_veins(alpha: float) -> void:
	var vein_data = [
		# [ángulo base, longitud, ramificaciones]
		[0.1, 0.6, 2],
		[0.5, 0.8, 3],
		[1.0, 0.5, 1],
		[1.8, 0.7, 2],
		[2.3, 0.4, 1],
		[2.8, 0.9, 3],
		[3.2, 0.6, 2],
		[3.8, 0.7, 2],
		[4.5, 0.5, 1],
		[5.0, 0.8, 3],
		[5.5, 0.4, 1],
	]

	for v in vein_data:
		var angle: float = v[0]
		var length: float = v[1]
		var branches: int = int(v[2])

		var start = _eye_center + Vector2(cos(angle) * IRIS_RADIUS, sin(angle) * IRIS_RADIUS)
		var end_dir = Vector2(cos(angle), sin(angle))
		var end = _eye_center + end_dir * (SCLERA_RX - 10.0) * length

		var vein_alpha = alpha * 0.35
		draw_line(start, end, Color(COLOR_VEIN.r, COLOR_VEIN.g, COLOR_VEIN.b, vein_alpha), 1.5)

		# Ramificaciones
		for b in range(branches):
			var t = 0.3 + float(b) / max(1, branches - 1) * 0.5
			var branch_start = start.lerp(end, t)
			var branch_angle = angle + PI * 0.3 * (1.0 if b % 2 == 0 else -1.0)
			var branch_end = branch_start + Vector2(cos(branch_angle), sin(branch_angle)) * 30.0 * length
			draw_line(branch_start, branch_end, Color(COLOR_VEIN.r, COLOR_VEIN.g, COLOR_VEIN.b, vein_alpha * 0.7), 1.0)

func _draw_cracks(alpha: float) -> void:
	var crack_segments = [
		PackedVector2Array([
			_eye_center + Vector2(-120, -80), _eye_center + Vector2(-80, -100),
			_eye_center + Vector2(-40, -90), _eye_center + Vector2(-10, -95),
			_eye_center + Vector2(15, -85), _eye_center + Vector2(30, -70)
		]),
		PackedVector2Array([
			_eye_center + Vector2(50, -60), _eye_center + Vector2(80, -75),
			_eye_center + Vector2(110, -65), _eye_center + Vector2(130, -40),
			_eye_center + Vector2(140, -20)
		]),
		PackedVector2Array([
			_eye_center + Vector2(-60, 70), _eye_center + Vector2(-40, 90),
			_eye_center + Vector2(-15, 95), _eye_center + Vector2(10, 85),
			_eye_center + Vector2(25, 70), _eye_center + Vector2(45, 55)
		]),
	]

	for seg in crack_segments:
		for i in range(seg.size() - 1):
			draw_line(seg[i], seg[i + 1], Color(COLOR_CRACK.r, COLOR_CRACK.g, COLOR_CRACK.b, alpha), 2.0)
		# Brillo en los nodos
		for p in seg:
			draw_circle(p, 3.0, Color(1.0, 0.7, 0.3, alpha * 0.5))

func show_eye() -> void:
	_target_visible = true
	_crack_flash = 0.0
	_crack_timer = 0.0
	_next_crack = randf_range(4.0, 9.0)
	_smoke_particles.emitting = true
	_ember_particles.emitting = true

func hide_eye() -> void:
	_target_visible = false
	_crack_flash = 0.0
	_crack_timer = 0.0
	_smoke_particles.emitting = false
	_ember_particles.emitting = false

func trigger_crack_flash() -> void:
	_crack_flash = 1.0
