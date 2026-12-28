extends Node2D
const Stage=preload("res://scripts/ui/ritual/escenario.gd")
## Presentación del duelo. El modelo de PV y el turno pertenecen a EnemyVisual.
const CLIPS = preload("res://scripts/combat/capitan_clips.gd").DATA
const DEFENSES = ["bv_medida","bv_segunda","bv_escudo","bv_cenizas","bv_voto","escudo_de_la_fe","cenizas_de_giramecia","martirio_de_bronce","cera_de_los_palidos","vigilia","voto_del_alba","cilicio","hilo_de_carcosa"]
const GOLD := Color("#efcf86")
var battle
# Las posturas identifican clips y sinergias, independientemente del orden del duelo.
const FURY_HP := 27
const CHARGE_BONUS := 8
const COMPAS := [1, 3, 0, 2]
var phase := 1
var broken := false
var charged := false
var streak := 0
var anger := false
var clip := ""
var age := 0.0
var duration := 0.0
var sheets: Array[Texture2D] = []
var loop := false
var title: Label
var action: Label
var detail: Label
var notice: Label
var fading := false
var ash := 0.0

# El atlas guarda los tajos y al espadachín en la misma celda de 896 × 352.
# La franja vacía entre ambos permite componer el golpe sobre Clea.
const FIN_CORTE := 320.0
const CRUCE := Vector2(116,208)
const ESCALA := 1.90
var reverencia := Sprite2D.new()
var reserva_clips
const Banco=preload("res://scripts/map/encounter_cache.gd")
func setup(combat, restoring: bool) -> void:
	reserva_clips=Banco.en_combate(self,"capitan")
	battle = combat
	reverencia.name = "TajosReverencia"
	reverencia.z_index = 1
	reverencia.region_enabled = true
	reverencia.region_filter_clip_enabled = true
	reverencia.centered = false
	reverencia.hide()
	add_child(reverencia)
	battle.combat_ui.ritual_layout.reflow()
	battle.enemy.hide()
	battle.enemy.detection_area.collision_layer = 0
	battle.targeting_line.zones = pick
	Stage.mount(battle,"capitan")
	title = RitualDesign.label("CAPITÁN DEL VELO",25,GOLD,true)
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
	rest()
	if not restoring:
		sound("entrada")
		modulate.a = 0.15
		create_tween().tween_property(self,"modulate:a",1.0,0.94)

func alive() -> bool:
	return is_instance_valid(battle.enemy) and battle.enemy.current_health > 0

func snapshot() -> Dictionary:
	return {"compas":2,"broken":broken,"charged":charged,"streak":streak}

func restore(state: Dictionary) -> void:
	battle.enemy.hide()
	battle.enemy.detection_area.collision_layer = 0
	if not state.has("compas"):
		# Un guardado anterior conserva la intención que Clea ya había visto.
		battle.enemy.current_intention_index = COMPAS.find(battle.enemy.current_intention_index % 4)
	phase = COMPAS[battle.enemy.current_intention_index % 4]
	broken = state.get("broken",false)
	charged = state.get("charged",false)
	streak = state.get("streak",0)
	anger = battle.enemy.current_health <= FURY_HP
	rest()

func mirror() -> bool:
	return phase == 3 and not broken

func begin() -> void:
	if not alive(): return
	phase = COMPAS[battle.enemy.current_intention_index % 4]
	broken = false
	preparar_turno()
	if phase == 3:
		play("raise")
		sound("raise")
		await wait(duration)
	rest()

func intent() -> Dictionary:
	var move: Dictionary = battle.enemy.enemy_data.get_intention(COMPAS.find(phase)).duplicate()
	if phase == 0:
		if charged: move.value += CHARGE_BONUS
		if battle.bv.ataques >= 2: move.value += 6
	elif phase == 3 and broken:
		move.name = "Espejo roto"
		move.description = "El Capitán conserva la Guardia sin cargar Aguja."
	return move

