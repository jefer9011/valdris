extends Node

# Nombres de pistas externas — úsalos como constantes en todo el proyecto
const MUSIC_MENU    = "v162/mapa"
const MUSIC_MAP     = "v162/mapa"
const MUSIC_REST    = "v162/augurio"
const MUSIC_COMBAT  = "v162/combate"
const MUSIC_BOSS    = "v162/jefe"
const MUSIC_WHISPERS = "whispers_ambient"
const SFX_HEARTBEAT  = "heartbeat"
const SFX_BOSS_INTRO = "boss_intro"
const SFX_WHISPER    = "whisper_woman"
const SFX_SANITY_HIT = "eye_exhale"
const SFX_GLITCH     = "glitch"

var _sfx_variants: Dictionary = {}
var _last_variant: Dictionary = {}
var _last_play_ms: Dictionary = {}
var _audio_rng := RandomNumberGenerator.new()

# Fotogramas PCM a 48 kHz tras recortar la entrada y fundir los extremos de la V162.
const LOOP_162 = {"v162/combate":740571,"v162/mapa":1404000,"v162/augurio":1490400,"v162/jefe":1212000}
const SCORE_162 = {
	"verde_mapa":"mapa", "verde_recompensa":"mapa", "verde_augurio":"augurio",
	"verde_combate":"combate", "verde_jefe":"jefe"
}
const CUES_162 = {
	"card_hover":"mano", "card_draw":"robo", "card_discard":"papel",
	"card_play":"papel", "card_attack":"papel", "card_skill":"papel",
	"card_power":"luz", "card_sanity":"papel", "shield_gain":"escudo",
	"shield_block":"bloqueo", "enemy_hit":"impacto", "player_hit":"herida",
	"button_click":"elegir", "turn_end":"papel", "enemy_attack":"ataque",
	"victory":"luz", "defeat":"grave", "lore_reveal":"eco0", "refuge_departure":"papel",
	"boss_intro":"grave", "eye_exhale":"piano3", "glitch":"eco2", "menu_glitch":"eco1",
	"whisper_woman":"eco3"
}
var _mind_162 := -1
var mix162 := preload("res://scripts/audio/mezcla_v162.gd").new()
var _players: Array = []
var _sounds: Dictionary = {}
var _external_cache: Dictionary = {}
var _player_index: int = 0
var _active_loops: Dictionary = {} # { sound_name: AudioStreamPlayer }
const POOL_SIZE = 12
var current_context: String = ""
var _crossfade_tweens: Array[Tween] = []
var _fading_players: Array[AudioStreamPlayer] = []

var _closing := false

func request_quit() -> void:
	if _closing: return
	await prepare_shutdown()
	get_tree().quit()

func prepare_shutdown() -> void:
	_closing = true
	stop_all()
	# La portada y varios encuentros tienen reproductores propios fuera del pool.
	# Pararlos antes de salir del árbol deja al mezclador liberar sus referencias.
	var root:=get_tree().root
	for kind in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
		for voice in root.find_children("*",kind,true,false):
			voice.stop()
	# El mezclador necesita procesar la parada antes de destruir los reproductores.
	await get_tree().create_timer(0.15, true, false, true).timeout

func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_tree().root.close_requested.connect(request_quit)
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")

	add_child(mix162)
	for i in range(POOL_SIZE):
		var p = AudioStreamPlayer.new()
		p.bus = "SFX"
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)

	_audio_rng.randomize()

# La Congregación dirige sus propios canales, sin una segunda pista de fondo.
func _ring_context(context: String) -> bool:
	return context in SCORE_162 or context in ["vals", "verde_cisterna", "verde_coro"]

func in_ring() -> bool:
	return _ring_context(current_context)

# Dos variaciones precargadas por escuela. Alternar sin consumir azar de combate.
const GUARD_BANK = [
	[preload("res://audio/v162/perfecto00.wav"), preload("res://audio/v162/perfecto01.wav")],
	[preload("res://audio/v162/perfecto10.wav"), preload("res://audio/v162/perfecto11.wav")],
	[preload("res://audio/v162/perfecto20.wav"), preload("res://audio/v162/perfecto21.wav")],
	[preload("res://audio/v162/perfecto30.wav"), preload("res://audio/v162/perfecto31.wav")]
]
var guard_next := [0,0,0,0]

