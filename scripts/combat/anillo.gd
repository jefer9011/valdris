extends Node2D
const Stage=preload("res://scripts/ui/ritual/escenario.gd")
## Los EnemyVisual originales conservan los PV, los estados, el turno y el guardado.
const CLIPS = preload("res://scripts/combat/anillo_clips.gd").DATA
const GOLD := Color("#eec984")
const TRACKS = [[[6,510],[5,740],[6,320],[5,390]],[[10,490],[9,170],[8,610],[9,260]],[[7,600],[0,355],[1,210],[0,460]]]
var battle
var pack := false
var members := [null,null,null]
var clock := 0.0
var active := -1
var age := 0.0
var duration := 0.0
var clip := ""
var heavy := false
var guarded := false
var pages: Array[Texture2D] = []
var variations := {}
var labels := []
var detail: Label

var reserva_clips
const Banco=preload("res://scripts/map/encounter_cache.gd")
func setup(combat, restored: bool) -> void:
	battle = combat
	battle.combat_ui.ritual_layout.reflow()
	battle.targeting_line.zones = pick
	for model in battle._encounter_targets():
		var i := ["jauria","sabueso_ii","sabueso_iii"].find(model.enemy_data.resource_path.get_file().get_basename()) if pack else 0
		members[i] = model
		model.hide()
		model.detection_area.collision_layer = 0
	if not restored and RunState.current_map and RunState.last_visited_node_idx >= 0:
		var node: MapNodeData = RunState.current_map.nodes[RunState.last_visited_node_idx]
		if node.column in range(4,13) and node.row in [0,2 if RunState.current_map.encounter_distribution_version==162 else MapGenerator.MAX_WIDTH-1]:
			var sanity: int = battle.sanity_manager.current_sanity
			members[0].set_block(12 if sanity >= 75 else 4 if sanity >= 50 else 0)
			battle.log_event("Sello del diezmo · %d de bloqueo" % members[0].block,"ENEMY")
	Stage.mount(battle,"interprete" if battle.interpreter else ("jauria" if pack else "palido"))
	for i in (3 if pack else 1):
		var label := RitualDesign.label("",23,GOLD,true)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)
		labels.append(label)
	detail = RitualDesign.label("",21)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_constant_override("outline_size",5)
	add_child(detail)
	for page in (2 if pack else 1):
		pages.append(load("res://art/anillo/%s_%d.png" % ["tinta" if pack else "vigilia",page]))

	if not pack and not reserva_clips and RunState.current_enemy_path.ends_with("/palido.tres"):
		reserva_clips=Banco.en_combate(self,"anillo")
		preparar_turno()

func preparar_turno():
	if not reserva_clips or pack:return
	var golpe:String=["estocada","tajo","sentencia"][members[0].current_intention_index%3]
	reserva_clips.turno(["golpe0","fuerte0",golpe+"0",golpe+"1","ceniza0"])

func living(i:int) -> bool:
	return is_instance_valid(members[i]) and members[i].current_health > 0

func pressure() -> bool:
	return living(0) and living(1) and living(2)

func intent(model: EnemyVisual) -> Dictionary:
	var move := model.active_intention().duplicate()
	if move.type != "ATTACK": return move
	if pack:
		if pressure(): move.value += 3
		if not living(0) and model == members[1]: move.value -= 4
		move.name = "Desgarro" if move.value >= 10 else "Mordida"
	elif model.current_intention_index%3 == 0 and battle.bv.ataques >= 2:
		move.value += 9
	return move

func feet(i:int=0) -> Vector2:
	var width := get_viewport_rect().size.x
	return Vector2(width*([0.459,0.665,0.862][i] if pack else .752),Stage.floor_y(self)+([-20,6,-23][i] if pack else 0))

func panel(i:int) -> Rect2:
	return Rect2(feet(i).x-115,(feet(i).y-318 if pack else 104+Stage.margin(get_viewport_rect().size)),230,44)

func pick(at: Vector2) -> Node:
	for i in labels.size():
		if not living(i): continue
		var area := Rect2(feet(i)-Vector2(163,270 if pack else 468),Vector2(326,290 if pack else 488))
		if area.has_point(at) or panel(i).has_point(at): return members[i]
	return null

func aim(actor, model, strong:bool) -> void:
	var point: Vector2 = actor.to_local(feet(members.find(model))+Vector2(-78,-117 if pack else -182))
	actor.reach = point.x-121
	actor.height = point.y+(42 if strong else 149)
	actor.impact_at = point

