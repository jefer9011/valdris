extends Node2D
const Stage=preload("res://scripts/ui/ritual/escenario.gd")
## Dos blancos sobre una única reserva de vida. El cuello no es un esbirro.
const ATLAS = "res://art/testigo/"
const COLORS = [Color("#63efdf"), Color("#cc99ff"), Color("#ff6576")]
const GOLD = Color("#efce86")
const SIZE = 598.0
const DURATIONS = [0.96,1.16,1.34]
var battle
var orbit := 0.0
var gaze := Vector2.ZERO
var iris:=ShaderMaterial.new()
var engraving:Material
var satellites:=preload("res://scripts/combat/orbitas28.gd").new()
var breathing:=0.
var last_idle:=""
var phase := 0
var cut := false
# Un bit por sitial. Se conserva solo en el combate que originó los fragmentos.
var heard := 0
var court = preload("res://scripts/ui/ritual/tribunal.gd").new()
var last := ""
var marked: CardVisual
var sheets := {}
var points: Dictionary
var clip := "idle0"
var elapsed := 0.0
var duration := 1.6
var frame := 0
var abyss := TextureRect.new()
var info: Label
var title: Label
var popup: Label

func setup(combat) -> void:
	iris.shader=preload("res://scripts/combat/iris_testigo.gdshader")
	battle = combat
	battle.combat_ui.ritual_layout.reflow()
	battle.madness_eye.hide_eye()
	battle.madness_eye.hide()
	battle.enemy.hide()
	battle.enemy.detection_area.collision_layer = 0
	battle.targeting_line.zones = pick
	points = preload("res://scripts/combat/testigo_points.gd").TRACK
	for key in points.keys()+["beam0","beam1","beam2","beam3"]:
		sheets[key] = load(ATLAS+key+".png")
	satellites.setup(self)
	Stage.mount(battle,"testigo",abyss)
	court.setup(self)
	battle.combat_ui.ritual_layout.backdrop.add_child(court)
	title = RitualDesign.label("TESTIGO DE LA OBRA",24,GOLD,true)
	info = RitualDesign.label("",21)
	popup = RitualDesign.label("",26,GOLD,true)
	for label in [title,info,popup]:
		add_child(label)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_constant_override("outline_size",5)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size = Vector2(340,190)
	popup.z_index = 8

func hand() -> Array:
	return battle.combat_ui.hand_container.get_children().filter(func(card): return card is CardVisual and not card.is_leaving and not card.is_queued_for_deletion())

func begin() -> void:
	phase = battle.enemy.current_intention_index % 3
	cut = false
	last = ""
	marked = null
	battle.enemy.set_block(0)
	if battle.turn_count > 1: play("bind"+str(phase),1.23)
	if phase == 0:
		var cards := hand()
		var pool := cards.filter(func(card): return card.card_data.card_type != CardData.CardType.ATTACK)
		if pool.is_empty(): pool = cards
		if not pool.is_empty(): marked = pool[(3201+battle.turn_count)%pool.size()]
	badges()

func snapshot() -> Dictionary:
	return {"heard":heard, "cut":cut, "last":last, "marked":hand().find(marked) if is_instance_valid(marked) else -1}

func restore(state: Dictionary) -> void:
	phase = battle.enemy.current_intention_index % 3
	cut = state.get("cut",false)
	heard = int(state.get("heard",0)) & 7
	for i in 3:
		if heard & (1<<i):
			battle.log_event(court.transcript(i),"INFO")
	last = state.get("last","")
	var index: int = state.get("marked",-1)
	var cards := hand()
	marked = cards[index] if index >= 0 and index < cards.size() else null
	rest()
	badges()

func family(data: CardData) -> String:
	if data.card_type == CardData.CardType.ATTACK: return "Ataque"
	if data.block > 0 or data.id == "bv_voto": return "Defensa"
	return "Plegaria"

func extra_block(data: CardData) -> int:
	return 6 if phase == 1 and not cut and last == family(data) else 0

