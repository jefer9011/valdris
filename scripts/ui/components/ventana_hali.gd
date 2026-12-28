extends Node
## Reloj local. Las visitas no consumen el azar de la expedición.
var rng := RandomNumberGenerator.new()
var espera: float
var visita := -1.0
var rey := false
var reloj := 0.0
@onready var icono := get_parent() as TextureRect
@onready var vidrio := icono.material as ShaderMaterial

func _ready() -> void:
	rng.randomize()
	espera = rng.randf_range(8.0, 23.0)

func _process(delta: float) -> void:
	if not icono.is_visible_in_tree() or icono.material != vidrio:
		return
	reloj += delta
	vidrio.set_shader_parameter("reloj", reloj)
	if visita < 0.0:
		espera -= delta
		if espera > 0.0:
			return
		rey = rng.randi_range(1, 48) == 1
		vidrio.set_shader_parameter("rey", rey)
		visita = 0.0
	if not rey and visita < 2.15 and visita + delta >= 2.15:
		if not vidrio.get_shader_parameter("combate"):
			AudioManager.play("v162/nudillos_hali")
	visita += delta
	if visita >= (3.0 if rey else 6.2):
		visita = -1.0
		espera = rng.randf_range(26.0, 63.0)
	vidrio.set_shader_parameter("visita", visita)