func sound(cue:String) -> void:
	var player := AudioStreamPlayer.new()
	if cue == "ceniza": player.stream = preload("res://audio/bailarin/ceniza.wav")
	else:
		var variant:int = variations.get(cue,0)
		variations[cue] = (variant+1)%3
		player.stream = load("res://audio/anillo/%s%d.wav" % [cue,variant])
	player.bus = AudioManager.mix162.route("impacto" if cue == "herida" else cue)
	player.volume_db = -2
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func start(i:int,key:String,seconds:float) -> void:
	active = i
	clip = key
	if material is ShaderMaterial:
		material.set_shader_parameter("solid",key.begins_with("estocada") or key.begins_with("sentencia"))
	age = 0
	duration = seconds
	queue_redraw()
	if not pack:
		pages.resize(1)
		for page in ceili(CLIPS[key][0]/20.0):
			pages.append(load("res://art/anillo/%s_%d.png" % [key,page]))

func rest() -> void:
	if material is ShaderMaterial:material.set_shader_parameter("solid",false)
	active = -1
	clip = ""
	queue_redraw()
	if not pack: pages.resize(1)

func hurt(model: EnemyVisual,strong:bool) -> void:
	var i := members.find(model)
	var dead := model.current_health <= 0
	heavy = strong or dead
	if pack:
		start(i,"ash" if dead else "hurt",1.67 if dead else (0.672 if strong else 0.29))
		sound("herida")
	else:
		var key := "ceniza0" if dead else ("fuerte0" if strong else "golpe0")
		start(i,key,CLIPS[key][1]*0.001)
	if dead: sound("ceniza")
	await get_tree().create_timer(duration,false).timeout
	rest()

func act(model: EnemyVisual, move:Dictionary, mult:float) -> void:
	var i := members.find(model)
	if move.type == "BLOCK":
		start(i,"guard",0.52)
		AudioManager.play("shield_block")
		await battle._execute_enemy_action(model,move,mult)
		await get_tree().create_timer(duration,false).timeout
		rest()
		return
	guarded = battle.player_block > 0
	var phase := model.current_intention_index%3
	var pre:float
	if pack:
		heavy = move.value >= 10
		pre = 0.56*[1,1.07,0.94][i]
		start(i,"bite",pre+0.07+0.54*[1,1.07,0.94][i])
		sound("salto")
	else:
		var key:String = ["estocada","tajo","sentencia"][phase]+str(int(guarded))
		var track:Array = CLIPS[key]
		pre = track[1]*0.001
		start(i,key,pre+track[2]*0.001)
		sound("gesto"+str(phase))
	var hp:int = battle.player_current_health
	await get_tree().create_timer(pre-0.15,false).timeout
	if not pack and phase == 2: sound("acero2")
	await battle._execute_enemy_action(model,move,mult)
	if pack:
		if hp > battle.player_current_health: sound("presa")
	elif phase != 2: sound("acero"+str(phase))
	await get_tree().create_timer(maxf(0.01,duration-age),false).timeout
	rest()

func _process(delta:float) -> void:
	clock += delta
	age += delta
	var incoming := 0
	for i in labels.size():
		var label:Label = labels[i]
		label.visible = false
		if not living(i): continue
		var model:EnemyVisual = members[i]
		var m := intent(model)
		var amount := model.get_intent_value(m)
		if m.type == "ATTACK": incoming += amount
		var status := ""
		if model.vulnerable_turns: status += "   Vulnerable %d" % model.vulnerable_turns
		if model.weak_turns: status += "   Débil %d" % model.weak_turns
		label.text = "%s\n%s" % [model.enemy_data.enemy_name,("Aturdido" if model.stun_turns else "%s   %d" % [m.name,amount])+status]
		label.position = panel(i).position+Vector2(0,6)
		label.size = Vector2(panel(i).size.x,99)
		if not pack:
			detail.text = ["Tu segundo ataque suma 9 a Estocada.\nAtaques jugados   %d / 2" % mini(2,battle.bv.ataques),"Tu primer ataque contra Tajo suma 2 de daño.","El rayo de Sentencia atraviesa hasta 5 de bloqueo."][model.current_intention_index%3]
			detail.position = panel(i).position+Vector2(-830,78)
			detail.size = Vector2(599,112)
	detail.visible = false
	if pack:
		var hint := "Tres vivos   ·   +3 por mordida" if pressure() else "Manada dispersa"
		if living(1): hint += "     /     Vínculo   +4 al II" if living(0) else "     /     Vínculo roto"
		detail.text = hint+"\nAtaque total   %d     ·     Daño previsto   %d" % [incoming,maxi(0,incoming-battle.player_block)]
		if battle._enemy_turn_active: detail.text = hint
		detail.position = Vector2(feet(1).x-460,310)
		detail.size = Vector2(920,88)
	queue_redraw()

func shadow(pos:Vector2,alpha:float) -> void:
	draw_set_transform(pos,0,Vector2(1,0.13))
	for j in 5: draw_circle(Vector2.ZERO,122-j*14,Color(0.025,0.014,0.025,alpha*0.15))
	draw_set_transform(Vector2.ZERO)

