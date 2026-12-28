extends Node2D
const Stage=preload("res://scripts/ui/ritual/escenario.gd")
## Presentación del duelo. El modelo de PV y el turno pertenecen a EnemyVisual.
const CLIPS = preload("res://scripts/combat/bailarin_clips.gd").DATA
const GOLD := Color("#efcf86")
var battle
var phase := 0
var coda := false
var variants := [0,0,0]
var music: Array[AudioStreamPlayer] = []
var clip := ""
var age := 0.0
var duration := 0.0
var sheets: Array[Texture2D] = []
var loop := false
var title: Label
var action: Label
var detail: Label
var notice: Label
var reserva_clips
const Banco=preload("res://scripts/map/encounter_cache.gd")
func setup(combat, restoring: bool) -> void:
	reserva_clips=Banco.en_combate(self,"bailarin")
	battle = combat
	battle.combat_ui.ritual_layout.reflow()
	battle.enemy.hide()
	battle.enemy.detection_area.collision_layer = 0
	battle.targeting_line.zones = pick
	Stage.mount(battle,"bailarin")
	title = RitualDesign.label("BAILARÍN DEL VELO",25,GOLD,true)
	action = RitualDesign.label("",26,GOLD,true)
	detail = RitualDesign.label("",20)
	notice = RitualDesign.label("",32,GOLD,true)
	for label in [title,action,detail,notice]:
		add_child(label)
		label.add_theme_constant_override("outline_size",5)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size = Vector2(518,168)
	detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	notice.z_index = 6
	start_music()
	rest()
	if not restoring:
		sound(["risa2","risa4"][RandomNumberGenerator.new().randi_range(0,1)])
		modulate.a = 0.15
		create_tween().tween_property(self,"modulate:a",1.0,0.94)

func alive() -> bool:
	return is_instance_valid(battle.enemy) and battle.enemy.current_health > 0


func start_music() -> void:
	for i in 2:
		var channel := AudioStreamPlayer.new()
		var wav: AudioStreamWAV = load("res://audio/bailarin/vals%d.wav" % i).duplicate()
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = roundi(wav.get_length()*wav.mix_rate)
		channel.stream = wav
		channel.bus = AudioManager.mix162.SCORE
		channel.volume_db = -10 if i == 0 else -80
		add_child(channel)
		music.append(channel)
	for channel in music: channel.play()

func stop_music() -> void:
	for channel in music: channel.stop()

func snapshot() -> Dictionary:
	return {"coda":coda,"variants":variants.duplicate()}

func restore(state: Dictionary) -> void:
	battle.enemy.hide()
	battle.enemy.detection_area.collision_layer = 0
	variants = state.get("variants",[0,0,0]).duplicate()
	coda = state.get("coda",false) or battle.enemy.current_health <= 39
	if coda: music[1].volume_db = -10
	begin()

func begin() -> void:
	phase = battle.enemy.current_intention_index % 3
	rest()

func intent() -> Dictionary:
	var move: Dictionary = battle.enemy.enemy_data.get_intention(phase).duplicate()
	if coda: move.value += 3
	if phase == 0 and battle.cards_played_this_turn >= 3: move.value += 8
	if phase == 1 and battle.bv.ataques >= 2: move.value -= 12
	return move

func sound(key: String, pitch := 1.0) -> void:
	var voice := AudioStreamPlayer.new()
	var spatial := key.begins_with("risa") or key.begins_with("gesto")
	var bank := "espacio" if spatial else "bailarin"
	voice.stream = load("res://audio/"+bank+"/"+key+".wav")
	voice.bus = AudioManager.mix162.FX if spatial else AudioManager.mix162.route(key)
	voice.volume_db = -3
	voice.pitch_scale = pitch
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds,false).timeout

func play(key: String, repeating := false) -> void:
	var next := key+str(int(coda))
	if next == clip and loop and repeating: return
	clip = next
	loop = repeating
	age = 0.0
	var data: Array = CLIPS[clip]
	duration = data[1]*0.001
	queue_redraw()
	sheets.clear()
	for page in ceili(data[0]/20.0):
		sheets.append(load("res://art/bailarin/%s_%d.png" % [clip,page]))

func preparar_turno():
	if not reserva_clips:return
	var sufijo=str(int(coda))
	var golpe:String=["filo","giro","llanto"][phase]
	var clips=["idle"+sufijo,"crush"+sufijo,"hit"+sufijo,golpe+sufijo,golpe+"guard"+sufijo]
	if not coda and battle.enemy.current_health<=76:
		clips.append_array(["coda1","idle1","crush1","hit1"])
	if coda:clips.append("fall1")
	reserva_clips.turno(clips)

func rest() -> void:
	preparar_turno()
	play("idle",true)

func flash(text: String) -> void:
	notice.text = text
	notice.position = feet()+Vector2(-350,-215)
	notice.modulate.a = 1
	var tween := create_tween().set_parallel()
	tween.tween_property(notice,"position:y",notice.position.y-44,0.8)
	tween.tween_property(notice,"modulate:a",0,0.32).set_delay(0.59)

func aim(actor, heavy: bool) -> void:
	var point: Vector2 = actor.to_local(feet()+Vector2(-74,-144))
	actor.reach = point.x-121
	actor.height = point.y+(42 if heavy else 149)
	actor.impact_at = point

