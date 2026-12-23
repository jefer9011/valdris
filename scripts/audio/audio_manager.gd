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
	"verde_mapa":"mapa", "verde_augurio":"augurio",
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

func _ready() -> void:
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
	return context in SCORE_162 or context in ["vals", "verde_coro"]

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

func play_loop(sound_name: String) -> void:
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
	p.volume_db = -10.0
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
		"map", "results": return MUSIC_MAP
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

func set_context(context: String, immediate_entry: bool = false) -> void:
	var track := music_for_context(context)
	if current_context != context:
		var previous_track := music_for_context(current_context)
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