func perfect_guard(school:int) -> void:
	if _closing: return
	var player:AudioStreamPlayer=_players[_player_index % POOL_SIZE]
	for candidate in _players:
		if not candidate.playing:
			player=candidate
			break
	_player_index+=1
	if player.playing: player.stop()
	player.bus=mix162.route("bloqueo")
	player.stream=GUARD_BANK[school][guard_next[school]]
	guard_next[school]=1-guard_next[school]
	player.pitch_scale=1.0
	player.volume_db=-5.0
	player.play()

# Movimiento de folios. El panorama y los acentos de llegada están en las tomas.
const FOLIOS = {
	# ElevenLabs: pergamino y tapas de folio228, con brasas de Peregrinos.
	"sacar": [preload("res://audio/naipes/sacar0.res"), preload("res://audio/naipes/sacar1.res")],
	"giro": [preload("res://audio/naipes/giro0.res"), preload("res://audio/naipes/giro1.res")],
	"caer": [preload("res://audio/naipes/caer0.res"), preload("res://audio/naipes/caer1.res")],
	"arder": [preload("res://audio/naipes/arder0.res"), preload("res://audio/naipes/arder1.res")],
	# ElevenLabs · LETHRCreak Supple leather binding / FOLYProp Antique leather doctor's bag
	"tira": [preload("res://audio/folio228/tira0.res"),preload("res://audio/folio228/tira1.res")],
	"broche": [preload("res://audio/folio228/broche0.res"),preload("res://audio/folio228/broche1.res")],
	# ElevenLabs · FOLYProp A heavy leather-bound book / LETHRImpt heavy leather book closing
	"abrir_libro": [preload("res://audio/folio228/tapa0.res")],
	"cerrar_libro": [preload("res://audio/folio228/tapa1.res")],
	# ElevenLabs · PAPRFric Old thick parchment / An old parchment scroll
	"hoja": [preload("res://audio/folio228/hoja0.res"),preload("res://audio/folio228/hoja1.res")],
	"oferta": [preload("res://audio/folio228/oferta0.res"), preload("res://audio/folio228/oferta1.res")],
	"guardar": [preload("res://audio/folio228/guardar0.res"), preload("res://audio/folio228/guardar1.res")],
	"pasar": [preload("res://audio/folio228/pasar0.res"), preload("res://audio/folio228/pasar1.res")],
	"roce": [preload("res://audio/folio227/roce0.res"), preload("res://audio/folio227/roce1.res")],
	"alzar": [preload("res://audio/folio227/alzar0.res"), preload("res://audio/folio227/alzar1.res")],
	"arrastre": [preload("res://audio/folio227/arrastre0.res"), preload("res://audio/folio227/arrastre1.res")],
	"volver": [preload("res://audio/folio227/volver0.res"), preload("res://audio/folio227/volver1.res")],
	"jugar": [preload("res://audio/folio227/jugar0.res"), preload("res://audio/folio227/jugar1.res")],
	"robo": [preload("res://audio/folio226/robo0.res"), preload("res://audio/folio226/robo1.res")],
	"descarte": [preload("res://audio/folio226/descarte0.res"), preload("res://audio/folio226/descarte1.res")],
	"brasa": [preload("res://audio/folio226/brasa0.res"), preload("res://audio/folio226/brasa1.res")],
	"ceniza": [preload("res://audio/folio226/ceniza0.res"), preload("res://audio/folio226/ceniza1.res")],
	"baraja": [preload("res://audio/folio226/baraja0.res"), preload("res://audio/folio226/baraja1.res")]
}
const FOLIO_DB = {
	"sacar": -15., "giro": -13., "caer": -9., "arder": -8.,
	"tira": -21., "broche": -15.,
	"abrir_libro": -10., "cerrar_libro": -9.,
	"hoja": -13.,
	"oferta": -12., "guardar": -9., "pasar": -11.,
	"roce": -14., "alzar": -9., "arrastre": -14., "volver": -11., "jugar": -8.,
	"robo": -8., "descarte": -10., "brasa": -8., "ceniza": -8., "baraja": -8.5}
var _folio_next := {}