func dog(i:int) -> void:
	var pos := feet(i)
	var f := 5
	var angle := 0.0
	var lift := 0.0
	var fade := 0.0
	var size:float = [345,380,320][i]
	if active != i:
		var value:int = intent(members[i]).value
		var track := 2 if value == 4 else (1 if value>=10 else 0)
		var cycle:Array = TRACKS[track]
		var at := fmod(clock*1000*(1+i*0.046)+i*673,[1960,1530,1625][track])
		for beat in cycle:
			f = beat[0]
			at -= beat[1]
			if at <= 0: break
	elif clip == "bite":
		var rate:float = [1,1.07,0.94][i]
		var back := age >= 0.56*rate+0.07
		var t := clampf((age-0.56*rate-0.07)/(0.54*rate) if back else age/(0.56*rate),0,1)
		var p := smoothstep(0.095,0.89,t) if back else smoothstep(0.19,0.96,t)
		var travel := 1-p if back else p
		pos.x = lerpf(pos.x, (435 if guarded else 374)+size*0.39,travel)
		lift = 4*p*(1-p)*(51 if back else (102 if heavy else 61)+6*i)+travel*(77 if guarded else (118 if heavy else 88))
		angle = -0.11*sin(t*6) if back else 0.13*sin(t*5)-0.035*i
		f = (14 if t<0.105 else 16+mini(7,int(t*8))) if back else 8+mini(5,int(t*7))
		if lift > 15:
			for j in 9:
				var v := fmod(t*2+j*0.381,1)
				draw_circle(pos+Vector2(58+78*v,-lift-60+18*sin(j*9)+41*v*v),3.6-3*v,Color("211821"))
	elif clip != "guard":
		f = 24+(mini(4 if clip=="ash" else 7,int(age/0.084)) if heavy else [0,1,2,1,0][mini(4,int(age/0.058))])
		if clip == "ash": fade = clampf((age-0.42)/1.25,0,1)
	shadow(pos,(1-fade)*(1-lift/230))
	pos.y -= lift
	set_meta("track"+str(i),pos)
	var side := 340*size/305
	var region := Rect2(Vector2(f%4,(f%20)/4)*340,Vector2(340,340))
	draw_set_transform(pos,angle)
	draw_texture_rect_region(pages[f/20],Rect2(-side/2,-side*329/340,side,side),Stage.source(pages[f/20],region),Color(1,1,1,1-fade))
	draw_set_transform(Vector2.ZERO)
	if fade>0:
		for j in 76:
			var ash := Vector2(104*sin(j*34.8)+fade*j,-34-j%53-fade*(77+j*2))
			draw_circle(pos+ash,1+j%3,Color(0.07,0.04,0.08,sin(fade*PI)))

func knight() -> void:
	if active < 0:
		set_meta("track0",feet())
		var f := int(clock*7)%8
		shadow(feet(),1)
		last_drawn=pages[0]
		draw_texture_rect_region(last_drawn,Rect2(feet()-Vector2(233,434),Vector2(474,474)),Rect2(Vector2(f%4,f/4)*448,Vector2(448,448)))
	else:
		var track:Array = CLIPS[clip]
		var f := mini(track[0]-1,int(age/duration*track[0]))
		var tile := Vector2(track[3],384)
		# La barra de Clea queda por debajo del escudo en este escenario.
		var origin := feet()
		if clip.begins_with("estocada") or clip.begins_with("tajo"):
			var beat:float = track[1]*0.001
			var arrival := smoothstep(beat*0.39,beat,age)*(1-smoothstep(beat+0.08,beat+track[2]*0.00082,age))
			origin.y -= 6*arrival
			origin.x -= (feet().x-1540)*arrival
		var fraction:=preload("res://scripts/combat/rastros.gd").center(pages[1+f/20],f)
		set_meta("track0",Vector2(origin.x-(1580-track[4])*1.04+tile.x*2.08*fraction,origin.y) if clip.begins_with("estocada") or clip.begins_with("tajo") else feet())
		shadow(get_meta("track0"),.83)
		last_drawn=pages[1+f/20]
		draw_texture_rect_region(last_drawn,Rect2(origin-Vector2(1580-track[4],718)*1.04,tile*2.08),Stage.source(last_drawn,Rect2(Vector2(f%4,(f%20)/4)*tile,tile)))

# Los comandos de CanvasItem usan el RID hasta el siguiente redibujado.
var last_drawn:Texture2D
func _draw() -> void:
	for i in labels.size():
		if not living(i): continue
		var chosen:bool = battle.targeting_line.is_active and battle.targeting_line.current_target == members[i]
		
		if chosen: draw_arc(feet(i)-Vector2(0,85 if pack else 160),133 if pack else 173,0,TAU,64,GOLD,3,true)
		if pack and active!=i: dog(i)
	if pack:
		if active>=0: dog(active)
	elif living(0) or active>=0: knight()

