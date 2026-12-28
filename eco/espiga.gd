extends "res://scripts/combat/anillo.gd"

var dark:=0.
var bank:={}
var pool:Array[AudioStreamPlayer]=[]
var fallen:=false
var waves:=[]
var reverse:=false
var fired:=[-10.,-10.]
var cue_start:=0.
var last_move:=""
var rito=load("res://eco/rito_hali.gd").new()
var stage_from:=0.
var stage_to:=0.
var stage_now:=0.
var elapsed_pose:=0.
var span:=.0

func pose(target:float, duration_s:float):
	if target==0. and stage_now>=6.:
		stage_now=5.-stage_now
		rito.delayed=stage_now
	stage_from=stage_now
	stage_to=target
	elapsed_pose=0.
	span=duration_s
	await get_tree().create_timer(span,false).timeout
	stage_now=target

func extract():
	rito.choose()
	cue("brota",-15)
	await pose(.74,.39)
	await pose(1.16,.19)
	await pose(2.,.37)
	await pose(2.,.12)

func setup(combat, _restored:bool):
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
	bg.texture=preload("res://art/trigo/campo.png")
	var field:=ShaderMaterial.new()
	field.shader=preload("res://scripts/combat/trigo.gdshader")
	field.set_shader_parameter("night",bg.texture)
	bg.material=field
	Stage.air(battle,"segador",bg,null)
	var ears=preload("res://scripts/combat/mies.gd").new()
	ears.farm=self
	bg.add_child(ears)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for key in ["leve","grave","brota","herida","recoge","fin","succion","arrastre","quiebre","mordida"]:
		bank[key]=load("res://eco/"+key+".wav")
	for i in 9:
		var p:=AudioStreamPlayer.new()
		p.bus=AudioManager.mix162.route("impacto")
		add_child(p)
		pool.append(p)
	cue("recoge",-16)

func cue(key:String,db:float=-4.,pitch:float=1.):
	for p in pool:
		if not p.playing:
			p.stream=bank[key]
			p.volume_db=db
			p.pitch_scale=pitch
			p.play()
			return

# La criba ocupa el espacio sobre los hombros. El aviso se lee a su derecha.
func panel(i:int=0)->Rect2:
	var rect:=super.panel(i)
	rect.position+=Vector2(231.,41.)
	return rect

func pick(at:Vector2)->Node:
	if living(0) and (panel(0).has_point(at) or Rect2(feet()-Vector2(192,544),Vector2(389,562)).has_point(at)):return members[0]
	return null

var grain:=1

func encounter_save()->Dictionary:
	return {"grain":grain,"hali":rito.load_id}

func encounter_load(state:Dictionary):
	grain=clampi(int(state.get("grain",1)),0,3)
	rito.load_id=clampi(int(state.get("hali",-1)),-1,2)

func intent(model:EnemyVisual)->Dictionary:
	var move:Dictionary=model.active_intention().duplicate()
	if grain==3:move["sweep"]=8
	return move

func _process(dt:float):
	clock+=dt
	age+=dt
	elapsed_pose+=dt
	if span>0.:
		stage_now=lerpf(stage_from,stage_to,smoothstep(0.,span,elapsed_pose))
	var hurt_amount:=sin(clampf(age/.24,0.,1.)*PI) if clip=="dolor" else 0.
	rito.tick(dt,clock,stage_now,hurt_amount,last_move,clock-cue_start,fired,clip=="segar_eco")
	if living(0):
		var action:String=intent(members[0]).name
		if last_move!=action:
			cue_start=clock
			last_move=action
	while not waves.is_empty() and clock-waves[0].start>1.1:waves.pop_front()
	queue_redraw()

func act(model:EnemyVisual,move:Dictionary,mult:float):
	if model.stun_turns>0:
		await battle._execute_enemy_action(model,move,mult)
		return
	age=0
	if grain==3:
		grain=0
		reverse=true
		clip="segar_eco"
		await extract()
		await battle._execute_enemy_action(model,{"name":"Siega pendiente","value":move.sweep,"type":"ATTACK"},mult)
		if battle.player_current_health<=0 or not living(0):return
	if move.type=="BLOCK":
		clip="recoge"
		cue("recoge",-13)
		cue("quiebre",-12.,.81)
		await pose(-2. if stage_now==0. else 7.,.43)
		await battle._execute_enemy_action(model,move,mult)
		await pose(-1. if stage_now<0. else 6.,.18)
		await pose(0.,.48)
	else:
		clip="segar_eco"
		reverse=move.name=="Siega inversa"
		await extract()
		await battle._execute_enemy_action(model,move,mult)
		if living(0):
			await pose(0.,.56)
	clip=""

	if not living(0) and not fallen:await hurt(model,true)

func siega(i:int,_damage:int):
	var strong:bool=(i==0)==reverse
	if i==0:
		var mass:float=rito.MASS[rito.load_id]
		cue("succion" if rito.load_id==0 else "arrastre",-5.,1.08-.17*mass)
		await pose(3.,.34+.14*mass)
		await pose(3.,.26 if strong else .22)
		await pose(3.45,.16+.12*mass)
		await pose(4.,.205+.055*mass)
	else:
		await pose(5.75,.28 if strong else .095)
	cue("grave" if strong else "leve",-8. if i==1 else -5.)
	if i==1:
		cue("mordida" if strong else "quiebre",-6.)
	fired[int(strong)]=clock

	var clea=battle.player_visual.clea
	rito.target=clea.to_global(clea.follow)+Vector2(78,-179)-feet()
	rito.cut(i==1,strong)
	waves.append({"delay":.20 if i==1 else rito.flight,"origin":rito.ear_pos[int(strong)] if i==1 else rito.tip,"start":clock,"heavy":strong,"echo":i==1})
	await pose(5. if i==0 else 7.,rito.flight if i==0 else .20)