func folio(gesture: String, speed := 1.0) -> void:
	if _closing: return
	# Un roce por entrada, sin repetir por cada cambio de inclinación.
	if gesture in ["roce","tira","broche"]:
		var now := Time.get_ticks_msec()
		var intervalo := 145 if gesture == "tira" else 95
		if now - int(_last_play_ms.get(gesture, -200)) < intervalo: return
		_last_play_ms[gesture] = now
	var free_player: AudioStreamPlayer
	var layers := 0
	var takes: Array = FOLIOS[gesture]
	for player in _players:
		if not player.playing:
			if not free_player: free_player = player
		elif player.stream in takes:
			layers += 1
	# Dejar sitio para golpes y voces incluso al vaciar una mano completa.
	if not free_player or layers >= 5: return
	var take := int(_folio_next.get(gesture, 0))
	_folio_next[gesture] = (take+1)%takes.size()
	free_player.stream = takes[take]
	free_player.bus = mix162.route("mano" if gesture == "roce" else "papel")
	free_player.volume_db = FOLIO_DB[gesture] - 3.5 * layers
	free_player.pitch_scale = speed + .012 * layers
	free_player.play()

# Acentos breves del HUD. Se comparten las voces SFX sin interrumpir ataques.
const PULSOS = {
	"herida":[preload("res://audio/pulso/herida.res"),-10.,180],
	"cura":[preload("res://audio/pulso/cura.res"),-16.,420],
	"quiebre":[preload("res://audio/pulso/quiebre.res"),-15.,420],
	"calma":[preload("res://audio/pulso/calma.res"),-15.,420],
	"rotura":[preload("res://audio/pulso/rotura.res"),-9.,200],
	"carga":[preload("res://audio/pulso/carga.res"),-17.,300],
	"oro":[preload("res://audio/pulso/oro.res"),-8.,260]
}

func pulso(clave:String) -> void:
	if _closing:return
	var toma:Array=PULSOS[clave]
	var marca:="pulso/"+clave
	var ahora:=Time.get_ticks_msec()
	if ahora-int(_last_play_ms.get(marca,-1000))<toma[2]:return
	var libre:AudioStreamPlayer
	var capas:=0
	for canal in _players:
		if not canal.playing:
			if not libre:libre=canal
		elif canal.stream==toma[0]:return
		elif canal.stream and canal.stream.resource_path.begins_with("res://audio/pulso/"):capas+=1
	if not libre:return
	_last_play_ms[marca]=ahora
	libre.bus=&"SFX"
	libre.stream=toma[0]
	libre.volume_db=float(toma[1])-1.5*capas
	libre.pitch_scale=_audio_rng.randf_range(.975,1.025)
	libre.play()

func cambios(vida:int,cordura:int,oro:=0) -> void:
	if vida!=0:pulso("herida" if vida<0 else "cura")
	if cordura!=0:pulso("quiebre" if cordura<0 else "calma")
	if oro>0:pulso("oro")

func cue_162(key:String) -> void:
	play("v162/"+key)

const TOMAS_58 = ["mano","elegir","papel","robo","pesado","ataque","impacto","herida","escudo","bloqueo","grave","luz","eco0","eco1","eco2","eco3","piano0","piano1","piano2","piano3","piano4"]

func _rutas_tomas(sound_name:String) -> Array[String]:
	var base := "res://audio/" + sound_name
	if sound_name.begins_with("v162/piano"):
		return [base+".wav"]
	return [base+"0.wav", base+"1.wav"]

# Consultar el banco sin elegir variantes, reproducir ni cargar en el hilo principal.
func pendientes_combate58() -> Array[String]:
	var paths: Array[String] = []
	for clave in TOMAS_58:
		var key: String = "v162/"+clave
		if not _sfx_variants.has(key):
			paths.append_array(_rutas_tomas(key))
	return paths

func preparar_combate58() -> void:
	for clave in TOMAS_58:
		_preparar_tomas("v162/"+clave)

func _preparar_tomas(sound_name:String) -> void:
	if not _sfx_variants.has(sound_name):
		var takes:Array[AudioStream]=[]
		for path in _rutas_tomas(sound_name):
			takes.append(load(path))
		_sfx_variants[sound_name]=takes