func badges() -> void:
	for card in hand():
		var label = card.visual_root.get_node_or_null("Vinculo")
		if label == null:
			label = RitualDesign.label("",17,COLORS[phase])
			label.name = "Vinculo"
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.z_index = 7
			label.add_theme_constant_override("outline_size",8)
			label.position = Vector2(14,172)
			label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			label.size=Vector2(247,28)
			card.visual_root.add_child(label)
		label.text = ""
		if cut: continue
		if is_instance_valid(marked) and marked == card: label.text = "−6 CORDURA"
		elif phase == 1: label.text = family(card.card_data)+("  +6 ◇" if extra_block(card.card_data) else "")

func before(card, cutting: bool) -> void:
	if not cutting and not cut:
		if is_instance_valid(marked) and marked == card:
			battle.sanity_manager.change_sanity(-6)
			battle.log_event("Delación · −6 de cordura","ENEMY")
		if extra_block(card.card_data):
			battle.enemy.set_block(battle.enemy.block+6)
			flash("Memoria  +6 ◇")
	if is_instance_valid(marked) and marked == card: marked = null
	last = family(card.card_data)
	badges()

func can_cut(data: CardData) -> bool:
	return not cut and alive() and data.card_type == CardData.CardType.ATTACK and not data.is_aoe and data.targeting_mode == CardData.TargetingMode.SINGLE_ENEMY

func alive() -> bool:
	return is_instance_valid(battle.enemy) and battle.enemy.current_health > 0

func pick(at: Vector2) -> Node:
	if not alive(): return null
	if not cut and neck().distance_to(at) < 65: return self
	if eye().distance_to(at) < 123: return battle.enemy
	return null

func origin() -> Vector2:
	return Vector2(get_viewport_rect().size.x*.652-SIZE*.5,Stage.floor_y(self)-SIZE*357/384)

func neck() -> Vector2:
	var point = points[clip][frame]
	return origin()+(Vector2(point[0],point[1])-Vector2(1098,68))*SIZE/675.0

var blend:=0.
func visual_neck() -> Vector2:
	var index:=mini(frame+1,points[clip].size()-1)
	var point=points[clip][index]
	var dest:=origin()+(Vector2(point[0],point[1])-Vector2(1098,68))*SIZE/675.
	return neck().lerp(dest,blend)

func eye() -> Vector2:
	return origin()+Vector2(0.443,0.265)*SIZE

func aim(actor, heavy: bool, interrupting: bool) -> void:
	var pos: Vector2 = actor.to_local(neck() if interrupting else eye())
	actor.reach = pos.x-121
	actor.height = maxf(-20,pos.y+(42 if heavy else 149))
	actor.impact_at = pos

func interrupt(data: CardData) -> void:
	var actor = battle.player_visual.clea
	var heavy := data.id == "bv_golpe" or data.damage >= 8
	actor.strike(battle.enemy,heavy)
	aim(actor,heavy,true)
	await get_tree().create_timer(0.35 if heavy else 0.27).timeout
	actor.effect("fx2" if heavy else "fx0",actor.impact_at)
	cut = true
	marked = null
	battle.enemy.set_block(0)
	play("cut"+str(phase),0.9)
	flash("Vínculo roto")
	badges()
	battle.log_event("Vínculo roto · Ojo abisal intacto","INFO")
	var first := (heard & (1<<phase)) == 0
	heard |= 1<<phase
	court.sever(phase,first)
	AudioManager.cue_162("corte")
	if first: battle.log_event(court.transcript(phase),"INFO")

func flash(text: String) -> void:
	popup.text = text
	popup.position = neck()+Vector2(-90,-65)
	popup.modulate.a = 1
	var tween := create_tween().set_parallel()
	tween.tween_property(popup,"position:y",popup.position.y-48,0.7)
	tween.tween_property(popup,"modulate:a",0,0.45).set_delay(0.35)

var impact:=0.

func empty_host(at:Vector2)->bool:
	return cut and alive() and at.distance_to(eye())>123 and at.distance_to(neck()+Vector2(0,46))<110

func hit() -> void:
	impact=.38
	if not alive():
		play("free",1.55)
	elif not cut: play("hurt"+str(phase),0.41)

