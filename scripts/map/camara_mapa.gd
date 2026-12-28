extends Control
## Encuadre local dentro del ScrollContainer. El desplazamiento guardado y el HUD
## no participan en el movimiento de la cámara.
var ventana:ScrollContainer
var curva:Curve2D
var objetivo:=0.
var distancia:=0.
var velocidad:=0.
var tiempo:=0.
var llegada:Tween
var sombra:=ColorRect.new()

func montar(scroll:ScrollContainer) -> void:
	ventana=scroll
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	name="CamaraMapa"
	sombra.name="Penumbra"
	sombra.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sombra.z_index=50
	sombra.material=ShaderMaterial.new()
	sombra.material.shader=preload("res://shaders/ui/penumbra_mapa.gdshader")
	sombra.hide()
	add_child(sombra)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	# Godot activa _process al entrar al árbol. El mapa puede tardar
	# un fotograma más en montar las rutas después de la recompensa.
	set_process(curva != null)

func paso(camino:Curve2D, marca:float) -> void:
	if curva!=camino:
		restablecer()
		curva=camino
		set_process(true)
	objetivo=marca

func _process(delta:float) -> void:
	if curva == null:
		set_process(false)
		return
	# Amortiguación crítica en distancia de arco para redondear cada pisada.
	var error:=distancia-objetivo
	var impulso:=velocidad+10.*error
	var factor:=exp(-10.*delta)
	distancia=objetivo+(error+impulso*delta)*factor
	velocidad=(velocidad-10.*impulso*delta)*factor
	tiempo+=delta
	var peso:=smoothstep(0.,.74,tiempo)
	var punto:=curva.sample_baked(distancia)
	var z:=1.+.18*peso
	scale=Vector2.ONE*z
	position=_encuadre(punto,z,.42*peso)

func _encuadre(punto:Vector2, z:float, seguimiento:float) -> Vector2:
	var origen:=-get_parent_control().position
	var visible:=ventana.size.min(size)
	var centro:=origen+visible*.5
	var desplazamiento:=(centro-punto)*seguimiento
	var ancla:=centro*(1.-z)+desplazamiento
	return ancla.clamp(origen+visible-size*z,origen)

func acercar(punto:Vector2) -> void:
	set_process(false)
	if llegada: llegada.kill()
	var z:=1.58
	sombra.material.set_shader_parameter("destino",punto+Vector2(0.,12.))
	sombra.modulate.a=0.
	sombra.show()
	llegada=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	llegada.tween_property(sombra,"modulate:a",1.,.48)
	llegada.tween_property(self,"scale",Vector2.ONE*z,.53)
	llegada.tween_property(self,"position",_encuadre(punto,z,.72),.53)

func restablecer() -> void:
	set_process(false)
	if llegada: llegada.kill()
	sombra.hide()
	curva=null
	distancia=0.
	velocidad=0.
	tiempo=0.
	scale=Vector2.ONE
	position=Vector2.ZERO
