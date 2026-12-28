extends "res://scripts/combat/anillo.gd"
var movimiento244:=preload("res://scripts/ui/ritual/mov244.gd").new()
const TRACK = {"hp":58,"idle0":[27,1653],"song0":[20,760],"hurt0":[7,240],"heavy0":[10,355],"end0":[21,790],"idle1":[41,2513],"song1":[24,910],"hurt1":[7,240],"heavy1":[10,355],"end1":[21,790],"idle2":[53,3307],"song2":[30,1130],"hurt2":[7,240],"heavy2":[10,355],"end2":[21,790],"cut2":[30,1130]}
const CUES = ["Velo al cuello","Brazo sobre el pecho","Velo desplegado"]
const RUNES = [preload("res://art/voz/sign0.png"),preload("res://art/voz/sign1.png"),preload("res://art/voz/sign2.png")]
var word := 0
var verse := 0
var last_turn := -1
var curse := false
var echo := ""
var previous:Texture2D
var casting := false
var echo_label:Label

func setup(combat,restored:bool) -> void:
	reserva_clips=Banco.en_combate(self,"voz")
	super.setup(combat,true)
	pages.clear()
	battle.madness_eye.modulate.a=0.35
	labels[0].text="INTÉRPRETE DEL UMBRAL"
	echo_label=RitualDesign.label("",21,GOLD,true)
	echo_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	add_child(echo_label)
	var state:Dictionary=RunState.combat_state.get("lengua",{}) if restored else {}
	verse=state.get("verse",RandomNumberGenerator.new().randi() ^ 0x51f7a8)
	curse=state.get("curse",false)
	echo=state.get("echo","")
	word=state.get("word",0)
	last_turn=state.get("turn",-1)
	rest()

func snapshot() -> Dictionary:
	return {"verse":verse,"word":word,"curse":curse,"echo":echo,"turn":last_turn}

func begin() -> void:
	if last_turn==battle.turn_count: return
	last_turn=battle.turn_count
	verse=(1664525*verse+1013904223)&0xffffffff
	word=(verse*3)>>32
	rest()

func known() -> bool:
	return battle.sanity_manager.current_sanity < (50 if word==2 else 25)

func interrupted() -> bool:
	return word==2 and battle.bv.ataques>=2

func on_card(data:CardData) -> void:
	if curse and data.id in ["bv_plegaria","plegaria_menor","absolucion","bv_absolucion"]:
		curse=false
		battle.log_event("Orva · Maldición disipada","SANITY")

func intent(model:EnemyVisual) -> Dictionary:
	var move:=model.enemy_data.get_intention(word).duplicate()
	if interrupted(): move.value=9
	if curse: move.value+=8
	if not battle or not known(): move.name="Signo desconocido"
	return move

func feet(_i:int=0) -> Vector2:
	return Vector2(get_viewport_rect().size.x*.704,Stage.floor_y(self))

func panel(_i:int) -> Rect2:
	return Rect2(feet().x+141,125,230,50)

func animate(key:String) -> void:
	clip=key+str(word)
	age=0
	duration=TRACK[clip][1]*0.001
	queue_redraw()
	pages.clear()
	for page in ceili(TRACK[clip][0]/20.0):
		pages.append(load("res://art/voz/%s_%d.png"%[clip,page]))

func rest() -> void:
	animate("idle")
	preparar_turno()

func preparar_turno():
	if not reserva_clips:return
	var w=str(word)
	var siguiente=str((((1664525*verse+1013904223)&0xffffffff)*3)>>32)
	if last_turn<0:
		reserva_clips.turno(["idle"+w,"idle"+siguiente,"hurt"+siguiente,"heavy"+siguiente])
		return
	var clips=["idle"+w,"hurt"+w,"heavy"+w,"song"+w,"idle"+siguiente,"end"+w]
	if word==2:clips.append("cut2")
	reserva_clips.turno(clips)

func hurt(model:EnemyVisual,strong:bool) -> void:
	var dead:=model.current_health<=0
	animate("end" if dead else ("heavy" if strong else "hurt"))
	if dead: sound("aire")
	await get_tree().create_timer(duration,false).timeout
	if dead: hide()
	else: rest()

func sound(cue:String) -> void:
	var player := AudioStreamPlayer.new()
	if cue == "ceniza": player.stream = preload("res://audio/bailarin/ceniza.wav")
	else:
		var variant:int = variations.get(cue,0)
		variations[cue] = (variant+1)%3
		player.stream = load("res://audio/voz/%s%d.wav" % [cue,variant])
	player.bus = AudioManager.mix162.route(cue)
	player.volume_db = -2
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func act(model:EnemyVisual,move:Dictionary,mult:float) -> void:
	var cue:=str(3 if interrupted() else word)
	animate("cut" if interrupted() else "song")
	casting=true
	sound("voz"+cue)
	await get_tree().create_timer(duration*0.66-0.15,false).timeout
	var actual:=model.enemy_data.get_intention(word)
	move.name=actual.name
	await battle._execute_enemy_action(model,move,mult)
	sound("eco"+cue)
	echo="%s   ·   %s   /   %s   ·   %d"%[CUES[word],actual.name,actual.description,model.get_intent_value(move)]
	battle.log_event(echo,"ENEMY")
	curse=word==1
	if word==0: battle.sanity_manager.change_sanity(-6)
	await get_tree().create_timer(maxf(0.01,duration-age),false).timeout
	casting=false
	rest()