func sound(key: String, pitch := 1.0) -> void:
	var voice := AudioStreamPlayer.new()
	var spatial := key == "cross"
	var bank := "espacio" if spatial else "capitan"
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
	var next := key+str(int(anger))
	if next == clip and loop and repeating: return
	reverencia.hide()
	reverencia.texture = null
	clip = next
	if material is ShaderMaterial:
		material.set_shader_parameter("solid",key in ["needle","charged","guard","goldguard"])
	loop = repeating
	age = 0.0
	var data: Array = CLIPS[clip]
	duration = data[1]*0.001
	queue_redraw()
	sheets.clear()
	for page in ceili(data[0]/20.0):
		sheets.append(load("res://art/capitan/%s_%d.png" % [clip,page]))

func preparar_turno():
	if not reserva_clips:return
	var sufijo=str(int(anger))
	var claves=["idle","counter","taunt"]
	if phase==3:claves.append_array(["raise","mirror","break","charge","ready"])
	elif phase==0:claves.append_array(["ready","charged","goldguard","goldcounter"] if charged else ["needle","guard"])
	elif phase==1:claves.append_array(["cross","crossguard"])
	else:claves.append_array(["void","voidguard","raise"])
	var clips=claves.map(func(k):return k+sufijo)
	if not anger and battle.enemy.current_health<=FURY_HP+18:clips.append_array(["idle1","counter1"])
	reserva_clips.turno(clips)

func rest() -> void:
	preparar_turno()
	play("mirror" if mirror() else ("ready" if charged else "idle"), true)

func flash(text: String) -> void:
	notice.text = text
	notice.position = feet()+Vector2(-350,-215)
	notice.modulate.a = 1
	var tween := create_tween().set_parallel()
	tween.tween_property(notice,"position:y",notice.position.y-44,0.8)
	tween.tween_property(notice,"modulate:a",0,0.32).set_delay(0.59)

func fury() -> void:
	if anger or not alive() or battle.enemy.current_health > FURY_HP: return
	anger = true
	sound("ira")
	battle.log_event("Furia · El Capitán pierde la compostura.","ENEMY")
	flash("Furia")

func aim(actor, heavy: bool) -> void:
	var point: Vector2 = actor.to_local(feet()+Vector2(-74,-144))
	actor.reach = point.x-121
	actor.height = point.y+(42 if heavy else 149)
	actor.impact_at = point

# Las respuestas usan bloqueo completo, sin el mínimo de los ataques de turno.
func return_damage(amount: int, reason: String) -> void:
	var result := DamageRules.hit(amount,battle.player_block,battle.player_current_health)
	battle.player_block = result.block
	battle.player_current_health = result.health
	battle.player_visual.update_block(result.block)
	battle.player_visual.update_health(result.health)
	battle.player_visual.show_hit_feedback(result.blocked,result.lost)
	AudioManager.play("shield_block" if result.lost == 0 else "player_hit")
	battle.log_event("%s · %d de daño · %d bloqueado" % [reason,result.lost,result.blocked],"DAMAGE")

func guard_damage() -> int:
	return 2 if anger else 1

func counter(heavy: bool, damage: int) -> void:
	flash("−%d" % damage)
	fury()
	play("goldcounter" if charged else "counter")
	sound("counter",1.16 if anger else 1.0)
	AudioManager.play("shield_block")
	if not anger and randf() < 0.3: sound("laugh")
	var impact := 0.192 if anger else 0.22
	if not heavy: duration = impact+0.34
	await wait(impact)
	return_damage(guard_damage(),"Guardia")
	await wait(duration-impact)
	rest()

func reflect(damage: int) -> void:
	broken = true
	play("break")
	sound("break")
	flash("Reflejo  ·  %d" % damage)
	await wait(0.27)
	return_damage(damage,"Espejo áureo")
	await wait(duration-0.27)
	rest()

