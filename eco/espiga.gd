extends "res://scripts/combat/anillo.gd"

var atlas:Texture2D
var dark:=0.
var bank:={}
var pool:Array[AudioStreamPlayer]=[]
var fallen:=false
var waves:=[]
var reverse:=false
var poses:Texture2D
var sequence:=[]
var seconds:=0.
var progress:=0.
var fired:=[-10.,-10.]
var action_start:=-5.
var cue_start:=0.
var last_move:=""
var mouth:=Vector2.ZERO

# Encuadres independientes, pivote de apoyo y nacimiento de las aristas en el labio.
const FRAMES=[
[38,5,276,324,188,320,109,66],[330,6,578,324,487,320,400,70],
[634,4,880,324,769,319,705,61],[930,0,1187,324,1074,320,1004,55],
[40,326,299,651,161,641,136,366],[325,326,596,651,448,641,425,366],
[601,324,887,651,835,641,707,374],[888,326,1213,651,1157,642,1007,392],
[3,662,315,970,274,960,127,716],[319,662,600,970,567,960,404,715],
[606,664,887,970,805,960,691,726],[922,664,1179,970,1085,960,989,729],
[31,988,286,1270,193,1260,95,1061],[327,1000,587,1270,489,1260,390,1095],
[621,1020,905,1270,795,1260,694,1131],[930,1020,1214,1270,1103,1260,994,1151]]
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
	atlas=load("res://eco/eco.png")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	poses=load("res://eco/gestos.png")
	for key in ["leve","grave","brota","herida","recoge","fin"]:
		bank[key]=load("res://eco/"+key+".wav")
	for i in 9:
		var p:=AudioStreamPlayer.new()
		p.bus=AudioManager.mix162.route("impacto")
		add_child(p)
		pool.append(p)
	cue("recoge",-9)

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

var grain:=1

func encounter_save()->Dictionary:
	return {"grain":grain}

func encounter_load(state:Dictionary):
	grain=clampi(int(state.get("grain",1)),0,3)

func intent(model:EnemyVisual)->Dictionary:
	var move:Dictionary=model.active_intention().duplicate()
	if grain==3:move["sweep"]=8
	return move

func _process(dt:float):
	clock+=dt
	age+=dt
	progress=minf(progress+dt,seconds)
	if living(0):
		var action:String=intent(members[0]).name
		if last_move!=action:
			cue_start=clock
			last_move=action
	while not waves.is_empty() and clock-waves[0].start>.76:waves.pop_front()
	queue_redraw()

# Tiempos absolutos dentro de cada gesto. Los impactos conservan su propio reloj.
func gesture(keys:Array,span:float):
	sequence=keys
	progress=0
	seconds=span
	await get_tree().create_timer(span,false).timeout

func act(model:EnemyVisual,move:Dictionary,mult:float):
	if model.stun_turns>0:
		await battle._execute_enemy_action(model,move,mult)
		return
	age=0
	if grain==3:
		grain=0
		reverse=true
		await battle._execute_enemy_action(model,{"name":"Siega pendiente","value":move.sweep,"type":"ATTACK"},mult)
		if battle.player_current_health<=0 or not living(0):return
	if move.type=="BLOCK":
		clip="recoge"
		cue("recoge")
		await gesture([0,11,12,13,14,15,15],.42)
		await battle._execute_enemy_action(model,move,mult)
		await gesture([15,14,13,12,11,0],.34)
	else:
		clip="segar_eco"
		reverse=move.name=="Siega inversa"
		cue("brota",-7)
		await gesture([0,1,2,3],.23)
		await battle._execute_enemy_action(model,move,mult)
		if living(0):
			await gesture([12,12,11,11,0,0],.35)
	clip=""
	sequence=[]
	if not living(0) and not fallen:await hurt(model,true)

func siega(i:int,damage:int):
	var strong:bool=(i==0)==reverse
	if i==0:
		await gesture([3,4,4,5,5,3,6] if strong else [3,6],.28 if strong else .095)
	else:
		await gesture([9,10,11,12,13,13] if strong else [9,10,12],.28 if strong else .095)
	cue("grave" if strong else "leve")
	fired[int(strong)]=clock
	action_start=clock
	waves.append({"start":clock,"heavy":strong,"echo":i==1})
	await gesture([6,7,7,8,9] if i==0 else [13,14,14,13,12],.20)

func hurt(model:EnemyVisual,strong:bool):
	if fallen:return
	age=0
	heavy=strong
	if model.current_health<=0:
		fallen=true
		clip="fin"
		cue("fin")
		await gesture([0,1,2,1,11,12,13,14,15],.49)
		await gesture([15],.76)
	else:
		clip="dolor"
		cue("herida",-7)
		await gesture([0,1,2,1,0] if strong else [0,1,0],.245 if strong else .095)
		sequence=[]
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

