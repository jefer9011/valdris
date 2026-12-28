extends "res://scripts/combat/anillo.gd"
var atlas:Texture2D
var bank:={}
var pool:Array[AudioStreamPlayer]=[]
const FIN_CENIZA:=1.41
var fallen:=false
func setup(combat,_restored:bool):
	battle=combat
	members[0]=battle.enemy
	battle.enemy.hide()
	battle.enemy.detection_area.collision_layer=0
	battle.targeting_line.zones=pick
	battle.combat_ui.ritual_layout.reflow()
	detail=Label.new()
	add_child(detail)
	detail.hide()
	var bg:=TextureRect.new()
	battle.combat_ui.ritual_layout.backdrop.add_child(bg)
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bg.texture=preload("res://art/escenarios/jauria.png")
	atlas=load("res://sastre/poses.png")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for key in ["aguja","hilo","cose","abrir","fin"]:
		bank[key]=load("res://sastre/"+key+".wav")
	for i in 9:
		var p:=AudioStreamPlayer.new()
		p.bus=AudioManager.mix162.route("impacto")
		add_child(p)
		pool.append(p)
	cue("cose",-9)

func cue(key:String,db:float=-4.):
	for p in pool:
		if not p.playing:
			p.stream=bank[key]
			p.volume_db=db
			p.play()
			return

func pick(at:Vector2)->Node:
	if living(0) and (panel(0).has_point(at) or Rect2(feet()-Vector2(189,437),Vector2(330,455)).has_point(at)):return members[0]
	return null

var stitches:=2
var repaired:=false
var pending_thread:=false
var expires:=-1
var pair:Array=[]
func partner(card):
	if battle.turn_count!=expires or pair.size()!=2 or not card in pair:return null
	var other=pair[1-pair.find(card)]
	if not is_instance_valid(other) or other.is_leaving or other.is_queued_for_deletion() or other.get_parent()!=battle.combat_ui.hand_container:return null
	return other

func release(card):
	var other=partner(card)
	if other==null:return
	pair.clear()
	other.is_leaving=true
	battle.deck_manager.discard_card(other.base_card_data if other.base_card_data else other.card_data)
	other.get_parent().remove_child(other)
	other.queue_free()

func bind_hand():
	pair.clear()
	if not pending_thread:return
	pending_thread=false
	var cards=battle.combat_ui.hand_container.get_children().filter(func(x):return not x.is_leaving and not x.is_queued_for_deletion())
	if cards.size()>=2:
		link(cards.front(),cards.back())

func link(first,last):
	pair=[first,last]
	expires=battle.turn_count
	for card in pair:
		var mark:=Label.new()
		mark.z_index=18
		mark.name="HiloDelDestino"
		mark.text="✦ Hilo"
		mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
		mark.add_theme_color_override("font_color",Color("f4c78b"))
		mark.add_theme_color_override("font_outline_color",Color("210e19"))
		mark.add_theme_constant_override("outline_size",6)
		mark.add_theme_font_size_override("font_size",18)
		card.add_child(mark)
		mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		mark.position.y=39

func encounter_save()->Dictionary:
	var indices=[]
	if expires==battle.turn_count and pair.size()==2:
		var cards=battle.combat_ui.hand_container.get_children().filter(func(x):return not x.is_leaving and not x.is_queued_for_deletion())
		for i in cards.size():
			if cards[i] in pair:indices.append(i)
	return {"stitches":stitches,"repaired":repaired,"pending":pending_thread,"indices":indices}

func encounter_load(state:Dictionary):
	stitches=clampi(int(state.get("stitches",2)),0,2)
	repaired=state.get("repaired",false)
	pending_thread=state.get("pending",false)
	var ids=state.get("indices",[])
	var cards=battle.combat_ui.hand_container.get_children()
	if ids.size()==2 and ids[0]>=0 and ids[1]>ids[0] and ids[1]<cards.size():
		link(cards[int(ids[0])],cards[int(ids[1])])

var snap:=-5.
var stab:=-5.
var pin:=-5.
var pose:=0
var offset:=Vector2.ZERO
var tilt:=0.
var flight:Tween

func hilvan()->int:
	if members[0].active_intention().name=="Pespunte":
		stitches=maxi(0,stitches-1)
		return 0
	if members[0].active_intention().name!="Hilván" or stitches==0:return 0
	stitches-=1
	snap=clock
	layers=3 if stitches else 5
	ripped=feet()+offset+Vector2(-23,-284)
	cue("hilo" if stitches else "abrir")
	return 0 if stitches else 6

func intent(model:EnemyVisual)->Dictionary:
	var move:Dictionary=model.active_intention().duplicate()
	if move.name=="Pespunte":
		move.name="Bordar el destino"
		move.description="Faltan %d ataques para cortar el hilo. Si queda intacto, jugar una carta enlazada descarta la otra en la próxima mano."%stitches if stitches else "Costura rota. El ataque se mantiene."
	if move.name=="Hilván":
		if stitches==2 and not repaired:
			move.type="BLOCK"
			move.value=7
			move.description="Sin ataques, se cose al suelo y gana 7 de Bloqueo una vez por combate. Cortar el hilo provoca un ataque de %d. El segundo ataque del turno inflige +6 de daño."%model.get_intent_value(model.active_intention())
		elif stitches==2:
			move.description="El primer ataque corta el hilo. El segundo inflige +6 de daño este turno. Ya no puede coserse al suelo."
		elif stitches==1:move.description="Hilo cortado. El próximo ataque inflige +6 de daño este turno."
		else:move.description="Se ha aprovechado la abertura. El Descosido contraataca."
	return move

