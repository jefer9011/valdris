extends Node
var checks := 0
var failures: Array[String] = []
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures.append(message)
		push_error("CHECK FAILED: " + message)
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	for event in AudioManager.CUES_162:
		var cue:String="v162/"+AudioManager.CUES_162[event]
		AudioManager.play(event)
		var variants: Array = AudioManager._sfx_variants.get(cue, [])
		var one:=cue.begins_with("v162/piano")
		check(variants.size()==(1 if one else 2),"V162 "+event)
		for stream in variants:
			check(stream is AudioStreamWAV and stream.resource_path.begins_with("res://audio/v162/") and stream.mix_rate >= 22050 and stream.get_length() > 0.05, "Valid WAV " + cue)
			check(stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, "One-shot " + cue)
		AudioManager.play(cue)
		if one: continue
		var previous: int = AudioManager._last_variant[cue]
		AudioManager._last_play_ms.clear()
		AudioManager.play(cue)
		check(previous != AudioManager._last_variant[cue], "No consecutive repeats " + cue)
	# Audio variation must not alter map, deck or combat RNG.
	seed(481)
	var expected := randi()
	seed(481)
	AudioManager.play("card_power")
	check(randi() == expected, "Audio does not consume gameplay RNG")
	for type in CardData.CardType.values():
		var data := CardData.new()
		data.card_type = type
		AudioManager.play_card_sound(data)
	check(AudioManager._players.size() == AudioManager.POOL_SIZE, "Bounded player pool")
	AudioManager.play("card_draw")
	var index: int = AudioManager._player_index
	AudioManager.play("card_draw")
	check(AudioManager._player_index == index, "Rapid repeated draws are limited")
	# Normal encounters keep the expedition music; special moments have deliberate accents.
	AudioManager.set_context("map")
	var map_player: AudioStreamPlayer = AudioManager._active_loops[AudioManager.MUSIC_MAP]
	var map_id := map_player.get_instance_id()
	AudioManager.set_context("combat")
	check(AudioManager.is_loop_active("v162/combate"),"Normal combat")
	AudioManager.sync_sanity(3,.1)
	AudioManager.set_context("results")
	check(AudioManager.is_loop_active("v162/mapa"),"Map score")
	AudioManager.set_context("map")
	for path in MapGenerator.ENEMY_POOL: check(AudioManager.combat_context(load(path)) == "combat","Normal enemy uses expedition music")
	for path in MapGenerator.ELITE_POOL: check(AudioManager.combat_context(load(path)) == "special","Elite uses reserved intense music")
	check(AudioManager.combat_context(load(MapGenerator.BOSS_POOL[0])) == "boss_intro","Boss starts with intro music")
	Engine.time_scale = 40
	AudioManager.set_context("special")
	await get_tree().create_timer(1.1).timeout
	check(AudioManager.is_loop_active(AudioManager.MUSIC_COMBAT) and not AudioManager.is_loop_active(AudioManager.MUSIC_MAP),"Special encounter changes to intense track")
	AudioManager.set_context("map")
	await get_tree().create_timer(1.1).timeout
	var event_ui = load("res://scenes/ui/event_ui.tscn").instantiate()
	add_child(event_ui)
	var quiet: EventData = load("res://resources/events/el_musico_ciego.tres")
	event_ui.show_event(quiet)
	await get_tree().create_timer(1.1).timeout
	check(AudioManager.current_context == "quiet_event" and AudioManager.is_loop_active(AudioManager.MUSIC_REST),"Contemplative event uses piano")
	for i in 4: await get_tree().process_frame
	check(is_equal_approx(AudioManager._active_loops[AudioManager.MUSIC_REST].volume_db,-20),"Piano has the intended quiet volume after its fade")
	event_ui._skip_typing()
	check(not event_ui._is_typing and event_ui.options_container.get_child_count() > 0, "Skipping text opens choices")
	event_ui._can_continue = true
	await event_ui._close_event()
	await get_tree().create_timer(1.1).timeout
	check(AudioManager.current_context == "map" and AudioManager.is_loop_active(AudioManager.MUSIC_MAP),"Event close restores map atmosphere")
	event_ui.show_event(load("res://resources/events/la_congregacion_menor.tres"))
	check(AudioManager.current_context == "special_event","Ceremony uses special event context")
	event_ui.queue_free()
	for i in 8: await get_tree().process_frame
	check(AudioManager.current_context == "map","Interrupted event restores its previous context")
	AudioManager.set_context("quiet_event")
	for i in 5: await get_tree().process_frame
	AudioManager.set_context("map")
	AudioManager.set_context("combat")
	for i in 8: await get_tree().process_frame
	check(is_equal_approx(AudioManager._active_loops[AudioManager.MUSIC_COMBAT].volume_db,-10),"Entering combat during a music fade restores normal volume")
	check(EventData.new().music_mood == EventData.MusicMood.INHERIT,"Unmarked events inherit their scene music")
	Engine.time_scale = 1
	AudioManager.stop_all()
	check(AudioManager._players.all(func(p): return not p.playing), "Context cleanup stops effects")
	AudioManager.cambios(0,0,-12)
	check(AudioManager._players.all(func(p):return not p.playing),"Sin cambios ni ganancias no hay pulso")
	AudioManager.cambios(-4,8,15)
	AudioManager.cambios(3,-5)
	AudioManager.pulso("rotura")
	AudioManager.pulso("carga")
	AudioManager.pulso("carga")
	for clave in ["herida","cura","quiebre","calma","oro","rotura","carga"]:
		var toma:AudioStreamWAV=AudioManager.PULSOS[clave][0]
		var activas=AudioManager._players.filter(func(p):return p.playing and p.stream==toma)
		check(activas.size()==1 and activas[0].bus==&"SFX" and activas[0].volume_db<0,"Pulso único en efectos "+clave)
		check(toma.loop_mode==AudioStreamWAV.LOOP_DISABLED and toma.get_length()<1.6,"Toma breve "+clave)
	AudioManager.stop_all()
	for player in AudioManager._players: player.stream = null
	AudioManager._sounds.clear()
	AudioManager._sfx_variants.clear()
	AudioManager._external_cache.clear()
	print("AUDIO_RESULT ", JSON.stringify({"checks":checks,"failures":failures}))
	_finish.call_deferred()

func _finish() -> void:
	for i in 30: await get_tree().process_frame
	get_tree().quit(0 if failures.is_empty() else 1)
