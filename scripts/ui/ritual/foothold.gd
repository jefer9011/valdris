extends Node2D
## Sigue las poses en coordenadas del escenario. No cambia las áreas de selección.
var combat
var plate:Control
var marks:={}
var hits:=[]
func setup(c,caption:Label):
	combat=c
	var player:PlayerVisual=c.player_visual
	plate=Control.new()
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	var row=player.get_node("VBox/StatusRow")
	for element in [caption,player.health_bar_ui,row]:
		element.reparent(plate,false)
		element.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		element.size=Vector2(236,32)
	caption.hide()
	player.health_bar_ui.hide()
	caption.position=Vector2.ZERO
	caption.add_theme_font_size_override("font_size",20)
	caption.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	caption.add_theme_constant_override("outline_size",5)
	caption.add_theme_color_override("font_outline_color",Color("0b0708"))
	player.health_bar_ui.position=Vector2(0,28)
	row.position=Vector2(0,62)
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	player.impact_received.connect(_impact)

func _impact(lost:int,blocked:int):
	if lost+blocked<=0:return
	var path:="acero"
	if combat.harvest or (combat.ring and combat.ring.has_method("siega")):path="espiga"
	elif combat.dancer:path="sangre"
	elif combat.captain:
		# La X está en el atlas. Aquí solo añadimos chispas y el arco de bloqueo.
		if combat.captain.clip.begins_with("cross"):
			hits.append([0.0,combat.captain.centro_reverencia(),"reverencia",blocked>0,lost+blocked])
			return
		path="oro"
	elif combat.witness or combat.interpreter:path="umbral"
	elif combat.ring and combat.ring.has_method("penitente"):path="umbral" if combat.ring.llora else "acero"
	elif combat.ring and combat.ring.pack:path="tinta"
	elif combat.ring and not combat.ring.has_method("hilvan") and not combat.ring.has_method("glass_play") and combat.enemy.current_intention_index%3==2:path="rayo"
	var clea=combat.player_visual.clea
	hits.append([0.0,clea.to_global(clea.follow)+Vector2(97 if blocked else 28,-93 if path=="tinta" else -175),path,blocked>0,lost+blocked])

const Pulso=preload("res://scripts/ui/ritual/pulso.gd")
var reloj_barra:=0.
var defensas:={}
var cambios:={}
var vidas:={}
var impactos:={}
func _process(dt:float):
	reloj_barra+=dt
	var clea=combat.player_visual.clea
	var foot:Vector2=clea.to_global(clea.follow)
	var left:=clampf(foot.x,198,1310)
	var right:=1840.0
	# El retrato clásico ya contiene su propia vida y sus estados.
	if not RunState.bestiario.is_empty() and is_instance_valid(combat.enemy) and combat.enemy.visible:
		marks.clear()
	elif combat.ring and (combat.ring.pack or combat.ring.has_method("golpe_gemelo")):
		var ordered:=[]
		for i in 3:
			if combat.ring.living(i): ordered.append(i)
		ordered.sort_custom(func(a,b):return _foot(a).x<_foot(b).x)
		for i in ordered:
			var anchor:=_foot(i)
			anchor.x=clampf(anchor.x,604+276*ordered.find(i),1780-276*(ordered.size()-1-ordered.find(i)))
			if ordered.find(i)>0:anchor.x=maxf(anchor.x,marks[ordered[ordered.find(i)-1]].x+276)
			_mark(i,anchor,dt)
			right=minf(right,marks[i].x)
	elif is_instance_valid(combat.enemy) and combat.enemy.current_health>0:
		_mark(0,_foot(0),dt)
		right=marks[0].x
	left=minf(left,right-295)
	var floor_y:=preload("res://scripts/ui/ritual/escenario.gd").floor_y(self)
	var dest:=Vector2(left-118,clampf(foot.y+7,floor_y-97,floor_y+8))
	plate.position=dest if plate.position==Vector2.ZERO else plate.position.lerp(dest,1-exp(-dt*23))
	for event in hits: event[0]+=dt
	while hits.size() and hits[0][0]>.51:hits.pop_front()
	_enemy_statuses()
	queue_redraw()

const STATUS_ICON=preload("res://scenes/ui/components/status_icon.tscn")
const BOSS_TINTS:={"mirror_broken":UITokens.CAT_DEBUFF,"coda":Color("ff8874"),"fury":Color("ff6a4d"),"mirror":Color("efcf86"),"charged":Color("f7d46b"),
	"taunt":Color("9fd9a0"),"late_reap":Color("ec9b35"),"desperate":Color("ff6a4d"),"phase_two":Color("c9a2ff"),
	"voices":Color("e4d3ff"),"core":Color("99dedb")}