func after_card(data: CardData) -> void:
	if not alive(): return
	streak = streak+1 if data.id in DEFENSES else 0
	if streak < 3: return
	streak = 0
	play("taunt")
	sound("taunt",0.92 if anger else 1.04)
	flash("«¿Lo hago yo?»")
	await wait(duration*0.625)
	battle.enemy.take_damage(1,true,false)
	flash("Burla  ·  −1")
	battle.log_event("Burla · El Capitán pierde 1 de vida.","ENEMY")
	await wait(duration*(0.375 if alive() else 0.1))
	if alive():
		fury()
		rest()

func act(move: Dictionary, multiplier: float) -> void:
	if phase == 3:
		charged = not broken
		if charged:
			play("charge")
			sound("charge")
			flash("Aguja  +%d" % CHARGE_BONUS)
			await wait(duration)
			phase = 0
			rest()
		return
	var guard: bool = battle.player_block > 0
	var key: String = ["needle","cross","void"][phase]
	if phase == 0 and charged: key = "charged"
	if guard: key = {"needle":"guard","charged":"goldguard","cross":"crossguard","void":"voidguard"}[key]
	play(key)
	sound(["needle","cross","void"][phase])
	var impact: float = [0.65,1.08,1.72][phase]
	await wait(impact-0.15)
	await battle._execute_enemy_action(battle.enemy,move,multiplier,self,impact)
	if phase == 2:
		battle.sanity_manager.change_sanity(-8)
		battle.log_event("La sonrisa vacía · −8 de cordura","SANITY")
		flash("−8 cordura")
	charged = false
	await wait(maxf(0.01,duration-age))
	rest()

func feet() -> Vector2:
	return Vector2(get_viewport_rect().size.x*.705,Stage.floor_y(self))

func pick(at: Vector2) -> Node:
	if alive() and Rect2(feet()-Vector2(213,524),Vector2(426,545)).has_point(at):
		return battle.enemy
	return null

func dissolve() -> void:
	fading = true
	sound("fall")
	await wait(1.1)

func _fotograma(data: Array) -> int:
	var t:=age/duration
	var cruz:=clip.begins_with("cross")
	var vacio:=clip.begins_with("void")
	if cruz or vacio or clip.begins_with("needle") or clip.begins_with("charged") or clip.begins_with("guard") or clip.begins_with("goldguard"):
		var instante:=1.08 if cruz else (1.72 if vacio else .65)
		t=preload("res://scripts/combat/compas.gd").pose(t,instante/duration,.17/duration if cruz else 0.,.38 if cruz else .46)
	return mini(data[0]-1,int(t*data[0]))

func centro_reverencia() -> Vector2:
	var clea: Node2D = battle.player_visual.clea
	var punto := Vector2(39 if clip.begins_with("crossguard") else 4, -123)
	return clea.to_global(punto)

func _actualizar_tajos() -> void:
	if not clip.begins_with("cross"): return
	var data: Array = CLIPS[clip]
	var frame := _fotograma(data)
	var sheet := sheets[frame/20]
	var tile := Vector2(data[2],352)
	var cell := Rect2(Vector2(frame%4,(frame%20)/4)*tile,tile)
	var source := Stage.source(sheet,cell)
	var density := source.size.x/tile.x
	source.size.x = FIN_CORTE*density
	reverencia.texture = sheet
	reverencia.region_rect = source
	reverencia.scale = Vector2.ONE*ESCALA/density
	var pivot := CRUCE + Vector2(32 if clip.begins_with("crossguard") else 0, 0)
	reverencia.position = to_local(centro_reverencia())-pivot*ESCALA
	reverencia.visible = not fading