func play(sound_name: String) -> void:
	if _closing: return
	var requested:=sound_name
	var now := Time.get_ticks_msec()
	var cooldown: int = {"card_hover": 90, "card_draw": 35, "card_discard": 45,
		"enemy_hit": 25, "shield_block": 25}.get(sound_name, 0)
	if _last_play_ms.has(sound_name) and now - int(_last_play_ms[sound_name]) < cooldown:
		return
	if sound_name in CUES_162:
		sound_name="v162/"+CUES_162[sound_name]
	var original:=sound_name.begins_with("v162/")
	if not original: return
	_preparar_tomas(sound_name)
	var stream: AudioStream
	if _sfx_variants.has(sound_name):
		var variants: Array = _sfx_variants[sound_name]
		var previous: int = _last_variant.get(sound_name, -1)
		var index := _audio_rng.randi_range(0, variants.size() - 1)
		if index == previous and variants.size() > 1:
			index = (index + 1 + _audio_rng.randi_range(0, variants.size() - 2)) % variants.size()
		_last_variant[sound_name] = index
		stream = variants[index]
	else:
		stream = _playback_stream(sound_name, false)
	if not stream: return
	_last_play_ms[requested] = now
	var player: AudioStreamPlayer = _players[_player_index % POOL_SIZE]
	for candidate in _players:
		if not candidate.playing:
			player = candidate
			break
	_player_index += 1
	if player.playing: player.stop()
	player.bus = mix162.route(sound_name.get_file()) if original else &"SFX"
	player.stream = stream
	player.volume_db = -6.0
	if original:
		player.volume_db = -8.5 if sound_name.get_file() in ["papel","robo","mano","elegir"] else -5.0
		if sound_name.begins_with("v162/canto") or sound_name.begins_with("v162/eco"):player.volume_db=-1
	player.pitch_scale = _audio_rng.randf_range(0.97, 1.03) if _sfx_variants.has(sound_name) else 1.0
	if sound_name.begins_with("v162/piano"): player.pitch_scale=1.
	player.play()

## La manipulación suena a papel; cada familia de carta tiene su propia resolución.
func play_card_sound(data: CardData) -> void:
	match data.card_type:
		CardData.CardType.ATTACK: play("card_attack")
		CardData.CardType.SKILL: play("card_skill")
		CardData.CardType.POWER: play("card_power")
		CardData.CardType.SANITY: play("card_sanity")
		_: play("card_play")

func play_loop(sound_name: String, initial_db:float=-10.) -> void:
	if _closing: return
	if _active_loops.has(sound_name): return
	var stream = _playback_stream(sound_name, true)
	if not stream: return

	if stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif stream is AudioStreamOggVorbis:
		stream.loop = true

	var p = AudioStreamPlayer.new()
	p.stream = stream
	p.bus = mix162.SCORE if sound_name.begins_with("v162/") else &"Music"
	p.volume_db = initial_db
	add_child(p)
	p.play()
	_active_loops[sound_name] = p

func stop_loop(sound_name: String) -> void:
	if _active_loops.has(sound_name):
		var p = _active_loops[sound_name]
		_active_loops.erase(sound_name)
		if is_instance_valid(p):
			p.stop()
			p.queue_free()

func crossfade_loop(from_name: String, to_name: String, duration: float = 1.0, target_db: float = -10.0, start_audible: bool = false) -> void:
	if _closing: return
	if to_name.is_empty(): return
	var stream = _playback_stream(to_name, true)
	if not stream:
		if not from_name.is_empty():
			stop_loop(from_name)
		return

	if _active_loops.has(to_name): return

	if stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif stream is AudioStreamOggVorbis:
		stream.loop = true

	var new_player = AudioStreamPlayer.new()
	new_player.stream = stream
	new_player.bus = mix162.SCORE if to_name.begins_with("v162/") else &"Music"
	new_player.volume_db = target_db if start_audible else -80.0
	add_child(new_player)
	new_player.play()
	_active_loops[to_name] = new_player

	var tween = create_tween().set_parallel(true)
	_crossfade_tweens = _crossfade_tweens.filter(func(active): return active.is_valid())
	_crossfade_tweens.append(tween)
	tween.tween_property(new_player, "volume_db", target_db, duration)

	if not from_name.is_empty() and _active_loops.has(from_name):
		var old_player = _active_loops[from_name]
		_fading_players.append(old_player)
		_active_loops.erase(from_name)
		tween.tween_property(old_player, "volume_db", -80.0, duration)
		tween.chain().tween_callback(func():
			if is_instance_valid(old_player):
				_fading_players.erase(old_player)
				old_player.stop()
				old_player.queue_free()
		)