## Estados propios de cada jefe. Un valor de -1 dibuja el icono sin número.
func _boss_states(model)->Array:
	var states:=[]
	if combat.dancer and combat.dancer.coda:states.append(["coda",-1])
	if combat.captain:
		var k=combat.captain
		if k.anger:states.append(["fury",-1])
		if k.mirror():states.append(["mirror",-1])
		elif k.phase == 3 and k.broken:states.append(["mirror_broken",-1])
		if k.charged:states.append(["charged",-1])
		if k.streak>0:states.append(["taunt",k.streak])
	if combat.harvest and not combat.harvest.pack:
		if model.current_intention_index>=4:states.append(["late_reap",-1])
		if model.enemy_data.max_health==74 and model.current_health<=37:states.append(["desperate",-1])
	if combat.coro52:
		var coro=combat.coro52
		if coro.dark:states.append(["phase_two",-1])
		states.append(["voices",7-coro.captures])
		if coro.porcentaje56()!=100:states.append(["core",coro.porcentaje56()])
	return states
var status_rows:={}
## Iconos de estado de cada enemigo bajo su barra, como los de Clea.
func _enemy_statuses():
	for i in status_rows.keys():
		if not marks.has(i):
			status_rows[i].queue_free()
			status_rows.erase(i)
	for i in marks:
		var model=combat.ring.members[i] if combat.ring else combat.enemy
		var alive:bool=is_instance_valid(model) and model.current_health>0
		if not status_rows.has(i):
			var row:=HBoxContainer.new()
			row.add_theme_constant_override("separation",4)
			row.alignment=BoxContainer.ALIGNMENT_CENTER
			row.size=Vector2(236,52)
			add_child(row)
			status_rows[i]=row
		var row:HBoxContainer=status_rows[i]
		row.visible=alive
		if not alive:continue
		row.position=marks[i]-Vector2(118,-62)
		# Si la fila invadiría la mano (la Congregación pisa más abajo), va a la derecha de la barra.
		if row.position.y+row.size.y>get_viewport_rect().size.y*.7:
			row.alignment=BoxContainer.ALIGNMENT_BEGIN
			row.position=Vector2(minf(marks[i].x+122,get_viewport_rect().size.x-row.size.x),marks[i].y+16)
		else:row.alignment=BoxContainer.ALIGNMENT_CENTER
		var states:=[]
		for entry in [["strength",model.strength],["vulnerable",model.vulnerable_turns],["weak",model.weak_turns],["stun",model.stun_turns]]:
			if entry[1]>0:states.append(entry)
		if i==0:states.append_array(_boss_states(model))
		var key:=str(states)
		if row.get_meta("key","")==key:continue
		row.set_meta("key",key)
		for child in row.get_children():child.queue_free()
		for entry in states:
			var icon=STATUS_ICON.instantiate()
			row.add_child(icon)
			icon.setup(entry[0],"",entry[1],BOSS_TINTS.get(entry[0],Color.WHITE))
			icon.tooltip_requested.connect(func(t,v,p):combat._on_status_tooltip_requested(t,v,p,icon))
			icon.tooltip_dismissed.connect(func():combat._on_tooltip_dismissed(icon))

func _mark(i:int,point:Vector2,dt:float):
	point.x=clampf(point.x,610,1780)
	var floor_y:=preload("res://scripts/ui/ritual/escenario.gd").floor_y(self)
	point.y=clampf(point.y+7,floor_y-116,floor_y+16)
	marks[i]=marks.get(i,point).lerp(point,1-exp(-dt*24))

func _foot(i:int)->Vector2:
	if combat.coro52:return Vector2(combat.coro52.axis(),combat.coro52.ground()+14)
	if combat.witness:return combat.witness.origin()+Vector2(299,556)
	var actor=combat.ring if combat.ring else (combat.captain if combat.captain else combat.dancer)
	if actor:
		if actor.has_meta("track"+str(i)):return actor.get_meta("track"+str(i))
		return actor.feet(i) if combat.ring else actor.feet()
	return Vector2(1490,652)

var trailing:={}
var bezel:=RitualDesign.reading_panel(Color("dbb274"),0)
var guard_panel:=RitualDesign.reading_panel(CombatPalette.BLOCK,0)

