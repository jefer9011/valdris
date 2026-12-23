extends "res://scripts/combat/anillo.gd"
const MOVES = {"segar":[29,620,585,960,0],"atar":[7,1810,0,960,0],"cosechar":[49,1180,825,960,0],"campo":[33,1370,0,600,720],"reposo":[8,1960,0,600,720],"leve":[7,256,0,600,720],"grave":[11,444,0,600,720],"fin":[40,1660,0,600,720]}
const RETREAT:=210.0
var bound := 0
var exposed := false
var field: ShaderMaterial
var dark := 0.0
var seen := 0.0
var gaze := Vector2.ZERO

func setup(combat,restored:bool) -> void:
	reserva_clips=Banco.en_combate(self,"trigo")
	battle = combat
	members[0] = battle.enemy
	battle.enemy.hide()
	battle.enemy.detection_area.collision_layer = 0
	battle.targeting_line.zones = pick
	battle.madness_eye.stage_socket = Vector3(.36,.239,.28)
	battle.combat_ui.ritual_layout.reflow()
	if restored:
		var state:Dictionary = RunState.combat_state.get("cosecha",{})
		bound = state.get("bound",0)
		exposed = state.get("exposed",false)
		# La partida restaurada pintó los estados antes de conocer la atadura.
		battle._update_player_status_ui()
	var bg := TextureRect.new()
	battle.combat_ui.ritual_layout.backdrop.add_child(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.texture = preload("res://art/trigo/campo.png")
	field = ShaderMaterial.new()
	field.shader = preload("res://scripts/combat/trigo.gdshader")
	field.set_shader_parameter("night",preload("res://art/trigo/abismo.png"))
	bg.material = field
	bg.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Stage.air(battle,"segador",bg,null)
	for front in [false,true]:
		var ears:=preload("res://scripts/combat/mies.gd").new()
		ears.farm=self
		ears.foreground=front
		if front: add_child(ears)
		else: bg.add_child(ears)
	var roots:=preload("res://scripts/combat/atadura.gd").new()
	roots.name="Atadura"
	roots.attach(self)
	add_child(roots)
	detail = RitualDesign.label("",23,GOLD,true)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size = Vector2(364,182)
	add_child(detail)
	rest()

	preparar_turno()

func preparar_turno():
	if not reserva_clips:return
	var golpe:String=["segar","atar","cosechar","campo"][battle.enemy.current_intention_index%4]
	reserva_clips.turno(["reposo","leve","grave",golpe,"fin"])

func snapshot() -> Dictionary:
	return {"bound":bound,"exposed":exposed}

func feet(_i:int=0) -> Vector2:
	return Vector2(1212+RETREAT,Stage.floor_y(self))

func panel(_i:int) -> Rect2:
	return Rect2(feet().x+94,119,230,44)

func pick(at:Vector2) -> Node:
	if living(0) and (Rect2(feet()-Vector2(312,545),Vector2(642,580)).has_point(at) or panel(0).has_point(at)): return members[0]
	return null

func aim(actor,model,strong:bool) -> void:
	super.aim(actor,model,strong)
	actor.reach -= 35
	actor.impact_at.x -= 35

func intent(model:EnemyVisual) -> Dictionary:
	var move := model.active_intention().duplicate()
	match model.current_intention_index%4:
		0:
			if model.current_intention_index>=4: move.value += 3
		2:
			if bound>0: move.value += 14 if exposed else 7
	if model.enemy_data.max_health==74 and move.type=="ATTACK":
		if model.current_intention_index%4==2 and bound>0 and exposed: move.value-=4
		if model.current_health<=37: move.value+=5
	return move

func animate(key:String) -> void:
	clip = key
	if material is ShaderMaterial:material.set_shader_parameter("solid",key=="reposo")
	z_index = 0
	age = 0
	var data:Array = MOVES[key]
	duration = (data[1]+data[2])*0.001
	queue_redraw()
	pages.clear()
	for page in ceili(data[0]/20.0):
		pages.append(load("res://art/trigo/%s_%d.png"%[key,page]))

func rest() -> void:
	animate("reposo")

func hurt(model:EnemyVisual,strong:bool) -> void:
	var dead := model.current_health<=0
	animate("fin" if dead else ("grave" if strong else "leve"))
	if dead: sound("ceniza")
	await get_tree().create_timer(duration,false).timeout
	if dead: hide()
	else: rest()

func sound(cue:String) -> void:
	var player := AudioStreamPlayer.new()
	if cue == "ceniza": player.stream = preload("res://audio/bailarin/ceniza.wav")
	else:
		var variant:int = variations.get(cue,0)
		variations[cue] = (variant+1)%3
		player.stream = load("res://audio/trigo/%s%d.wav" % [cue,variant])
	player.bus = AudioManager.mix162.route(cue)
	player.volume_db = -2
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func act(model:EnemyVisual, move:Dictionary, mult:float) -> void:
	var phase := model.current_intention_index%4
	bound = maxi(0,bound-1)
	animate(["segar","atar","cosechar","campo"][phase])
	if phase==1: await get_tree().create_timer(0.26,false).timeout
	sound("gesto"+str(phase))
	if phase%2==0:
		await get_tree().create_timer(MOVES[clip][1]*0.001-0.15,false).timeout
		await battle._execute_enemy_action(model,move,mult)
		sound("eco"+str(phase))
	elif phase==1:
		await get_tree().create_timer(0.815,false).timeout
		sound("eco1")
		bound = 2
		HitFeedback.verse(battle.player_visual,"Atadura · 2",CombatPalette.VULNERABLE)
		exposed = battle.player_block<9
		battle._update_player_status_ui()
		battle.log_event("Atar · Vulnerable 2"+((" · Cosechar +3" if model.enemy_data.max_health==74 else " · Cosechar +7") if exposed else ""),"ENEMY")
	else:
		battle.log_event("Preparar el Campo · Segar infligirá %d."%[(19 if model.current_health<=37 else 14) if model.enemy_data.max_health==74 else 18],"ENEMY")
	await get_tree().create_timer(maxf(0.01,duration-age),false).timeout
	rest()

func _process(delta:float) -> void:
	if not field: return
	clock += delta
	age += delta
	if clip=="reposo": age=fmod(age,duration)
	var low:bool = battle.sanity_manager.current_sanity<25
	dark = move_toward(dark,1.0 if low else 0.0,delta)
	seen = seen+delta if low else 0.0
	var clea = battle.player_visual.clea
	var travel := 0.0
	if clea.action in ["heavy","light"]:
		var t:float = 2*clea.elapsed/clea.TEMPO[clea.action]
		travel = smoothstep(0.16,0.77,t)-smoothstep(1.2,1.75,t)
	gaze = gaze.lerp(Vector2(-29+clea.reach*travel*0.1,16+clea.height*travel*0.13),1-exp(-delta*12))
	field.set_shader_parameter("pulse",Vector3(clock,dark,smoothstep(0.8,5.6,seen)))
	battle.madness_eye.field_gaze = gaze / 32.
	detail.visible = false
	if living(0):
		var model:EnemyVisual = members[0]
		var m := intent(model)
		var phase := model.current_intention_index%4
		var info:String = ["Desde el quinto turno, Segar suma 3 de daño.","Bloqueo   %d / 9\nEvita el daño adicional de Cosechar."%mini(9,battle.player_block),"Atadura sin cubrir   +7" if exposed else "Atadura cubierta","La próxima siega inflige 18."][phase]
		if model.enemy_data.max_health==74:
			info="Despierto · daño +5" if model.current_health<=37 else "Despierta con 37 de vida"
		detail.position = panel(0).position+Vector2(19,14)
		detail.text = "%s\n%s\n%s\n%s"%[model.enemy_data.enemy_name.to_upper(),"Aturdido" if model.stun_turns else m.name+("   %d"%model.get_intent_value(m) if phase%2==0 else ""),info,"Vulnerable   %d"%bound if bound else ""]
	queue_redraw()

func _draw() -> void:
	if pages.is_empty(): return
	var data:Array = MOVES[clip]
	var f := mini(data[0]-1,int(age/duration*data[0]))
	# El séptimo fotograma termina justo antes de que aparezca la cuerda.
	var origin:=feet()
	if clip=="atar":
		var gesture:=smoothstep(.03,.42,age)-smoothstep(.74,1.55,age)
		f=roundi(6.*gesture)
		var press:=smoothstep(.36,.61,age)-smoothstep(.69,1.48,age)
		origin+=Vector2(-14.*gesture,6.*press)
	var tile := Vector2(data[3],432)
	last_drawn=pages[f/20]
	var anchor:=feet()
	if clip in ["segar","cosechar"]:
		var x:=preload("res://scripts/combat/rastros.gd").center(last_drawn,f)
		# Compensar el nuevo espacio solo durante el avance de la siega.
		var advance:=RETREAT*smoothstep(.025,.29,.727-x)
		origin.x-=advance
		anchor.x-=advance
		anchor.x+=clampf((x-.727)*tile.x*1.81,-543,0)
	set_meta("track0",anchor)
	Stage.shadow(self,anchor,218,.94)
	draw_texture_rect_region(last_drawn,Rect2(origin-Vector2(1335-data[4],796)*0.905,tile*1.81),Stage.source(last_drawn,Rect2(Vector2(f%4,(f%20)/4)*tile,tile)))
	if not living(0): return
	if battle.targeting_line.is_active and battle.targeting_line.current_target==members[0]:
		draw_arc(feet()-Vector2(0,229),205,0,TAU,72,GOLD,3,true)

