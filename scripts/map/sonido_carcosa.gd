extends Node
## Las capas pertenecen al mapa y se apagan al entrar en otra sala.
const LAGO = preload("res://audio/carcosa/lago.wav")
const AIRE = preload("res://audio/carcosa/arcos.wav")
const TORRE = preload("res://audio/carcosa/torre.wav")
const GESTOS = {
	"B": [preload("res://audio/carcosa/filo.wav"), -9.0],
	"E": [preload("res://audio/carcosa/cuernos.wav"), -16.0],
	"R": [preload("res://audio/carcosa/lumbre.res"), -5.0],
	"T": [preload("res://audio/carcosa/brote.res"), -8.0],
	"A": [preload("res://audio/carcosa/umbral.wav"), -12.0],
}
# Tomas de cuero mojado, piedra rugosa y agua somera de ElevenLabs.
const PASOS:=[
	preload("res://audio/carcosa/losa0.res"),preload("res://audio/carcosa/losa1.res"),
	preload("res://audio/carcosa/losa2.res"),preload("res://audio/carcosa/losa3.res"),
	preload("res://audio/carcosa/losa4.res")
]
var botas:Array[AudioStreamPlayer]=[]
var pie:=0

func pisar(indice:int,ultimo:bool,humedad:float) -> void:
	if indice==0: pie=azar.randi_range(0,1)
	var variante:=(indice+pie)%2
	var voz:=botas[variante if humedad>.48 else variante+2]
	voz.pitch_scale=azar.randf_range(.86,.97)*(.92 if ultimo else 1.)
	voz.volume_db=(-5. if ultimo else -7.)+azar.randf_range(-.8,.6)
	voz.play()
	if humedad>.53:
		var agua:=botas[4]
		agua.pitch_scale=azar.randf_range(.84,1.07)
		agua.volume_db=lerpf(-24.,-13.,humedad)
		agua.play()

var roce_senda:=AudioStreamPlayer.new()
var ruta_sonora:MapNodeData
var pausa_senda:=0.

# Escuchar solo movimientos reales del ratón. El foco inicial y el desplazamiento
# automático al abrir el mapa no deben reproducir el aviso de ruta.
func _input(event:InputEvent) -> void:
	if not event is InputEventMouseMotion: return
	var mapa=get_parent()
	if not _activo() or not is_instance_valid(mapa.paths) or mapa.shell.modal.visible or mapa.deck_viewer.visible:
		ruta_sonora=null
		return
	for capa in [mapa.codex_ui,mapa._event_ui,mapa._rest_ui,mapa._relic_selection_ui]:
		if is_instance_valid(capa) and capa.visible:
			ruta_sonora=null
			return
	var elegida:MapNodeData
	var sobre_sala:=false
	if mapa.scroll_container.get_global_rect().has_point(event.position):
		for sala in mapa._node_visuals:
			if sala.button.get_global_rect().has_point(event.position):
				sobre_sala=true
				if sala.node_data.is_available and not sala.node_data.is_visited:
					elegida=sala.node_data
				break
		if not sobre_sala:
			var local:Vector2=mapa.paths.get_global_transform_with_canvas().affine_inverse()*event.position
			var distancia:=16.
			for ruta in mapa.paths.routes:
				if not ruta.abierta or not ruta.to.is_available or ruta.to.is_visited: continue
				var d:=local.distance_to(ruta.curva.get_closest_point(local))
				if d<distancia:
					distancia=d
					elegida=ruta.to
	if ruta_sonora==elegida: return
	ruta_sonora=elegida
	if not elegida or pausa_senda>0.: return
	pausa_senda=.14
	roce_senda.pitch_scale=azar.randf_range(.84,.94)
	roce_senda.play()

var azar := RandomNumberGenerator.new()
var lago := AudioStreamPlayer.new()
var viento := AudioStreamPlayer.new()
var acento := AudioStreamPlayer.new()
var torre := AudioStreamPlayer.new()
var roces: Array[AudioStreamPlayer] = []
var apuntada: Control
var roce := 0.
var silencio := 0.
var espera := 0.0
var nivel := 0.0
var tiempo := 0.0