func signs(foot:Vector2,fade:float):
	var t:=fmod(clock-cue_start,2.65)
	var inv:=last_move=="Siega inversa"
	var telling:=last_move=="Primer surco" or inv
	for i in 2:
		var lag:=0. if (i==1)==inv else .78
		var u:=clampf((t-lag)/.72,0.,1.)
		var pulse:=sin(u*PI) if telling and clip!="segar_eco" else 0.
		var a:float=clock-fired[i]
		var flash:=1.-smoothstep(0.,.55,a)
		var bend:float=(1. if i else -1.)*(.085+.06*sin(clock*2.6+i)+pulse*.32)-.23*flash
		var h:float=(158 if i else 111)*(1.-.28*flash)
		var emerge:=smoothstep(0.,.35,clock-cue_start) if cue_start>.1 else 1.
		h*=lerpf(.38,1.,emerge) if telling else lerpf(1.,.38,emerge)
		var base:=foot+Vector2(-226+83*i,-6)
		stubble(base,i,fade,maxf(pulse,flash),emerge if telling else 0.)
		wheat(base,h,bend,clock*4.5+i*2,maxf(pulse,flash),fade,i==1)

func strike(w:Dictionary):
	var elapsed:float=clock-w.start
	var wide:bool=w.heavy
	var start:=feet()+Vector2(-226+83*int(wide),-78) if w.echo else feet()+Vector2(-369,-303)
	var clea=battle.player_visual.clea
	var end:Vector2=clea.to_global(clea.follow)+Vector2(78,-179)
	var opacity:=1.-smoothstep(.19,.66,elapsed)
	var color:=Color("ffbd51" if wide else "fff2c5",opacity)
	var arc:float=-164. if w.echo else (-87. if wide else 58.)
	for layer in 3:
		var path:=PackedVector2Array()
		for j in 27:
			var u:=clampf(elapsed/.20-j*.022-layer*.036,0.,1.)
			var p:=start.lerp(end,u)+Vector2(0,(arc+layer*13)*sin(u*PI))
			path.append(p)
			if j%4==0 and u>0 and u<1:
				draw_line(p,p+Vector2(11,8*sin(j+layer)),color,2,true)
		if path[0]!=path[-1]:
			if layer==0:draw_polyline(path,Color("5f301d",.69*opacity),8 if wide else 5,true)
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
	if not poses:return
	var foot:=feet()
	var fade:=1.-smoothstep(.49,1.23,age) if fallen else 1.
	if fade>0:
		shadow(foot,fade)
		ground_echo(foot,fade)
		var idx:=0
		if not sequence.is_empty():
			idx=sequence[mini(sequence.size()-1,int(sequence.size()*progress/seconds))]
		var a:Array=FRAMES[idx]
		var origin:=Vector2(a[4],a[5])
		var size_px:=Vector2(a[2]-a[0],a[3]-a[1])
		var src:=Rect2(Vector2(a[0],a[1]),size_px)
		var sway:=.012*sin(clock*2.5)
		if clip=="dolor":sway+=.074*sin(age*PI/(.245 if heavy else .095))
		if clip=="segar_eco":sway-=.03*sin(clampf((clock-action_start)/.35,0.,1.)*PI)
		var pivot:=foot
		var k:=1.318
		draw_set_transform(pivot,sway,Vector2.ONE*k)
		draw_texture_rect_region(poses,Rect2(src.position-origin,size_px),src,Color(1,1,1,fade))
		draw_set_transform(Vector2.ZERO)
		mouth=pivot+(Vector2(a[6],a[7])-origin).rotated(sway)*k
		var charge:=.5+.5*sin(clock*3.8)
		for j in 3:
			var curve:=PackedVector2Array()
			for n in 15:
				var t:=n/14.
				curve.append(mouth+Vector2(-t*(84+j*10),t*(12+j*17)+t*t*(sin(clock*4.-t*3.+j)*14.-charge*24.)))
			draw_polyline(curve,Color("f9bd55",fade*(.23+charge*.31)),1.08,true)
			var tip:Vector2=curve[14]
			for m in 5:
				var seed_at:Vector2=curve[13-m]
				var axis:Vector2=(tip-seed_at).normalized().rotated(.38 if m%2 else -.38)
				draw_line(seed_at,seed_at+axis*7,Color("ebbd72",fade*(.44+.36*charge)),2.4,true)
			var grain:=curve[int(fposmod(clock*1.24+j*.33,1.)*14)]
			draw_line(grain,grain+Vector2(-6,1),Color("ffe399",fade),2.2,true)
		signs(foot,fade)
	if fallen:
		for j in 74:
			var u:=clampf(age-j*.007,0.,1.)
			var p:=foot+Vector2(115*sin(j*4.21)-u*u*310,-20-(j%13)*12-u*185)
			draw_line(p,p+Vector2(8,-3),Color(GOLD,sin(u*PI)),2.3,true)
	for w in waves:strike(w)
