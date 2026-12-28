extends Node
## Anillo Verde. La partitura y el viento conservan los ajustes globales de Music y SFX.
const SCORE := &"V162_Partitura"
const FX := &"V162_Sala"
const FOE := &"V162_Rival"
const CLEA := &"V162_Clea"
const BELL := &"V162_Campana"
# Dorado, Murmullos, Rabia, Locura y Dominio. Constantes de shape44.
const HZ := [18800.,10600.,14800.,4200.,1350.]
const BASS := [0.,1.,3.,1.,-2.]
const WET := [0.,.09,.035,.20,.28]
const LEVEL := [1.,.92,1.05,.77,.48]
const DEPTH := [.01,.45,.94,1.7,1.7]

var low := AudioEffectLowPassFilter.new()
var bass := AudioEffectLowShelfFilter.new()
var echo := AudioEffectDelay.new()
var air := AudioStreamPlayer.new()
var rumble := AudioStreamPlayer.new()
var band := -1
var score_bus: int
var filtro_vacio:=AudioEffectLowPassFilter.new()
var indice_vacio:int
var vacio:=0.
var origen_vacio:=0
var wet := 0.
var gain := 1.
var depth := .01
var bass_db := 0.
var duck := 1.
var impact_left := 0.
var bell_left := 0.
var fade := 0.

func _bus(label:StringName, dest:StringName, effects:Array) -> int:
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index,label)
	AudioServer.set_bus_send(index,dest)
	for fx in effects: AudioServer.add_bus_effect(index,fx)
	return index

func _ready() -> void:
	set_process(false)
	bass.cutoff_hz = 190.
	bass.db = 1
	low.db = 1
	low.resonance = .707
	echo.dry = 1.
	echo.tap1_active = false
	echo.tap1_pan = 0.
	echo.tap1_delay_ms = 320.
	echo.tap2_active = false
	echo.feedback_active = false
	score_bus = _bus(SCORE,&"Music",[bass,low,echo])
	indice_vacio=AudioServer.get_bus_effect_count(score_bus)
	filtro_vacio.resonance=.4
	AudioServer.add_bus_effect(score_bus,filtro_vacio)
	AudioServer.set_bus_effect_enabled(score_bus,indice_vacio,false)
	var compressor := AudioEffectCompressor.new()
	compressor.threshold = -13.
	compressor.ratio = 9.
	compressor.attack_us = 2000.
	compressor.release_ms = 250.
	compressor.mix = .6
	_bus(FX,&"SFX",[compressor])
	var sides := {FOE:.34,CLEA:-.33,BELL:-.22}
	for side in sides:
		var panner := AudioEffectPanner.new()
		panner.pan = sides[side]
		_bus(side,FX,[panner])
	for layer in [air,rumble]:
		layer.bus = &"SFX"
		add_child(layer)

# Bluetooth con micrófono puede bajar la mezcla a 24 kHz o menos.
# Mantener margen respecto a Nyquist incluso durante una transición.
func _safe_cutoff(hz:float) -> float:
	return minf(hz, AudioServer.get_mix_rate() * 0.45)

func shape(next:int) -> void:
	var first := band < 0
	band = next
	if not first: return
	low.cutoff_hz = _safe_cutoff(HZ[band])
	bass_db = BASS[band]
	wet = WET[band]
	gain = LEVEL[band]
	depth = DEPTH[band]
	if not air.stream:
		var wav: AudioStreamWAV = load("res://audio/espacio/viento.wav").duplicate()
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = roundi(wav.get_length()*wav.mix_rate)
		air.stream = wav
		rumble.stream = wav
		rumble.pitch_scale = .52
	_apply()
	air.play()
	rumble.play(6.)
	set_process(true)

# Atenuación independiente de la cordura y de los controles de volumen.
func abrir_vacio(origen:int, fuerza:float) -> void:
	if fuerza<=0.:
		if origen!=origen_vacio:return
		origen_vacio=0
	else:origen_vacio=origen
	if vacio==fuerza:return
	if (vacio==0.)!=(fuerza==0.):
		AudioServer.set_bus_effect_enabled(score_bus,indice_vacio,fuerza>0.)
	vacio=fuerza
	filtro_vacio.cutoff_hz=_safe_cutoff(19000.*pow(.042,vacio))
	_aplicar_niveles()

func reset() -> void:
	abrir_vacio(origen_vacio,0.)
	set_process(false)
	air.stop()
	rumble.stop()
	fade = 0.
	band = -1
	duck = 1.
	impact_left = 0.
	bell_left = 0.
	# El menú comparte el bus de música. No hereda el filtro de Locura.
	low.cutoff_hz = _safe_cutoff(HZ[0])
	bass_db = BASS[0]
	wet = WET[0]
	gain = LEVEL[0]
	depth = DEPTH[0]
	_apply()

func _process(delta:float) -> void:
	# setTargetAtTime de Web Audio. Una transición nueva retoma los valores actuales.
	var blend := 1.-exp(-delta/.5)
	low.cutoff_hz = lerpf(_safe_cutoff(low.cutoff_hz),_safe_cutoff(HZ[band]),1.-exp(-delta/.48))
	bass_db = lerpf(bass_db,BASS[band],blend)
	wet = lerpf(wet,WET[band],blend)
	gain = lerpf(gain,LEVEL[band],1.-exp(-delta/.45))
	depth = lerpf(depth,DEPTH[band],1.-exp(-delta/.65))
	fade = minf(1.,fade+delta*2.)
	var target := .68 if bell_left>0. else .80 if impact_left>0. else 1.
	duck = lerpf(duck,target,1.-exp(-delta/(.025 if target<duck else .21)))
	bell_left = maxf(0.,bell_left-delta)
	impact_left = maxf(0.,impact_left-delta)
	_apply()

var ambiente_coro:=1.

func _apply() -> void:
	bass.gain = db_to_linear(bass_db)
	echo.tap1_active = wet > .001
	echo.tap1_level_db = linear_to_db(maxf(.001,wet))
	_aplicar_niveles()

func _aplicar_niveles() -> void:
	AudioServer.set_bus_volume_db(score_bus,linear_to_db(gain*duck)-14.*vacio)
	air.volume_db = linear_to_db(maxf(.00001,.34*.82*.16*fade*ambiente_coro))-19.*vacio
	rumble.volume_db = linear_to_db(maxf(.00001,.14*.16*depth*fade*ambiente_coro))-19.*vacio

func ring_bell() -> void:
	if band >= 0: bell_left = .9

func route(key:String) -> StringName:
	if band < 0: return &"SFX"
	if key in ["impacto","herida","grave","bloqueo","corte","presa","counter"] or key.begins_with("sangre"):
		impact_left = .11
	if key == "mano":
		var x := get_viewport().get_mouse_position().x / maxf(1.,get_viewport().get_visible_rect().size.x)
		return CLEA if x < .4 else FOE if x > .6 else FX
	if key in ["papel","robo","elegir","cross"] or key.begins_with("piano"):
		return FX
	if key in ["herida","grave","bloqueo","escudo","ataque","pesado","luz","presa","counter"] or key.begins_with("eco") or key.begins_with("acero") or key.begins_with("sangre"):
		return CLEA
	return FOE