func update_loop_params(sound_name: String, vol: float, pitch: float) -> void:
	if _active_loops.has(sound_name):
		var p = _active_loops[sound_name]
		if is_instance_valid(p):
			p.volume_db = vol
			p.pitch_scale = pitch

func is_loop_active(sound_name: String) -> bool:
	return _active_loops.has(sound_name) and is_instance_valid(_active_loops[sound_name]) and _active_loops[sound_name].playing

func stop_all(keep_space:bool = false) -> void:
	_map_bookmark = 0.
	if not keep_space:
		_mind_162 = -1
		mix162.reset()
	_last_play_ms.clear()
	for tween in _crossfade_tweens:
		if tween.is_valid(): tween.kill()
	_crossfade_tweens.clear()
	for player in _fading_players:
		if is_instance_valid(player):
			player.stop()
			player.queue_free()
	_fading_players.clear()
	for p in _players:
		if is_instance_valid(p):
			p.stop()
	var keys = _active_loops.keys()
	for s_name in keys:
		stop_loop(s_name)

## La expedición comparte una base musical; los acentos se reservan para encuentros especiales.
func music_for_context(context: String) -> String:
	if context in SCORE_162: return "v162/"+SCORE_162[context]
	match context:
		"menu", "boss_intro": return MUSIC_MENU
		"map", "results", "verde_victoria","verde_derrota","verde_logros": return MUSIC_MAP
		"combat", "special": return MUSIC_COMBAT
		"special_event": return MUSIC_REST
		"boss": return MUSIC_BOSS
		"rest", "quiet_event": return MUSIC_REST
	return ""

func combat_context(data: EnemyData,phase_two: bool = false) -> String:
	if data and data.resource_path.begins_with("res://resources/umbral/"):
		return "verde_jefe" if data.resource_path.ends_with("/segador.tres") else "verde_combate"
	if data and data.phase_two_health_ratio > 0: return "boss" if phase_two else "boss_intro"
	if data and data.resource_path in MapGenerator.ELITE_POOL: return "special"
	return "combat"

# Un solo reloj para las pistas de la expedición. Si se cambia de escena
# durante el fundido, partir de las ganancias actuales de todas las colas.
const PAGE_CONTEXTS := ["verde_victoria","verde_derrota","verde_logros","verde_mapa","verde_augurio","verde_combate","verde_jefe","verde_recompensa"]
const ROOM_DB := {"verde_logros":-17., "verde_augurio":-13., "verde_recompensa":-15.}
const FADE_SECONDS := {"verde_logros":1.18, "verde_augurio":1.12, "verde_combate":.78, "verde_jefe":.88, "verde_recompensa":1.05}
var _map_bookmark := 0.0

