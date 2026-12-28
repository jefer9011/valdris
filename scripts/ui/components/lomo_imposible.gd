extends Node
## El cambio de cama es independiente del foco y del azar de la partida.
var azar := RandomNumberGenerator.new()
var espera: float
var traslado := -1.0
var lado := 1.0
var reloj := 0.0
@onready var icono := get_parent() as TextureRect
@onready var tela := icono.material as ShaderMaterial

func _ready() -> void:
	azar.randomize()
	espera = azar.randf_range(8.0, 16.0)

func _process(delta: float) -> void:
	if not icono.is_visible_in_tree() or icono.material != tela:
		return
	reloj += delta
	tela.set_shader_parameter("reloj", reloj)
	if traslado < 0.0:
		espera -= delta
		if espera > 0.0:
			return
		traslado = 0.0
		if not tela.get_shader_parameter("combate"):
			AudioManager.play("v162/lomo_traslado")
	traslado += delta
	# Una única presión con signo. La cubierta se queda vacía entre ambas.
	var presion := lado * (1.0 - smoothstep(0.0, 1.14, traslado) - smoothstep(1.78, 3.55, traslado))
	tela.set_shader_parameter("presion", presion)
	if traslado >= 3.55:
		lado = -lado
		traslado = -1.0
		espera = azar.randf_range(19.0, 42.0)