func release_body() -> void:
	var banco=preload("res://scripts/map/encounter_cache.gd").en_combate(self,"testigo")
	if banco:banco.turno(["destino1","destino2","destino3"] if battle.sanity_manager.current_sanity<25 else ["destino1","destino2"])
	if clip != "free": play("free",1.55)
	await get_tree().create_timer(maxf(0.01,duration-elapsed)).timeout

func intent() -> Dictionary:
	var action: Dictionary = battle.enemy.enemy_data.get_intention(phase).duplicate()
	if cut and phase == 2: action.value = 9
	return action

func chant() -> void:
	var cue:=str(3 if cut else phase)
	AudioManager.cue_162("canto"+cue)
	play("weak" if cut else "chant"+str(phase),0.96 if cut else DURATIONS[phase])
	get_tree().create_timer(duration*.66,false).timeout.connect(_echo.bind(cue))
	await get_tree().create_timer(duration*0.66-0.15).timeout

func _echo(cue:String) -> void:
	if alive(): AudioManager.cue_162("eco"+cue)

func play(key: String, seconds: float) -> void:
	clip = key
	duration = seconds
	elapsed = 0
	frame = 0

func rest() -> void:
	play("broken" if cut else "idle"+str(phase),1.0 if cut else 1.6)

func panel() -> Vector2:
	return Vector2(get_viewport_rect().size.x-432,192)