func _turn_page(context:String, outgoing:String, incoming:String) -> bool:
	if context not in PAGE_CONTEXTS or current_context not in PAGE_CONTEXTS:
		return false
	if not is_loop_active(outgoing) or _active_loops.size()!=1:
		return false
	var old:AudioStreamPlayer = _active_loops[outgoing]
	var fresh:AudioStreamPlayer = old if outgoing==incoming else null
	if not fresh:
		for tail in _fading_players:
			if tail.get_meta("ring_track","")==incoming:
				fresh=tail
				break
	if not fresh:
		var stream := _playback_stream(incoming,true)
		if not stream:return false
		fresh = AudioStreamPlayer.new()
		fresh.stream = stream
		fresh.bus = mix162.SCORE
		fresh.volume_db = -80.
		add_child(fresh)
		fresh.play(_map_bookmark if incoming==MUSIC_MAP else 0.)

	for tween in _crossfade_tweens:
		if tween.is_valid():tween.kill()
	_crossfade_tweens.clear()
	_fading_players.erase(fresh)
	if old!=fresh:
		old.set_meta("ring_track",outgoing)
		_fading_players.append(old)
		_active_loops.erase(outgoing)
		_active_loops[incoming]=fresh

	var duration:float = FADE_SECONDS.get(context,.92)
	if current_context=="verde_recompensa" and context=="verde_mapa":
		duration=.72
	current_context=context
	var target:=db_to_linear(float(ROOM_DB.get(context,-10.)))
	var initial:=fresh.volume_linear
	var tails:=_fading_players.duplicate()
	var gains:=PackedFloat32Array()
	for tail in tails:gains.append(tail.volume_linear)
	var fade:=create_tween()
	_crossfade_tweens.append(fade)
	fade.tween_method(func(u:float):
		var angle:=u*PI*.5
		var a:=cos(angle)
		var b:=sin(angle)
		for i in tails.size():
			tails[i].volume_linear=maxf(.0001,gains[i]*a)
		fresh.volume_linear=sqrt(initial*initial*a*a+target*target*b*b)
	,0.,1.,duration)
	fade.tween_callback(func():
		for tail in tails:
			if tail.get_meta("ring_track","")==MUSIC_MAP:
				_map_bookmark=tail.get_playback_position()
			_fading_players.erase(tail)
			tail.stop()
			tail.queue_free()
	)
	return true