func _process(delta: float) -> void:
	age += delta
	if loop: age = fmod(age,duration)
	_actualizar_tajos()
	if fading: ash = minf(1.0,ash+delta)
	title.visible = false
	action.visible = false
	detail.visible = false
	if alive():
		var at := panel()
		title.position = at
		action.position = at+Vector2(0,47)
		detail.position = at+Vector2(-831,64)
		var move := intent()
		action.text = move.name if phase == 3 else "%s   ·   %d" % [move.name,battle.enemy.get_intent_value(move)]
		action.modulate = Color("#ff8874") if anger else Color.WHITE
		var rule: String = move.description
		if phase == 1:
			rule = "Mientras mantiene esta postura, el Capitán recibe +2 de daño del primer ataque del turno." if battle.bv.ataques == 0 else "La apertura se ha cerrado. El Capitán mantiene el cruce."
		if phase == 3:
			rule = Glosario.text("mirror" if mirror() else "mirror_broken")
		if phase == 0 and charged: rule = ("Carga +%d. " % CHARGE_BONUS)+rule
		var response := "El Bloqueo absorbe el reflejo." if mirror() else ("Furia" if anger else "Guardia") + " · Contraataca por %d de daño." % guard_damage()
		detail.text = rule+"\n\n"+response+"\nBurla · %d/3 defensas consecutivas" % streak
	queue_redraw()

func panel() -> Vector2:
	return Vector2(get_viewport_rect().size.x-440,110)

# Los comandos de CanvasItem usan el RID hasta el siguiente redibujado.
var last_drawn:Texture2D
func _draw() -> void:
	if clip.is_empty(): return
	var data: Array = CLIPS[clip]
	var frame := _fotograma(data)
	var tile := Vector2(data[2],352)
	var region := Rect2(Vector2(frame%4,(frame%20)/4)*tile,tile)
	var scale_factor := ESCALA
	var pos := feet()-Vector2(1460-data[3],671)*0.5*scale_factor
	# El efecto recorre la distancia hasta la posición de Clea en el HUD de Godot.
	var fast := clip.begins_with("needle") or clip.begins_with("guard") or clip.begins_with("charged") or clip.begins_with("goldguard")
	var travel := 0.0
	if fast:
		travel = smoothstep(0.28,0.60,age)*(1.0-smoothstep(0.76,1.14,age))
		pos.x -= (feet().x-1390)*travel
	draw_set_transform(feet(),0,Vector2(1.0,0.13))
	for j in 6:
		draw_circle(Vector2.ZERO,122.0-j*13,Color(0.015,0.007,0.004,0.14*(1-travel)*(1-ash)))
	draw_set_transform(Vector2.ZERO)
	var extent := tile*scale_factor
	if ash < 1:
		if ash > 0:
			region.size.y *= 1-ash
			extent.y *= 1-ash
		var fraction:=preload("res://scripts/combat/rastros.gd").center(sheets[frame/20],frame)
		set_meta("track0",Vector2(pos.x+tile.x*scale_factor*fraction,feet().y))
		if fast: Stage.shadow(self,get_meta("track0"),117,travel*(1-ash))
		last_drawn=sheets[frame/20]
		var source := Stage.source(last_drawn,region)
		if clip.begins_with("cross"):
			var shift := source.size.x*FIN_CORTE/tile.x
			source.position.x += shift
			source.size.x -= shift
			pos.x += FIN_CORTE*scale_factor
			extent.x -= FIN_CORTE*scale_factor
		draw_texture_rect_region(last_drawn,Rect2(pos,extent),source,Color(1,1,1,1-ash))
		if fading:
			for i in 115:
				var p := feet()+Vector2(sin(i*31.7)*(80+82*ash),-ash*400-fmod(i*13.7,90)*ash)
				draw_circle(p,1+i%3,Color(GOLD,1-ash))
	if not alive(): return
	if clip.begins_with("break") and age < 0.42:
		var u := age/0.42
		var color := Color(GOLD,sin(PI*u))
		var center := feet()+Vector2(-48,-215)
		draw_set_transform(center,0,Vector2(0.36,1.0))
		draw_arc(Vector2.ZERO,28+142*u,0,TAU,84,color,3,true)
		draw_set_transform(Vector2.ZERO)
		var tip := center+Vector2(-300,64)*smoothstep(0,0.75,u)
		draw_line(tip,tip+Vector2(112,-20),color,3,true)
		draw_circle(tip,11*(1-u),color)
	if battle.targeting_line.is_active and battle.targeting_line.current_target == battle.enemy:
		draw_arc(feet()+Vector2(-18,-190),165,0,TAU,88,GOLD,2,true)

