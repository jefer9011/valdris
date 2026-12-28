extends Node

var material:=ShaderMaterial.new()
var voz:=AudioStreamPlayer.new()
var fijado:=false
var encima:=false
var tiempo:=0.
var atencion:=0.
var proxima:=1.06
var azar:=RandomNumberGenerator.new()

func _ready():
	material.shader=preload("res://shaders/ui/ojo_jefe.gdshader")
	voz.bus=&"SFX"
	add_child(voz)
	set_process(false)

func observar(activo:bool):
	if fijado or activo==encima:return
	encima=activo
	if activo:
		tiempo=0.
		proxima=azar.randf_range(.89,1.28)
		if not voz.playing:
			voz.stream=preload("res://audio/peregrinos/abismo.wav")
			voz.pitch_scale=.76
			voz.volume_db=-8.5
			voz.play()
	set_process(true)

func _process(dt:float):
	var animar:=MapRitualDesign.motion_enabled
	atencion=move_toward(atencion,1. if encima else 0.,dt*(1.53 if encima else 2.55) if animar else 1.)
	tiempo+=dt
	material.set_shader_parameter("atencion",atencion)
	material.set_shader_parameter("reloj",tiempo if animar else 0.)
	var fase:=clampf((tiempo-proxima)/1.19,0.,1.)
	if fase>=1.:proxima=tiempo+azar.randf_range(1.7,3.7)
	material.set_shader_parameter("llanto",fase if animar and encima and not fijado else 0.)
	if not encima:
		voz.volume_db-=dt*85.
		if atencion<=0.:
			voz.stop()
			set_process(false)

func fijar():
	fijado=true
	encima=true
	set_process(true)

func abrir():
	# El plano se destruye antes de que Entrevelos capture el escenario.
	var capa:=CanvasLayer.new()
	capa.layer=180
	add_child(capa)
	var pantalla:=ColorRect.new()
	pantalla.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var efecto:=ShaderMaterial.new()
	efecto.shader=preload("res://shaders/ui/estremecer.gdshader")
	pantalla.material=efecto
	capa.add_child(pantalla)
	pantalla.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	voz.stream=preload("res://audio/peregrinos/hondo.wav")
	voz.pitch_scale=1.21
	voz.volume_db=-7.
	voz.play()
	var pulso:=create_tween().set_parallel()
	pulso.tween_method(func(v):material.set_shader_parameter("alarma",v),0.,1.,.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pulso.tween_method(func(v):efecto.set_shader_parameter("t",v),0.,1.,.86).set_delay(.085)
	await pulso.finished
	capa.queue_free()