func glide(frame:int,dest:Vector2,angle:float,span:float):
	pose=frame
	if flight:flight.kill()
	flight=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	flight.tween_property(self,"offset",dest,span)
	flight.tween_property(self,"tilt",angle,span)
	await get_tree().create_timer(span,false).timeout

func act(model:EnemyVisual,move:Dictionary,mult:float):
	if move.type=="BLOCK":
		pin=clock
		cue("cose")
		await glide(1,Vector2(-15,31),-.09,.65)
	else:
		var deep:bool=move.name=="Aguja de luto"
		await glide(1,Vector2(9,-8),.06,.12)
		await glide(2,Vector2(57,-35 if deep else 0),.14,.31 if deep else .19)
		cue("aguja")
		stab=clock
		var clea=battle.player_visual.clea
		target_point=to_local(clea.to_global(clea.follow)+Vector2(78,-179))
		await glide(3,Vector2(-176,-22 if deep else 15),-.075,.116)
	await battle._execute_enemy_action(model,move,mult)
	if not living(0):
		await hurt(model,true)
		return
	if move.type!="BLOCK":
		await glide(3,Vector2(-114,-7),-.04,.21)
		await glide(1,Vector2(11,-6),.045,.14)
	await glide(1,Vector2.ZERO,0.,.18)
	if move.name=="Bordar el destino" and battle.player_current_health>0:
		pending_thread=stitches>0
	stitches=2
	if move.type=="BLOCK":repaired=true
	pose=0

func hurt(model:EnemyVisual,strong:bool):
	if fallen:return
	fallen=model.current_health<=0
	age=0
	if fallen:
		cue("fin")
		await glide(4,Vector2(37,0),.24,.19)
		await glide(5,Vector2.ZERO,0.,.24)
		if age<FIN_CENIZA:
			await get_tree().create_timer(FIN_CENIZA-age,false).timeout
		return
	if clock-snap>.12:cue("hilo",-9)
	await glide(4,Vector2(45 if strong else 24,-11),.11,.13)
	await glide(1,Vector2.ZERO,0.,.16)
	pose=0

func _process(dt:float):
	clock+=dt
	cloth.advance(minf(dt,.04),clock,offset+Vector2(0,tilt*120.))
	age+=dt
	queue_redraw()

const REGIONS=[Rect2(120,0,305,508),Rect2(580,0,370,508),Rect2(1037,0,488,508),Rect2(0,535,601,465),Rect2(601,520,412,495),Rect2(1015,710,521,292)]
const PIVOTS=[Vector2(268,491),Vector2(771,491),Vector2(1290,491),Vector2(331,976),Vector2(834,994),Vector2(1278,960)]

const HAND=[Vector2(207,186),Vector2(717,145),Vector2(1206,74),Vector2(96,674),Vector2(650,615),Vector2(1107,936)]
const TIP=[Vector2(243,178),Vector2(761,158),Vector2(1267,103),Vector2(15,687),Vector2(601,656),Vector2(1020,956)]
const CHEST=[Vector2(238,183),Vector2(757,164),Vector2(1280,186),Vector2(286,686),Vector2(800,645),Vector2(1249,845)]
var cloth=preload("res://sastre/pano.gd").new()
var target_point:=Vector2.ZERO
var ripped:=Vector2.ZERO
var layers:=0

func silk(a:Vector2,b:Vector2,control:Vector2,tension:float,opacity:float,thin:=false):
	if opacity<.015 or a.distance_squared_to(b)<2.:return
	var line:=PackedVector2Array()
	for i in 25:
		var u:=i/24.
		var point:=a.lerp(control,u).lerp(control.lerp(b,u),u)
		point+=Vector2(7*sin(clock*9.-u*9.),12*cos(clock*12.-u*11.))*sin(PI*u)*tension
		line.append(point)
	draw_polyline(line,Color("390914",opacity*.88),2.2 if thin else 4.,true)
	draw_polyline(line,Color("be3026" if thin else "e64a33",opacity),1. if thin else 1.8,true)
	var k:=int(fposmod(clock*1.42,1.)*23)
	draw_line(line[k],line[k+1],Color("ffd29b",opacity*.85),1.25,true)

func glint(p:Vector2,f:float):
	if f<.02:return
	for i in 3:draw_circle(p,3.+4*i,Color("ffbd51",.13*f))
	for axis in [Vector2(10,-3),Vector2(4,14)]:
		draw_line(p-axis*f,p+axis*f,Color("fff3c7",f),1.35,true)