func hit(heavy: bool) -> void:
	play("crush" if heavy else "hit")
	await wait(duration)
	if not alive(): return
	await transform_if_needed()
	rest()

func transform_if_needed() -> void:
	if coda or not alive() or battle.enemy.current_health > 39: return
	coda = true
	play("coda")
	sound("risa3")
	create_tween().tween_property(music[1],"volume_db",-10.0,0.25)
	battle.log_event("Coda · Todos los ataques del Bailarín suman 3 de daño.","ENEMY")
	flash("Coda   +3")
	await wait(duration)

func act(move: Dictionary, multiplier: float) -> void:
	var block: int = battle.player_block
	var key: String = ["filo","giro","llanto"][phase]
	play(key + ("guard" if block > 0 else ""))
	var cue := "%d%d" % [int(coda),phase]
	sound("gesto"+cue)
	var contact:=float(CLIPS[clip][4])*.001
	await wait(contact-.15)
	await battle._execute_enemy_action(battle.enemy,move,multiplier,self,contact)
	sound("sangre"+cue+str(variants[phase]))
	variants[phase] = (variants[phase]+1)%3
	if phase == 2 and block-battle.player_block < 9:
		battle.sanity_manager.change_sanity(-8)
		battle.log_event("Llanto inverso · −8 de cordura","SANITY")
		flash("−8 cordura")
	await wait(maxf(0.01,duration-age))
	rest()

func feet() -> Vector2:
	return Vector2(get_viewport_rect().size.x*.705,Stage.floor_y(self))

func pick(at: Vector2) -> Node:
	if alive() and Rect2(feet()-Vector2(213,524),Vector2(426,545)).has_point(at):
		return battle.enemy
	return null

func dissolve(to_water:bool=false) -> void:
	play("fall")
	if to_water:
		AudioManager.begin_cistern()
		var fade:=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		for i in music.size():
			# La segunda capa de la coda cede antes que el cuerpo del vals.
			fade.tween_property(music[i],"volume_linear",0.,duration*(.74 if i==1 else .98))
	sound("ceniza")
	await wait(duration)
	hide()

func _process(delta: float) -> void:
	age += delta
	if loop: age = fmod(age,duration)
	title.visible = false
	action.visible = false
	detail.visible = false
	if alive():
		var at := panel()
		title.position = at
		action.position = at+Vector2(0,47)
		detail.position = at+Vector2(-831,64)
		var move := intent()
		action.text = "%s   ·   %d" % [move.name,battle.enemy.get_intent_value(move)]
		action.modulate = Color("#ff8874") if coda else Color.WHITE
		var progress: String = ["Cartas   %d / 3" % mini(battle.cards_played_this_turn,3),
			"Ataques   %d / 2" % mini(battle.bv.ataques,2),
			"Bloqueo   %d / 9" % mini(battle.player_block,9)][phase]
		detail.text = move.description+"\n\n"+progress+"\n"+("Coda · +3 de daño por ataque." if coda else "Coda · Se activa con 39 de vida o menos.")
	queue_redraw()

func panel() -> Vector2:
	return Vector2(get_viewport_rect().size.x-440,110)

# Los comandos de CanvasItem usan el RID hasta el siguiente redibujado.
var last_drawn:Texture2D
var vals:=preload("res://scripts/combat/vals.gd").new()
func _draw() -> void:
	if clip.is_empty(): return
	var data: Array = CLIPS[clip]
	var paso:=clampf(age/duration,0.,1.)
	if data[4]>0:
		var cortes:=.34 if clip.begins_with("giro") else (.17 if clip.begins_with("filo") else 0.)
		paso=preload("res://scripts/combat/compas.gd").pose(paso,data[4]*.001/duration,cortes/duration,.29)
	var frame := mini(data[0]-1,int(paso*data[0]))
	var tile := Vector2(data[2],384)
	var region := Rect2(Vector2(frame%4,(frame%20)/4)*tile,tile)
	var scale_factor := 1.90
	var pos := feet()-Vector2(1460-data[3],704)*0.5*scale_factor
	if loop:
		draw_set_transform(feet(),0,Vector2(1.0,0.12))
		for i in 5: draw_circle(Vector2.ZERO,104-i*15,Color(0.04,0.01,0.01,0.16))
		draw_set_transform(Vector2.ZERO)
	if data[4]>0:
		pos+=vals.ataque(sheets,clip,data,paso,tile.x*scale_factor)
	var fraction:=preload("res://scripts/combat/rastros.gd").center(sheets[frame/20],frame)
	set_meta("track0",Vector2(pos.x+tile.x*scale_factor*fraction,feet().y))
	if not loop: Stage.shadow(self,get_meta("track0"),125,.69)
	last_drawn=sheets[frame/20]
	if loop:
		vals.pintar(self,last_drawn,frame,pos,scale_factor/1.5,age,coda)
	else:
		draw_texture_rect_region(last_drawn,Rect2(pos,tile*scale_factor),Stage.source(last_drawn,region))
	if not alive(): return
	if battle.targeting_line.is_active and battle.targeting_line.current_target == battle.enemy:
		draw_arc(feet()+Vector2(-18,-190),165,0,TAU,88,GOLD,2,true)