# El piano pertenece al recorrido: sobrevive a los dos cambios de escena,
# incluso si preparar los mantos tarda más que el fundido visual.
const CISTERN_PULSE := "cisterna/ostinato"
func begin_cistern() -> AudioStreamPlayer:
	if is_loop_active(CISTERN_PULSE):
		return _active_loops[CISTERN_PULSE]
	if current_context=="vals" and _active_loops.is_empty():
		current_context="verde_cisterna"
	else:
		set_context("verde_cisterna")
	var piano:=AudioStreamPlayer.new()
	var stream:AudioStreamWAV=preload("res://congregacion/audio/Ostinato.wav").duplicate()
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
	piano.stream=stream
	piano.bus=&"Music"
	piano.volume_linear=0.
	add_child(piano)
	_active_loops[CISTERN_PULSE]=piano
	piano.play()
	var entry:=create_tween()
	_crossfade_tweens.append(entry)
	entry.tween_property(piano,"volume_linear",db_to_linear(-20.),1.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return piano

func enter_choir() -> bool:
	var piano:AudioStreamPlayer=_active_loops.get(CISTERN_PULSE)
	_active_loops.erase(CISTERN_PULSE)
	set_context("verde_coro")
	if not is_instance_valid(piano):return false
	_fading_players.append(piano)
	var tail:=create_tween()
	_crossfade_tweens.append(tail)
	tail.tween_property(piano,"volume_linear",0.,1.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tail.tween_callback(func():
		_fading_players.erase(piano)
		piano.stop()
		piano.queue_free()
	)
	return true

func choir_victory() -> void:
	if _closing or current_context=="verde_victoria":return
	stop_all()
	current_context="verde_victoria"
	play_loop(MUSIC_MAP,-80.)
	var score:AudioStreamPlayer=_active_loops.get(MUSIC_MAP)
	if not score:return
	var reveal:=create_tween()
	_crossfade_tweens.append(reveal)
	reveal.tween_property(score,"volume_linear",db_to_linear(-15.),1.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# El golpe queda solo un instante antes de volver al motivo del mapa.
func run_defeat() -> void:
	if _closing:return
	var tails:=_active_loops.values()+_fading_players
	_active_loops.clear()
	_fading_players.clear()
	stop_all()
	current_context="verde_derrota"
	play("defeat")
	for voice in tails:
		_release_score(voice,.84)
	play_loop(MUSIC_MAP,-80.)
	var score:AudioStreamPlayer=_active_loops.get(MUSIC_MAP)
	if score:
		var fade:=create_tween()
		_crossfade_tweens.append(fade)
		fade.tween_property(score,"volume_linear",db_to_linear(-21.),1.92).set_delay(.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _release_score(voice:AudioStreamPlayer,seconds:float) -> void:
	_fading_players.append(voice)
	var fade:=create_tween()
	_crossfade_tweens.append(fade)
	fade.tween_property(voice,"volume_linear",.0001,seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_callback(func():
		_fading_players.erase(voice)
		voice.stop()
		voice.queue_free()
	)

func silenciar_platea() -> void:
	var pista:=music_for_context(current_context)
	if is_loop_active(pista):
		var voz:AudioStreamPlayer=_active_loops[pista]
		_active_loops.erase(pista)
		_release_score(voz,.69)

func open_rescues() -> void:
	if current_context in ["verde_victoria","verde_derrota"]:
		_turn_page("verde_logros",MUSIC_MAP,MUSIC_MAP)

func set_context(context: String, immediate_entry: bool = false) -> void:
	if _closing: return
	# La portada toma el relevo con viento propio, sin reiniciar la música.
	if context=="menu" and current_context in ["verde_victoria","verde_derrota","verde_logros"]:
		var voices:=_active_loops.values()+_fading_players
		_active_loops.clear()
		_fading_players.clear()
		stop_all()
		current_context=context
		for voice in voices:
			_release_score(voice,1.24)
		return
	var track := music_for_context(context)
	if current_context != context:
		var previous_track := music_for_context(current_context)
		if _turn_page(context,previous_track,track):
			if context in ["verde_mapa","verde_augurio"] or _mind_162<0:
				sync_sanity(0,float(RunState.player_current_sanity)/maxi(1,RunState.player_max_sanity))
			return
		var preserve := track if is_loop_active(track) else previous_track
		var continuing: AudioStreamPlayer = _active_loops.get(preserve)
		var can_fade := context not in ["menu","results"] and not track.is_empty()
		if not is_instance_valid(continuing) or not continuing.playing or (preserve != track and not can_fade):
			continuing = null
		else:
			_active_loops.erase(preserve)
		stop_all(in_ring() and _ring_context(context))
		current_context = context
		if continuing:
			_active_loops[preserve] = continuing
			var target_db := -20.0 if context in ["rest","quiet_event"] else -10.0
			if preserve != track: crossfade_loop(preserve,track,.15 if immediate_entry else .9,target_db,immediate_entry)
			elif not is_equal_approx(continuing.volume_db,target_db):
				var settle := create_tween()
				_crossfade_tweens.append(settle)
				settle.tween_property(continuing,"volume_db",target_db,.35)
	if in_ring() and (_mind_162 < 0 or context in ["verde_mapa","verde_augurio"]):
		sync_sanity(0,float(RunState.player_current_sanity)/maxi(1,RunState.player_max_sanity))
	if not track.is_empty() and not is_loop_active(track): play_loop(track)
	if context in ["rest","quiet_event"] and _crossfade_tweens.all(func(t): return not t.is_valid()): update_loop_params(MUSIC_REST,-20.0,1.0)

func sync_sanity(threshold: int, ratio: float) -> void:
	if in_ring() or current_context in ["boss_intro", "boss"]:
		var band:=4 if ratio<=0. else 3-clampi(floori(ratio*4.),0,3)
		if band!=_mind_162:
			if _mind_162>=0: cue_162("piano"+str(band))
			_mind_162=band
			mix162.shape(band)
		return
	if mix162.band >= 0:
		_mind_162 = -1
		mix162.reset()

func _playback_stream(sound_name: String, looping: bool) -> AudioStream:
	var original := _get_stream(sound_name)
	if not original: return null
	var stream := original.duplicate() as AudioStream
	if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis: stream.loop = looping
	elif stream is AudioStreamWAV:
		if looping and sound_name in LOOP_162:
			stream.loop_begin=LOOP_162[sound_name]
			stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if looping else AudioStreamWAV.LOOP_DISABLED
	return stream

func set_music_volume(db: float) -> void:
	var idx = AudioServer.get_bus_index("Music")
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, db)

func set_sfx_volume(db: float) -> void:
	var idx = AudioServer.get_bus_index("SFX")
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, db)

func set_master_volume(db: float) -> void:
	AudioServer.set_bus_volume_db(0, db)

# ─── Carga de streams externos ────────────────────────────────────────────────

func _get_stream(sound_name: String) -> AudioStream:
	if sound_name.begins_with("v162/"):
		return load("res://audio/"+sound_name+".wav")
	return null