func _process(delta:float) -> void:
	if clip.is_empty(): return
	age+=delta
	if clip.begins_with("idle"): age=fmod(age,8.0)
	var box:=panel(0)
	for label in [labels[0],detail,echo_label]: label.visible=false
	if living(0):
		var model:EnemyVisual=members[0]
		var move:=intent(model)
		labels[0].position=box.position+Vector2(0,13)
		labels[0].size=Vector2(432,68)
		labels[0].text="INTÉRPRETE DEL UMBRAL"
		detail.position=box.position+Vector2(10,185)
		detail.size=Vector2(412,192)
		var value:=model.get_intent_value(move)
		var tag:String=["Cordura −6","Maldición +8","Interrumpida" if interrupted() else "Interrumpe con 2 ataques"][word]
		detail.text="%s   ·   %s   ·   %d\nDaño previsto   %d\n%s"%[move.name,move.description,value,maxi(5,value-battle.player_block),tag] if known() else "LENGUA DEL UMBRAL\n◇   Sin traducción   ◇"
		if curse: detail.text+="\nOrva +8   ·   Usa Plegaria"
		if model.stun_turns: detail.text="Aturdida"
		echo_label.position=box.position+Vector2(8,333)
		echo_label.size=Vector2(416,100)
		echo_label.text="ARCHIVO DEL UMBRAL\nObserva sus manos y el velo." if echo.is_empty() else "ÚLTIMO GESTO\n"+echo.get_slice("   ·   ",0)+"\n"+echo.get_slice("   ·   ",1)+"   ·   "+echo.get_slice("   ·   ",2)
	queue_redraw()

func _draw() -> void:
	if pages.is_empty(): return
	var n:int=TRACK[clip][0]
	var paso:=age/duration
	if clip.begins_with("song") or clip.begins_with("cut"):
		paso=preload("res://scripts/combat/compas.gd").pose(paso,.66,0.,.54)
	var cursor:=minf(n-1,paso*n)
	if clip.begins_with("idle"):
		# Conserva el gesto de la palabra y respira en torno a su pose inicial.
		var breath:=.5-.5*cos(age*TAU/8.)
		cursor=mini(6,n-1)*breath
	var f:=int(cursor)
	var siguiente:=mini(f+1,n-1)
	if clip.begins_with("idle"):siguiente=mini(siguiente,6)
	movimiento244.pose(self,"voz_"+clip,pages[f/20],pages[siguiente/20],f,siguiente,cursor-f,795)
	var tile:=Vector2(630,530)
	var gesto:=0.
	if casting:
		gesto=.022*(smoothstep(.04,.44,paso)-smoothstep(.44,.64,paso))-.038*(smoothstep(.48,.66,paso)-smoothstep(.66,.99,paso))
	shadow(feet(),1.0-age/duration if clip.begins_with("end") else 1.0)
	previous=pages[f/20]
	var fraction:=preload("res://scripts/combat/rastros.gd").center(previous,f)
	set_meta("track0",feet()+Vector2(clampf((fraction-.52)*tile.x*.96,-84,84),0))
	draw_set_transform(feet(),gesto)
	draw_texture_rect_region(previous,Rect2(-Vector2(315,504)*1.04,tile*1.04),Stage.source(previous,Rect2(Vector2(f%4,(f%20)/4)*tile,tile)))
	draw_set_transform(Vector2.ZERO)
	if not living(0): return
	if battle.targeting_line.is_active and battle.targeting_line.current_target==members[0]:
		draw_arc(feet()-Vector2(0,182),181,0,TAU,72,GOLD,3,true)
	if not casting: return
	var t:=clampf((age/duration-0.32)/0.68,0,1)
	for i in range(2+word*2):
		var source:=feet()-Vector2(112,204)
		var lead:=lerpf(source.x,418,smoothstep(0,1,t*1.85-i*0.034))
		var line:=PackedVector2Array()
		for j in 39:
			var q:=j/38.0
			line.append(Vector2(lerpf(lead,source.x,q),source.y+(i-word-0.5)*17*(1-q)+sin(q*PI)*sin(q*6-i*0.38+t*5)*(35+word*13)))
		var a:=sin(PI*t)*0.82
		draw_polyline(line,Color(0.58,0.36,1,a*0.24),8,true)
		draw_polyline(line,Color(Color("e8cef8" if i%2 else "99baeb"),a),1.6,true)