func hurt(model:EnemyVisual,strong:bool):
	if fallen:return
	age=0
	heavy=strong
	if model.current_health<=0:
		fallen=true
		clip="fin"
		cue("fin")
		stage_now=6.
		await pose(8.,.49)
		await pose(8.,.76)
	else:
		clip="dolor"
		cue("herida",-7)
		await pose(0.,.32 if strong else .24)

		clip=""

func stem(root:Vector2,h:float,bend:float,u:float,phase:float)->Vector2:
	return root+Vector2(h*(bend*u*u+.048*u*sin(phase-3.5*u)),-h*u*(1.-.42*bend*bend*u*u))

func wheat(root:Vector2,h:float,bend:float,phase:float,light:float,opacity:float,large:bool):
	if h<8 or opacity<.02:return
	var ink:=Color("ae7740").lerp(Color("fff0b0"),light)
	ink.a=opacity
	var line:=PackedVector2Array()
	for j in 15:line.append(stem(root,h,bend,j/14.,phase))
	draw_polyline(line,Color("3c1d16",opacity*.84),4,true)
	draw_polyline(line,ink,1.55,true)
	var tip:=line[14]
	var axis:Vector2=(tip-line[12]).normalized()
	var count:=14 if large else 10
	var k:=minf(1.,h/89.)
	for j in count:
		var side:=1 if j%2==0 else -1
		var p:=tip-axis*(count-j)*3.7*k
		var d:=axis.rotated(side*(.48-.018*j+.09*sin(phase+j*.32)))
		var q:=p+d*k*(14. if large else 11.)
		var shoulder:=p.lerp(q,.46)
		var side_vec:=d.orthogonal()*k*(4. if large else 3.)
		draw_colored_polygon([p,shoulder+side_vec,q,shoulder-side_vec],Color("693316",opacity))
		draw_line(p,shoulder+side_vec,Color("f6bd6a",opacity*.84),1.,true)
		draw_line(p,q,ink,4.*k,true)
		draw_line(p.lerp(q,.27),q,Color("fff1ad",opacity*.83),1.2*k,true)
		draw_line(q,q+d.rotated(-.21*side)*k*(21+9*sin(j)),ink,.86,true)
	if light<.03:return
	for i in 13:
		var u:=fposmod(phase*.21+i*.618,1.)
		var p:=tip+Vector2(16*sin(phase+i*5+u*4)-37*u*u,-92*u)
		draw_line(p,p+Vector2(3*cos(i+phase),6),Color("ffdf85",opacity*light*sin(u*PI)),2,true)

func strike(w:Dictionary):
	var elapsed:float=clock-w.start
	var wide:bool=w.heavy
	var start:Vector2=feet()+w.origin
	var clea=battle.player_visual.clea
	var end:Vector2=clea.to_global(clea.follow)+Vector2(78,-179)
	if not w.echo:elapsed-=w.delay-.20
	var opacity:=1.-smoothstep(.19,.66,elapsed)
	var color:=Color("cfaa67" if wide else "d8cdb2",opacity)
	var arc:float=-164.
	for layer in (3 if w.echo else 0):
		var path:=PackedVector2Array()
		for j in 27:
			var u:=clampf(elapsed/.20-j*.022-layer*.036,0.,1.)
			var p:=start.lerp(end,u)+Vector2(0,(arc+layer*13)*sin(u*PI))
			path.append(p)
			if j%4==0 and u>0 and u<1:
				draw_line(p,p+Vector2(11,8*sin(j+layer)),color,2,true)
		if path[0]!=path[-1]:
			if layer==0:draw_polyline(path,Color("151313",.94*opacity),12 if wide else 8,true)
			draw_polyline(path,color,3. if layer==0 else 1.,true)
	if elapsed<.18:return
	var v:=clampf((elapsed-.18)/.56,0.,1.)
	for j in 24:
		var ray:=Vector2.from_angle(j*2.4)
		var p:=end+ray*sqrt(v)*(42+j%7*17)+Vector2(0,110*v*v)
		draw_line(p,p+ray*float(6+j%6),color,2.2,true)
	for j in 5:
		wheat(Vector2(end.x+32*j-78,feet().y),(109+19*(j%3))*sin(PI*v),.25*sin(j*15.)-.35*v,clock*7+j,.72,opacity,wide)

func _draw():
	var foot:=feet()
	var fade:=1.-smoothstep(.49,1.23,age) if fallen else 1.
	if fade>0:rito.draw(self,foot,fade)
	if fallen:
		for j in 74:
			var u:=clampf(age-j*.007,0.,1.)
			var p:=foot+Vector2(115*sin(j*4.21)-u*u*310,-20-(j%13)*12-u*185)
			draw_line(p,p+Vector2(8,-3),Color(GOLD,sin(u*PI)),2.3,true)
	for w in waves:strike(w)
