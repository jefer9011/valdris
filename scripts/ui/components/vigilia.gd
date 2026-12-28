extends Node
@onready var icono := get_parent() as TextureRect
@onready var mat := icono.material as ShaderMaterial
var reloj := 0.0
var armado := false
var ajuste: Tween

func _ready() -> void:
	mat.set_shader_parameter("armada",0.0)
	mat.set_shader_parameter("alivio",false)

func _process(delta: float) -> void:
	if not icono.is_visible_in_tree() or icono.material != mat:
		return
	var previo := reloj
	reloj = fmod(reloj+delta,9.7)
	mat.set_shader_parameter("reloj",reloj)
	if not mat.get_shader_parameter("combate") and previo < 4.26 and reloj >= 4.26 and mat.get_shader_parameter("foco") > 0.5:
		AudioManager.play("v162/espuela_roce")

func preparar(activo: bool, audible := true) -> void:
	if activo == armado: return
	armado = activo
	if ajuste: ajuste.kill()
	if activo and audible: AudioManager.play("v162/espuela_tensar")
	ajuste = create_tween()
	ajuste.tween_method(func(v: float): mat.set_shader_parameter("armada",v),
		float(mat.get_shader_parameter("armada")),1.0 if activo else 0.0,.15 if activo else .24)