func _meter(id:int,p:Vector2,title:String,hp:int,limit:int,shield:int):
	var font:=RitualDesign.heading_font()
	var gold:=Color("c5995e")
	var ratio:=clampf(float(hp)/maxi(1,limit),0,1)
	trailing[id]=maxf(ratio,move_toward(trailing.get(id,ratio),ratio,get_process_delta_time()*.55))
	draw_string_outline(font,p+Vector2(0,20),title,HORIZONTAL_ALIGNMENT_CENTER,236,20,5,Color("100b0b"))
	draw_string(font,p+Vector2(0,20),title,HORIZONTAL_ALIGNMENT_CENTER,236,20,Color("ffe6b9"))
	var rect:=Rect2(p+Vector2(6,27),Vector2(224,29))
	draw_style_box(bezel,rect)
	var part:=rect.grow(-3)
	part.size.x*=trailing[id]
	draw_rect(part,Color("f4b96f91"))
	part.size.x=218*ratio
	draw_rect(part,Color("8e2233db"))
	if vidas.get(id,hp)!=hp:impactos[id]=reloj_barra
	vidas[id]=hp
	var impacto:=maxf(0.,1.-(reloj_barra-float(impactos.get(id,-2.)))*2.6)
	Pulso.caudal(self,part,reloj_barra,Color("fd7259"),impacto)
	draw_line(rect.position+Vector2(7,0),rect.end-Vector2(7,29),Color(gold,.75),1.,true)
	for dx in [6,230]:
		var a:=p+Vector2(dx,41)
		preload("res://scripts/ui/ritual/astro41.gd").star(self,a,6.,gold)
	font=ThemeDB.fallback_font
	var label:="%d / %d"%[hp,limit]
	draw_string_outline(font,p+Vector2(0,49),label,HORIZONTAL_ALIGNMENT_CENTER,236,20,2,Color("190b0c"))
	draw_string(font,p+Vector2(0,49),label,HORIZONTAL_ALIGNMENT_CENTER,236,20,Color("fff2d7"))
	if defensas.get(id,0)!=shield:cambios[id]=reloj_barra
	defensas[id]=shield
	var destello:=maxf(0.,1.-(reloj_barra-float(cambios.get(id,-2.)))*2.4)
	var a:=p+Vector2(183,41)
	if shield>0:
		draw_style_box(guard_panel,Rect2(a-Vector2(14,15),Vector2(57,30)))
		Pulso.caudal(self,Rect2(a-Vector2(12,13),Vector2(53,26)),reloj_barra,Color("80cdff"),destello)
		Pulso.pintar(self,a,18,"escudo",reloj_barra,destello)
		draw_string(font,a+Vector2(12,7),str(shield),0,-1,15 if shield>99 else 18,Color("ddf7ff"))
	elif destello>0:
		for j in 6:
			var v:=Vector2.from_angle(j*TAU/6.)
			var q:=a+v*(1.-destello)*27.
			draw_line(q,q+v*5.,Color(CombatPalette.BLOCK,destello),2.,true)

func _draw():
	_meter(-1,plate.position,"Clea",combat.player_current_health,combat.player_max_health,combat.player_block)
	for i in marks:
		var model=combat.ring.members[i] if combat.ring else combat.enemy
		if not is_instance_valid(model) or model.current_health<=0: continue
		var pos:Vector2=marks[i]-Vector2(118,0)
		var maxhp:int=model.enemy_data.max_health
		var fill:float=float(model.current_health)/maxhp
		var tag:String="Ojo abisal" if combat.witness else model.enemy_data.enemy_name
		if combat.ring and combat.ring.has_method("golpe_gemelo") and i==0:tag="El Filo"
		if combat.coro52:tag+="  ·  II" if combat.coro52.dark else "  ·  I"
		if combat.captain and combat.captain.anger:tag+=" · Furia"
		if combat.dancer and combat.dancer.coda:tag+=" · Coda"
		_meter(i,pos,tag,model.current_health,maxhp,model.block)
	for e in hits:_sparks(e)

func _sparks(event:Array):
	var u:float=event[0]/.51
	var origin:Vector2=event[1]
	var kind:String=event[2]
	var pigment:Color={"reverencia":Color("f7bc51"),"oro":Color("f7bc51"),"acero":Color("e5b69c"),"tinta":Color("26182a"),"sangre":Color("d11138"),"umbral":Color("a473e0"),"rayo":Color("b680ea"),"espiga":Color("ec9b35")}[kind]
	var strength:=smoothstep(0,.08,u)*(1-smoothstep(.28,.99,u))
	var size:=clampf(.7+event[4]*.035,.8,1.42)
	for i in 37:
		var d:=Vector2.from_angle(i*2.4+0.42)
		var fly:=d*size*(32+i%9*22)
		var end:=origin+fly*(1-pow(1-u,3))+Vector2(0,128*u*u)
		var shade:=Color("ffda88") if i%5==0 else pigment
		if event[3] and i%2==0:shade=Color("73c9e4")
		var w:=d.orthogonal()*(1.2+i%3)
		draw_line(end,end-d*(7+i%6*4)*(1-u),Color(shade,strength),w.length(),true)
	if event[3]:
		for i in 3:draw_arc(origin-Vector2(66,0),58+u*(18+i*26),-1.22,1.22,24,Color(.47,.78,.95,strength*(.75-i*.2)),2,true)
	if kind=="rayo" and u<.58:
		var path:=PackedVector2Array([origin])
		for i in range(1,19):path.append(origin+Vector2(i*29+sin(i*15.4)*23,-i*13+cos(i*24)*32))
		for w in [17,8,3]:draw_polyline(path,Color(pigment,strength*2/w),w,true)
	if kind in ["sangre","oro","tinta","espiga"]:
		for j in (3 if kind=="tinta" else 2):
			var path:=PackedVector2Array()
			for i in 19:
				var k:=i/18.0-.5+u*.46
				path.append(origin+Vector2(k*258,k*190*(-1 if j==1 and kind!="tinta" else 1)+57*k*k+j*24))
			draw_polyline(path,Color(pigment,strength),4,true)