var pointer_position:=Vector2.INF
func _input(event:InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		pointer_position=event.position

func _process(delta: float) -> void:
	elapsed += delta
	orbit += delta
	impact=move_toward(impact,0.,delta)
	if material!=iris:engraving=material
	var cursor_screen:=pointer_position if pointer_position.is_finite() else get_viewport().get_mouse_position()
	var pointer:Vector2=get_global_transform_with_canvas().affine_inverse()*cursor_screen
	if battle.targeting_line.is_active:pointer=to_local(battle.targeting_line.target_pos)
	var distance:=pointer-eye()
	var desired:=Vector2(tanh(distance.x/390.),tanh(distance.y/340.))
	gaze=gaze.lerp(desired,1.-exp(-delta*10.))
	var waiting:=clip.begins_with("idle") or clip=="broken"
	if not waiting and clip!="free" and elapsed>=duration:
		var carry:=elapsed-duration
		rest()
		elapsed=carry
		waiting=true
	var count:int=points[clip].size()
	var transfer:=clip.begins_with("bind") or clip.begins_with("cut")
	blend=0.
	if waiting or transfer:
		if last_idle!=clip:
			breathing=0.
			last_idle=clip
		breathing+=delta
		# Cambios de dirección suaves, sin saltar del último cuadro al primero.
		var cursor:float=(count-1)*(.5-.5*cos(breathing*PI/2.55))
		if transfer:cursor=clampf(elapsed/duration,0.,1.)*(count-1)
		frame=int(cursor)
		blend=cursor-frame
		var next:=mini(frame+1,count-1)
		material=iris
		iris.set_shader_parameter("siguiente",Vector2(next%4,next/4))
		iris.set_shader_parameter("mezcla",cursor-frame)
		iris.set_shader_parameter("roto",cut)
		iris.set_shader_parameter("transfer",transfer)
		iris.set_shader_parameter("neck_center",(visual_neck()-origin())*(576./SIZE))
		iris.set_shader_parameter("mirada",gaze)
		iris.set_shader_parameter("pulso",orbit)
		var period:=fmod(orbit,8.)
		var start:=2.48 if period<5. else 6.11
		var pause:=.16 if period<5. else .066
		var since:=period-start
		var closed:=smoothstep(0.,.155,since)*(1.-smoothstep(.155+pause,.4+pause,since))
		iris.set_shader_parameter("apertura",(1.-closed)*(1.-.95*sin(PI*impact/.38)))
	else:
		material=engraving
		var paso:=elapsed/duration
		if clip.begins_with("chant") or clip=="weak":
			paso=preload("res://scripts/combat/compas.gd").pose(paso,.66,0.,.45 if not cut else .21)
		frame=mini(int(paso*count),count-1)
	satellites.advance(self,delta)
	abyss.modulate.a = move_toward(abyss.modulate.a,0.66 if battle.sanity_manager.current_sanity < 25 else 0.0,delta)
	title.visible = false
	info.visible = false
	if alive():
		title.position = panel()
		info.position = panel()+Vector2(0,46)
		var action := intent()
		var hint: String = action.description
		if cut: hint = "Vínculo roto hasta el siguiente turno."
		elif phase == 1 and last != "": hint += " Última · "+last
		elif phase == 0 and not is_instance_valid(marked): hint = "La marca se ha consumido."
		info.text = "%s   ✦  %d\n%s" % [action.name,battle.enemy.get_intent_value(action),hint]
		info.modulate = COLORS[phase] if not cut else GOLD
	queue_redraw()

func _draw() -> void:
	var region := Rect2(Vector2(frame%4,frame/4)*384,Vector2.ONE*384)
	Stage.shadow(self,origin()+Vector2(SIZE*.5,SIZE*357/384),218,.88)
	draw_texture_rect_region(sheets[clip],Rect2(origin(),Vector2.ONE*SIZE),Stage.source(sheets[clip],region))
	if not alive(): return
	if impact>0:
		var t:=1.-impact/.38
		var power:=sin(t*PI)
		var center:=eye()+Vector2(9*power,-3*power)
		draw_circle(center,76,Color("120919",.48*power))
		for side in [-1,1]:
			var lid:=PackedVector2Array()
			for i in 25:
				var x:=i/12.-1.
				lid.append(center+Vector2(76*x,side*(1.-x*x)*(36.-34.*power)))
			draw_polyline(lid,Color(GOLD,power),2.,true)
		for i in 13:
			var ray:=Vector2.from_angle(i*2.4)
			var p:=center+ray*(50.+t*(58+i%4*11))
			draw_line(p,p+ray*power*12,Color(GOLD,power),1.8,true)
	if clip.begins_with("idle") or clip == "broken":
		for i in 30:
			var angle := orbit*(0.24+0.04*(i%4))+i*2.4
			var spark := eye()+Vector2.from_angle(angle)*(106+13*sin(i*18.0+orbit))
			draw_circle(spark,1.3+0.6*sin(angle),Color(GOLD,0.4+0.38*sin(orbit*3+i)))
	if clip.begins_with("chant") or clip == "weak": beam()
	if battle.targeting_line.is_active and battle.targeting_line.target_validator.is_valid() and battle.targeting_line.target_validator.call(battle.enemy):
		ring(eye(),103,"Ojo abisal · daño",GOLD)
		if not cut: ring(neck(),45,"Cortar vínculo",COLORS[phase])
		elif empty_host(to_local(battle.targeting_line.target_pos)):
			ring(neck(),43,"Sin vínculo · 0 daño",Color("baa998"))
	elif not cut:
		draw_arc(neck(),39,0,TAU,60,Color(COLORS[phase],0.52),1.6,true)

func ring(center: Vector2, radius: float, text: String, color: Color) -> void:
	var focus: bool = battle.targeting_line.target_pos.distance_to(center) <= radius+20
	draw_arc(center,radius,0,TAU,80,color,4 if focus else 1.8,true)
	var pos := center+Vector2(-99,radius+6)
	draw_rect(Rect2(pos,Vector2(198,30)),Color("0e0c10ea"))
	draw_string(ThemeDB.fallback_font,pos+Vector2(0,22),text,HORIZONTAL_ALIGNMENT_CENTER,198,19,color)

func beam() -> void:
	var src := eye() if cut else neck()
	var end: Vector2 = battle.player_visual.clea.to_global(Vector2(0,-140))
	var point = points[clip][frame]
	var a := Vector2(560,97) if cut else Vector2(point[0],point[1])*0.4
	var b := Vector2(149,174)
	var angle := (b-a).angle_to(end-src)
	var ratio := src.distance_to(end)/a.distance_to(b)
	draw_set_transform(src-a.rotated(angle)*ratio,angle,Vector2.ONE*ratio)
	var tile := Vector2(768,320)
	draw_texture_rect_region(sheets["beam"+str(3 if cut else phase)],Rect2(Vector2.ZERO,tile),Rect2(Vector2(frame%4,frame/4)*tile,tile))
	draw_set_transform(Vector2.ZERO)

