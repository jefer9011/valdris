extends Node
## Mezcla estéreo de La piedra. Las uñas y el viento tienen voces reservadas.
const PAPEL = [
	[preload("papel00.wav"),preload("papel01.wav")],
	[preload("papel10.wav"),preload("papel11.wav")],
	[preload("papel20.wav"),preload("papel21.wav")],
	[preload("papel30.wav"),preload("papel31.wav")],
	[preload("papel40.wav"),preload("papel41.wav")]
]
const ELEGIR = preload("elegir.wav")
const TOQUE = preload("toque.wav")
const ECO = preload("eco.wav")
var silenciado := false
var aire: AudioStreamPlayer
var unas: AudioStreamPlayer
var voces: Array[AudioStreamPlayer] = []
var alterna := 0

func _voz() -> AudioStreamPlayer:
	var voz := AudioStreamPlayer.new()
	voz.bus = &"SFX"
	add_child(voz)
	return voz

func _ready() -> void:
	AudioManager.stop_loop(AudioManager.MUSIC_MENU)
	aire = _voz()
	var viento: AudioStreamWAV = preload("aire.wav").duplicate()
	viento.loop_mode = AudioStreamWAV.LOOP_FORWARD
	viento.loop_end = roundi(viento.get_length()*viento.mix_rate)
	aire.stream = viento
	aire.pitch_scale = .845
	aire.volume_db=-80.
	aire.play()
	create_tween().tween_property(aire,"volume_linear",1.,1.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	unas = _voz()
	unas.stream = preload("unas.wav")
	for i in 10:
		voces.append(_voz())

func silenciar() -> void:
	silenciado = not silenciado
	aire.stream_paused = silenciado
	if silenciado:
		unas.stop()
		for voz in voces:
			voz.stop()

func roce() -> void:
	if not silenciado and not unas.playing:
		unas.play()

func papel(i: int) -> void:
	efecto(PAPEL[i][alterna])
	alterna = 1-alterna

func efecto(clip: AudioStream) -> void:
	if silenciado: return
	for voz in voces:
		if not voz.playing:
			voz.stream = clip
			voz.play()
			return

func _exit_tree() -> void:
	for voz in get_children():
		voz.stop()
		voz.stream = null