func cast_needle(tip:Vector2,v:float):
	# La aguja sale del guante, atraviesa el aire y retrocede por el mismo hilo.
	var reach:=smoothstep(.035,.265,v)*(1.-smoothstep(.303,.476,v))
	var tangent:=tip.direction_to(target_point)
	var p:=tip.lerp(target_point,reach)
	var tail:=p-tangent*minf(85.,p.distance_to(tip))
	var arc:=sin(reach*PI)*(80. if v<.29 else -69.)
	silk(tip,tail,tip.lerp(tail,.5)+Vector2(0,arc),.45,1.)
	if reach>.02:
		draw_line(tail,p,Color("733d1b"),5.,true)
		draw_line(tail,p,Color("fff0ac"),2.3,true)
		draw_circle(tail,3.,Color("e9ae57"),false,1.2,true)
		glint(p,reach)
	var hit:=clampf((v-.25)/.23,0.,1.)
	if hit>0.:
		for i in 10:
			var d:=Vector2.from_angle(i*2.4)
			var pos:=target_point+d*sqrt(hit)*(27+i*5)
			draw_line(pos,pos+d*12,Color("ffdb97",1.-hit),1.65,true)

func loose_ends(seam:Vector2,v:float):
	# Cada puntada se parte en dos extremos que retroceden, se curvan y caen.
	for i in layers:
		var t:=maxf(0.,v-i*.019)
		var a:=1.-smoothstep(.27,.78,t)
		var recoil:=1.-exp(-t*16.)
		for side in [-1.,1.]:
			var root:=seam+Vector2(11*side,10*i-13)
			var d:=Vector2(side*(80+26*sin(i*2.)), -67+31*i)
			var tip:=ripped+Vector2(0,i*10-13)+d*recoil+Vector2(22*sin(i+9*t)*recoil,288*t*t)
			var control:=root.lerp(tip,.45)+Vector2(23*side,58*cos(i*2.+t*13.))*recoil
			silk(root,tip,control,recoil,a,i%2==1)
			glint(tip,.58*(1.-smoothstep(0.,.27,t)))
	for j in 19:
		var t:=maxf(0.,v-.006*j)
		var vel:=Vector2.from_angle(j*2.4)*(84+18*(j%8))
		var p:=ripped+vel*(1.-exp(-4*t))*.65+Vector2(0,210*t*t)
		draw_line(p,p+vel.normalized()*(5+j%7),Color("ffc785" if j%3==0 else "bd3822",1.-smoothstep(.1,.62,t)),1.4,true)

func _draw():
	if not atlas:return
	var fade:=1.-smoothstep(.73,FIN_CENIZA,age) if fallen else 1.
	if fade<=0:return
	var foot:=feet()
	var hilo:=clock-stab
	var tiron:=sin(PI*smoothstep(.118,.265,hilo))
	var recogida:=sin(PI*smoothstep(.27,.48,hilo))
	var base:=foot+Vector2(-13.*tiron+8.*recogida,5.*recogida)+offset+Vector2(5*sin(clock*2.),-31+8*sin(clock*2.9))*(0. if pose==5 else 1.)
	var frame:=pose
	var phase:=fposmod(clock,4.2)
	if pose==0 and stitches==2 and phase>3.48:frame=1
	var rotation:=tilt-.026*tiron+.013*recogida+.023*sin(clock*2.3) if pose!=5 else 0.
	var xform:=Transform2D(rotation,Vector2.ONE*.824,0.,base)
	shadow(foot+Vector2(offset.x*.8,0),fade*.87)
	cloth.build(frame,REGIONS[frame],PIVOTS[frame],atlas.get_size(),clock,0. if frame==5 else 1.)
	draw_mesh(cloth.mesh,atlas,xform,Color(1,1,1,fade))
	if fallen:return
	var seam:Vector2=xform*(CHEST[frame]-PIVOTS[frame])
	var hand:Vector2=xform*(HAND[frame]-PIVOTS[frame])
	var needle:Vector2=xform*(TIP[frame]-PIVOTS[frame])
	var flick:=.5+.5*sin(clock*4.)
	draw_line(hand,needle,Color("ffdc8a",.48+.39*flick),1.6,true)
	glint(needle,.14+.28*flick if frame!=2 else .95)
	if frame!=3:
		var slack:=19.+9*sin(clock*4.) if stitches==2 else 59.
		silk(hand,seam,hand.lerp(seam,.5)+Vector2(-slack,slack*1.63),.58,.92,true)
	if clock-pin<1.15:
		for i in 5:
			var t:=clock-pin-i*.072
			if t<=0:continue
			var anchor:=foot+Vector2(48*i-104,4*sin(i*4.))
			var p:=needle.lerp(anchor,smoothstep(0.,.182,t))
			var fade_pin:=1.-smoothstep(.53,.79,t)
			silk(needle,p,needle.lerp(p,.5)+Vector2(sin(i*4.)*43,69)*(1.-smoothstep(0.,.31,t)),.36,fade_pin)
			glint(p,fade_pin*(1.-smoothstep(.18,.31,t)))
	if clock-stab<.48:cast_needle(needle,clock-stab)
	if clock-snap<.91:loose_ends(seam,clock-snap)