func _ready() -> void:
	azar.randomize()
	espera = azar.randf_range(7.0, 16.0)
	for voz in [lago, viento, torre]:
		voz.bus = &"SFX"
		voz.volume_db = -80.0
		add_child(voz)
	roce_senda.stream=preload("res://audio/carcosa/senda.res")
	roce_senda.bus=&"SFX"
	roce_senda.volume_db=-7.
	add_child(roce_senda)
	torre.stream = TORRE
	add_child(acento)
	for sonido in PASOS:
		var pisada:=AudioStreamPlayer.new()
		pisada.stream=sonido
		pisada.bus=&"SFX"
		add_child(pisada)
		botas.append(pisada)
	for clip in [preload("res://audio/escucha/bell20.wav"),preload("res://audio/escucha/bell01.wav")]:
		var voz:=AudioStreamPlayer.new()
		voz.stream=clip
		voz.bus=&"SFX"
		voz.pitch_scale=.88 if roces.is_empty() else .78
		add_child(voz)
		roces.append(voz)
	_bucle(lago, LAGO)
	_bucle(viento, AIRE)

func _bucle(voz: AudioStreamPlayer, fuente: AudioStreamWAV) -> void:
	var bucle: AudioStreamWAV = fuente.duplicate()
	bucle.loop_end = roundi(bucle.get_length() * bucle.mix_rate)
	bucle.loop_mode = AudioStreamWAV.LOOP_FORWARD
	voz.stream = bucle
	voz.play(azar.randf_range(0.0, bucle.get_length() * 0.8))

func _activo() -> bool:
	return get_parent().is_visible_in_tree() and not get_parent()._transitioning and AudioManager.current_context in ["map", "verde_mapa"]

func _process(delta: float) -> void:
	var activo := _activo()
	pausa_senda=maxf(0.,pausa_senda-delta)
	if not activo: ruta_sonora=null
	_tintineo(delta,activo)
	tiempo += delta
	var destino:=1.0 if activo else 0.0
	if is_instance_valid(get_parent().paths) and get_parent().paths.caminando and get_parent().miniaturas.seleccion<0.:
		destino=.48
	nivel = move_toward(nivel, destino, delta * (0.82 if activo else 3.4))
	var db := linear_to_db(maxf(0.0001, nivel))
	lago.volume_db = db - 16.0 + 1.6 * sin(tiempo * 0.49)
	viento.volume_db = db - 21.0 + 3.5 * sin(tiempo * 0.29)
	torre.volume_db = db - 18.0
	if not activo: return
	espera -= delta
	if espera <= 0.0 and not torre.playing:
		torre.pitch_scale = azar.randf_range(0.94, 1.01)
		torre.play()
		espera = azar.randf_range(31.0, 74.0)

func _tintineo(delta:float, activo:bool) -> void:
	var sala=get_parent().miniaturas.foco
	if not activo or not is_instance_valid(sala) or not sala.sobre_elite:
		sala=null
	silencio=maxf(0.,silencio-delta)
	if not is_instance_valid(apuntada): apuntada=null
	if sala!=apuntada:
		apuntada=sala
		roce=0.
	var previo:=roce
	if sala: roce+=delta
	for i in roces.size():
		var voz:=roces[i]
		var inicio:=.095+.175*i
		if sala and previo<inicio and roce>=inicio and silencio<=0. and not voz.playing:
			voz.volume_db=-17. if i==0 else -21.
			voz.play()
			if i==1: silencio=.55
		if voz.playing:
			voz.volume_db-=delta*(26. if sala else 230.)
			if voz.volume_db < -65.: voz.stop()

func confirmar(sala: Control) -> void:
	var gesto: Array = GESTOS[sala.categoria]
	var x := sala.get_global_rect().get_center().x / get_viewport().get_visible_rect().size.x
	acento.bus = &"V162_Clea" if x < 0.43 else (&"V162_Rival" if x > 0.72 else &"SFX")
	acento.stream = gesto[0]
	acento.volume_db = gesto[1]
	acento.play()

func _exit_tree() -> void:
	for voz in get_children():
		if voz is AudioStreamPlayer:
			voz.stop()
			voz.stream = null