func ground_echo(foot:Vector2,fade:float):
	# La sombra empieza a buscar el grano antes de que caiga el cuerpo.
	var pull:=maxf(0.,1.-absf(clock-action_start-.12)*2.65)
	var breath:=.5+.5*sin(clock*1.75)
	var angle:float=.18+breath*.05+pull*.09
	var at:=foot+Vector2(20,0)
	var frame:=14 if clip=="segar_eco" and pull>.25 else 15
	var a:Array=FRAMES[frame]
	var area:=Rect2(a[0],a[1],a[2]-a[0],a[3]-a[1])
	var rect:=Rect2(area.position-Vector2(a[4],a[5]),area.size)
	for layer in [2,1,0]:
		var h:float=.67+.06*breath+.22*pull
		draw_set_transform(at+Vector2(-layer*5,0),-angle,Vector2(1.38+.14*pull,h))
		draw_texture_rect_region(poses,rect,area,Color(.036,.012,.054,(.55 if layer==0 else .19)*fade))
	draw_set_transform(Vector2.ZERO)
	for j in 11:
		var line:=PackedVector2Array()
		var length:float=148+77*sin(j*9.3)+pull*113
		for i in 18:
			var t:=i/17.
			line.append(at+Vector2(-length*t,-9+j*.87+sin(t*8-clock*2+j)*6*t-19*t*t))
		draw_polyline(line,Color(.046,.016,.05,.53*fade),3.6,true)
		if j%3==0:
			var p:=line[int(fposmod(-clock*.64+j*.22,1.)*17)]
			draw_line(p,p+Vector2(7,0),Color(GOLD,fade*(.27+.49*pull)),1.25,true)

# El centro alto conserva la lectura de ambos impactos. Las dos orillas
# comparten ráfagas, pero los tallos cortos ceden más tarde que las puntas.
func stubble(base:Vector2,group:int,fade:float,pulse:float,growth:float) -> void:
	if fade < .02:return
	var wave:=clock*2.1-base.x*.013
	var gust:=.55*sin(wave)+.3*sin(wave*1.77+.7)+.15*sin(wave*.41)
	for layer in 2:
		var roots:=PackedVector2Array()
		var straw:=PackedVector2Array()
		var ears:=PackedVector2Array()
		var edges:=PackedVector2Array()
		var count:=16 if layer==0 else 11
		for j in count:
			var seed_angle:=j*2.39996+group*1.1+layer*2.65
			var u:=(j+.5)/count*2.-1.
			var root:=base+Vector2(u*64.+8.*sin(seed_angle),layer*6.-5.+sin(seed_angle*5.)*7.-absf(u)*6.)
			var height:float=(40.+19.*cos(seed_angle*.93)+26.*(1.-absf(u)))*(1.-layer*.29)
			height*=.78+.26*growth+.16*pulse
			var wind:=gust+.24*sin(wave-u*1.9+seed_angle*.35)
			var bend:=u*.41-.22+.23*wind+.12*sin(seed_angle)+pulse*(.28 if group else -.28)
			var prev:=root
			for step in range(1,6):
				var k:=step*.2
				var pt:=root+Vector2(height*bend*k*k,-height*k*(1.-.16*bend*bend*k))
				if step<=2:
					roots.append(prev)
					roots.append(pt)
				else:
					straw.append(prev)
					straw.append(pt)
				if step==2 or step==3:
					var side:=1. if (j+step)%2 else -1.
					var blade:=pt+Vector2(side*height*.23,-height*.24)
					straw.append(pt)
					straw.append(blade)
					edges.append(blade)
					edges.append(blade+Vector2(height*(side*.18+.13*wind),height*(.06+.13*sin(seed_angle))))
				prev=pt
			var axis:=Vector2(1.65*bend,-1).normalized()
			var across:=axis.orthogonal()
			var scale_unit:=clampf(height*.017,.5,1.)
			for k in 7:
				var side:=1. if k%2 else -1.
				var p:=prev+axis*(k-4)*2.6*scale_unit
				var tip:=p+(axis*6.7+across*side*(4.-k*.28))*scale_unit
				ears.append(p)
				ears.append(tip)
				edges.append(tip)
				edges.append(tip+(axis*9.+across*side*1.8)*scale_unit)
		var opacity:=fade*(.56 if layer==0 else .77)
		var tin:Color=Color("854725" if layer==0 else "b37539").lerp(Color("ffe597"),pulse*.27)
		draw_multiline(roots,Color("804224",opacity*.57),1.55,true)
		draw_multiline(straw,Color("331b14",opacity*.92),3.0,true)
		draw_multiline(straw,Color(tin.darkened(.13),opacity),1.28,true)
		draw_multiline(ears,Color("4d2918",opacity),4.6,true)
		draw_multiline(ears,Color(tin,opacity),2.3,true)
		draw_multiline(edges,Color("ffd887",opacity*(.4+pulse*.27)),1.,true)
