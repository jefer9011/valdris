extends "res://scripts/combat/anillo.gd"
var atlas:Texture2D
var bank:={}
var pool:Array[AudioStreamPlayer]=[]
var fallen:=false
var derrumbe:=AudioStreamPlayer.new()
var veil:=Node2D.new()

# Probar ambos materiales bajo el velo con las mismas primitivas del
# invernadero y del vestido. No montar actores ni avanzar su animación.
static func anticipar_cristal(combat:Node) -> void:
	var fondo := TextureRect.new()
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.size = Vector2(3,3)
	fondo.texture = load("res://glass/vacio.png")
	var jardin := ShaderMaterial.new()
	jardin.shader = load("res://glass/invernadero.gdshader")
	jardin.set_shader_parameter("spirits",load("res://glass/luto.png"))
	fondo.material = jardin
	combat.add_child(fondo)
	var vestido := Node2D.new()
	var cristal := ShaderMaterial.new()
	cristal.shader = load("res://glass/cristal.gdshader")
	cristal.set_shader_parameter("workshop",fondo.texture)
	vestido.material = cristal
	vestido.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fondo.add_child(vestido)
	var poses:Texture2D = load("res://glass/poses.png")
	vestido.draw.connect(func():
		var tri := PackedVector2Array([Vector2.ZERO, Vector2(3,0), Vector2(0,3)])
		vestido.draw_polygon(tri, PackedColorArray([Color.WHITE]), tri, poses)
		vestido.draw_line(Vector2.ZERO,Vector2(2,2),Color.WHITE,1.,true))
	RenderingServer.frame_post_draw.connect(fondo.queue_free,CONNECT_ONE_SHOT)

func setup(combat,_restored:bool):
	battle=combat
	add_child(veil)
	veil.z_index=40
	veil.draw.connect(draw_shadow)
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
	bg.texture=texture("vacio")
	var garden=preload("res://glass/jardin.gd").new()
	garden.install(bg,self)
	atlas=texture("poses")
	build_rig(bg.texture)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for key in ["crack0","crack1","crack2","cut","dust","sweep","hurt","hum"]:
		bank[key]=_sample("res://glass/"+key+".wav")
	bank["breath"]=_sample("res://audio/escucha48/aliento.wav")
	bank["void"]=_sample("res://audio/capitan/void.wav")
	for i in 9:
		var p:=AudioStreamPlayer.new()
		p.bus=AudioManager.mix162.route("impacto")
		add_child(p)
		pool.append(p)
	# Reservada para que un último golpe con esquirlas no agote las voces.
	derrumbe.stream=preload("res://glass/derrumbe185.wav")
	derrumbe.volume_db=-3.0
	add_child(derrumbe)
	cue("hum",-9)

func _sample(path:String)->AudioStream:
	if ResourceLoader.exists(path):return load(path)
	return AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(path))

func cue(key:String,db:float=-4.,pitch:float=1.):
	for p in pool:
		if not p.playing:
			p.stream=bank[key]
			p.volume_db=db
			p.pitch_scale=pitch
			p.play()
			return

func pick(at:Vector2)->Node:
	if living(0) and (panel(0).has_point(at) or Rect2(feet()-Vector2(210,527),Vector2(439,544)).has_point(at)):return members[0]
	return null

func texture(key:String)->Texture2D:
	var path:="res://glass/"+key+".png"
	if ResourceLoader.exists(path):return load(path)
	var im=Image.load_from_file(path)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

const MAX_CRISTALES:=4
var cuts:=0
var pendiente:=false
var origenes:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var pose:=0
var lean:=0.
var travel:=Vector2.ZERO
var alpha:=1.
var projectile:=-1.
var suelta:=-2.
var dust:=false
var from:=Vector2.ZERO
var toward:=Vector2.ZERO
var burst:=[]
var warning:=-5.
var sweep:=-5.
var rng=RandomNumberGenerator.new()

var broken:=0
var pending_shadow:=false
var surge:=-1.
var origin_hit:=Vector2.ZERO
var near_point:=Vector2.ZERO
var fracture_times:=[-20.,-20.,-20.,-20.]

func shards()->int:return clampi(cuts,0,MAX_CRISTALES)

func panes()->int:
	if fallen:return 0
	return maxi(broken,shards())

func glass_play(data):
	if members[0].active_intention().name!="Ventana intacta" or data.card_type!=CardData.CardType.ATTACK:return
	# La carta sólo prepara la rotura. hurt llega al resolver su impacto.
	pendiente=data.damage>0

func fracturar():
	if not pendiente:return
	pendiente=false
	var prev:=shards()
	cuts=mini(MAX_CRISTALES,cuts+1)
	if shards()>prev:
		cue("crack"+str(mini(prev,2)),-3,1.12 if prev==3 else 1.)
		fracture_times[prev]=clock
		if prev==1:
			cue("breath",-9,1.16)
			cue("hum",-9,.73)
		elif prev==2:cue("sweep",-8,.72)
		warning=clock
		var cintura:=feet()+Vector2(0,-300+joints[6]+2.5*sin(clock*1.85))*SIZE_FACTOR+travel*.45
		var tam:=Vector2(1.+joints[6]*.0018,1.-joints[6]*.00295)
		var lampara:Vector2=LAMPS[1][prev]-Vector2(688,199)
		origenes[prev]=cintura+(lampara*tam*SIZE_FACTOR).rotated(glass_angle)
		spray(origenes[prev],13,150)
		queue_redraw()

var actions_taken:=0
func encounter_save()->Dictionary:
	return {"cuts":cuts, "broken":broken, "pending_shadow":pending_shadow, "actions":actions_taken}

func encounter_load(state:Dictionary)->void:
	pendiente=false
	fracture_times.fill(-20.)
	fired=0
	cuts=clampi(int(state.get("cuts",0)),0,MAX_CRISTALES)
	broken=clampi(int(state.get("broken",0)),0,MAX_CRISTALES)
	pending_shadow=bool(state.get("pending_shadow",false))
	actions_taken=int(state.get("actions",0))

func intent(m)->Dictionary:
	var key:Dictionary=m.active_intention().duplicate()
	match key.name:
		"Ventana intacta":
			key.type="ATTACK_MULTI" if shards()>0 else "WAIT"
			key.glass=true
			key.hits=shards()
		"Cristal molido":
			if broken>=1:key.value+=3
			if pending_shadow:key.sweep=5
		"Barrer":
			if broken>=2:key.value+=4
	if (actions_taken+1)%3==0 and not key.get("glass",false):key.sweep=5
	return key

func reading(m,key:Dictionary)->Dictionary:
	var block:bool=key.type=="BLOCK"
	var total:int=m.get_intent_value(key)
	var value:=str(total)
	var info:=""
	var sub:=""
	var preview:=false
	var wide:=false
	if key.get("glass",false):
		var card=battle._preview_card
		preview=is_instance_valid(card) and not card.is_leaving and card.card_data.card_type==CardData.CardType.ATTACK and card.card_data.damage>0 and shards()<MAX_CRISTALES and not battle._action_in_progress
		var n:=shards()+int(preview)
		var hit:int=m.get_intent_value({"type":"ATTACK","value":key.value})
		value="0" if n==0 else "%d × %d"%[hit,n]
		wide=n>0
		sub=("Al jugar · " if preview else "")+"Esquirlas %d/%d"%[n,MAX_CRISTALES]
		info="Cada golpe desprende una esquirla, hasta cuatro. Al cerrar la ventana, las lanza una por una."
		info+="\nSin esquirlas no ataca." if n==0 else "\nDaño total · %d"%[n*hit]
		info+="\n1 · Cristal molido gana 3 de daño.\n2 · Un Ausente golpea por 5 antes de Cristal. Barrer gana 4 de Bloqueo."
	elif block:
		info="Gana %d de Bloqueo."%total
		if broken>=2:sub="Barrer +4"
	else:
		info="Cristal molido inflige %d de daño."%total
		if key.has("sweep"):
			var extra:int=m.get_intent_value({"type":"ATTACK","value":key.sweep})
			wide=true
			sub="Ausente · Cristal"
			value="%d → %d"%[extra,total]
			info="Los Ausentes golpean primero por %d.\n%s\nDos golpes bloqueables · %d de daño en total."%[extra,info,extra+total]
		elif broken>0:sub="Cristal +3"
	if block and key.has("sweep"):
		var strike:int=m.get_intent_value({"type":"ATTACK","value":key.sweep})
		wide=true
		value="%d → %d Bloq."%[strike,total]
		sub="Ausente · Barrer"
		info="Cada tercera acción, Los Ausentes golpean primero por %d de daño bloqueable.\n%s"%[strike,info]
	return {"title":"La Portadora de Vidrio · "+key.name,"text":key.name,"detail":info,"value":value,"icon":"guard" if block and not key.has("sweep") else "sword","color":Color("ffe2a8" if preview else ("9ac5d8" if block and not key.has("sweep") else "ea8b7f")),"hidden":false,"rito":sub,"ancho":192 if wide else 108}

func hold(t:float):
	await get_tree().create_timer(t).timeout

# Joint angles in degrees: spine, head, front upper arm / elbow, far upper arm / elbow, dip.
const REST=[0.,0.,14.,7.,26.,-3.,0.]
const POSES=[
 REST,
 [66.,39.,123.,9.,108.,14.,5.],
 [-18.,-9.,85.,-11.,100.,-6.,11.],
 [-51.,-45.,-44.,90.,34.,14.,34.],
 [13.,-16.,6.,126.,25.,104.,10.],
 [-70.,-61.,-23.,95.,9.,38.,115.]]
const SIZE_FACTOR=1.075
var joints:Array=REST.duplicate()
var handed:=0
var follow_through:=0.
var acceleration:=0.
var glass_angle:=0.
var angular_speed:=0.
var ripple:=0.
var charging:=0.
var fired:=0
var hit_time:=-4.
var mesh_mat:=ShaderMaterial.new()
var parts:={}
var splinters:=[]
var emitter:=Vector2.ZERO
var fading:=0.
func panel(i:int=0)->Rect2:
	return Rect2(feet().x+79,107+Stage.margin(get_viewport_rect().size),230,44)

func piece(key:String,pivot:Vector2,coords:Array):
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	for i in range(0,coords.size(),2):
		var p:=Vector2(coords[i],coords[i+1])
		points.append(p-pivot)
		uvs.append(p/atlas.get_size())
	parts[key]=[points,uvs]

	if key=="fallen":return
	wreck[key]=[]
	var ids:=Geometry2D.triangulate_polygon(points)
	for i in range(0,ids.size(),3):
		split_pane(key,points[ids[i]],points[ids[i+1]],points[ids[i+2]],pivot,0)

var wreck:={}
var breaking:=-1.
func split_pane(k:String,a:Vector2,b:Vector2,c:Vector2,pivot:Vector2,depth:int):
	var ab:=a.distance_squared_to(b)
	var bc:=b.distance_squared_to(c)
	var ca:=c.distance_squared_to(a)
	var span:=maxf(ab,maxf(bc,ca))
	if depth<9 and span>(4900. if k=="skirt" else 1650.):
		if span==bc:
			var old:=a
			a=b;b=c;c=old
		elif span==ca:
			var old:=c
			c=b;b=a;a=old
		var p:=a.lerp(b,rng.randf_range(.36,.64))
		split_pane(k,a,p,c,pivot,depth+1)
		split_pane(k,p,b,c,pivot,depth+1)
		return
	var mid:=(a+b+c)/3.
	var uv:=PackedVector2Array()
	for v in [a,b,c]:uv.append((v+pivot)/atlas.get_size())
	wreck[k].append([mid,PackedVector2Array([a-mid,b-mid,c-mid]),uv,rng.randf(),rng.randf(),rng.randf()])
func scatter(k:String,at:Vector2,angle:float,sz:Vector2,shade:Color):
	var floor_at:=feet()
	for f in wreck[k]:
		var pos:Vector2=at+(f[0]*sz*SIZE_FACTOR).rotated(angle)
		var delta:=pos-floor_at-Vector2(15,-266)
		var t:=maxf(0.,breaking-delta.length()*.00052-f[3]*.055)
		var velocity:Vector2=delta.normalized()*(52.+f[4]*196.)+Vector2((f[3]-.5)*230,-175.-110.*f[5])
		pos+=velocity*t+Vector2.DOWN*1020.*t*t
		var land:float=floor_at.y-10.+f[5]*17.
		if pos.y>land:pos.y=land-minf(22.,(pos.y-land)*.15)*maxf(0.,1.-t)
		var fade:=1.-smoothstep(.52+f[4]*.32,1.12,t)
		if fade<=0.:continue
		var spin:float=t*(f[5]-.5)*19.
		var flip:=cos(spin*1.3)
		var scale2:=Vector2(maxf(.05,absf(flip)),1.)*sz*SIZE_FACTOR*(1.-smoothstep(.03,.93,t)*.77)
		draw_set_transform(pos,angle+spin,scale2)
		draw_polygon(f[1],PackedColorArray([shade*Color(1,1,1,fade)]),f[2],atlas)
		var shine:=fade*(.12+.73*pow(1.-absf(flip),3.))
		draw_line(f[1][0],f[1][1],Color(.81,.97,1.,shine),1.6,true)

func build_rig(workshop):
	mesh_mat.shader=load("res://glass/cristal.gdshader")
	mesh_mat.set_shader_parameter("workshop",workshop)
	material=mesh_mat
	piece("head",Vector2(209,139),[150,4,187,2,200,65,250,70,213,122,210,153,152,145,146,89])
	piece("body",Vector2(766,685),[696,619,731,584,782,661,800,676,735,706,742,667,717,642])
	piece("sleeve",Vector2(234,142),[210,150,211,128,224,112,247,115,262,141,244,165,222,172,207,158])
	piece("upper",Vector2(235,155),[226,147,249,150,226,223,213,234,207,225,222,173])
	piece("lower",Vector2(1125,152),[1135,146,1133,159,1091,154,1054,147,992,163,985,108,1044,136,1090,144])
	piece("boot",Vector2(693,452),[678,449,697,448,710,474,700,505,660,504,673,479])
	piece("skirt",Vector2(688,199),[644,201,685,185,718,200,804,228,955,434,838,502,761,458,736,452,690,444,670,460,617,497,549,444,548,305])
	piece("fallen",Vector2(1260,994),[995,719,1531,719,1531,1010,995,1010])

func paint(key:String,at:Vector2,angle:float,shade:Color=Color.WHITE,sz:Vector2=Vector2.ONE):
	if breaking>=0.:
		if sz.y>0.:scatter(key,at,angle,sz,shade)
		return
	var data:Array=parts[key]
	draw_set_transform(at,angle,sz*SIZE_FACTOR)
	draw_polygon(data[0],PackedColorArray([shade*Color(1,1,1,alpha)]),data[1],atlas)

func update_joint(v:float,k:int):joints[k]=v

func step(frame:int,offset:Vector2,angle:float,t:float):
	var previous:=pose
	pose=frame
	var tw=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self,"travel",offset,t)
	tw.tween_property(self,"lean",angle,t)
	var target:Array=POSES[frame].duplicate()
	if previous==1 and frame==2:angular_speed+=.54
	if frame==4:angular_speed-=.32
	if frame==3:angular_speed+=.25
	var start:=joints.duplicate()
	for k in joints.size():
		var lag:=float([.0,.105,.035,.125,.12,.21,.025][k])*t
		tw.tween_method(update_joint.bind(k),float(start[k]),float(target[k]),t-lag).set_delay(lag)
	if frame==5:tw.tween_property(self,"fading",1.,t*.32).set_delay(t*.68)
	await tw.finished

func _process(dt:float):
	clock+=dt
	var remaining:=minf(dt,.08)
	while remaining>0.:
		var h:=minf(remaining,.008)
		var equilibrium:=.022*sin(clock*1.85)+lean*.64+travel.x*.0013
		angular_speed+=((equilibrium-glass_angle)*121.-angular_speed*9.8)*h
		glass_angle+=angular_speed*h
		remaining-=h
		var target:=clampf(angular_speed*.36,-.22,.22)
		acceleration+=((target-follow_through)*169.-acceleration*11.)*h
		follow_through+=acceleration*h
	ripple=lerpf(ripple,angular_speed,minf(1.,dt*6.))
	mesh_mat.set_shader_parameter("seconds",clock)
	mesh_mat.set_shader_parameter("swing",glass_angle*2.6+ripple*.14)
	mesh_mat.set_shader_parameter("shock",maxf(0.,1.-(clock-warning)*4.))
	mesh_mat.set_shader_parameter("charge",charging)
	while burst.size()>0 and clock-burst[0][2]>1.:burst.pop_front()
	queue_redraw()
	veil.queue_redraw()

func arm(shoulder:Vector2,j:int,shade:Color)->Vector2:
	var upper:=deg_to_rad(joints[j]+3.*sin(clock*1.7+j))
	var lower:=upper+follow_through*(1. if j==2 else .45)+deg_to_rad(joints[j+1]+3.*cos(clock*1.7+j))
	if j==2:
		var t:=clock-suelta
		var pulso:=smoothstep(0.,.068,t)-smoothstep(.068,.244,t)
		upper-=.048*pulso
		lower+=.105*pulso
	var elbow:=shoulder+Vector2(0,87).rotated(upper)*SIZE_FACTOR
	paint("upper",shoulder+Vector2(0,12).rotated(upper)*SIZE_FACTOR,upper-.265,shade)
	paint("sleeve",shoulder,upper-.19,shade)
	paint("lower",elbow,lower-1.67,shade)
	return elbow+Vector2(0,119).rotated(lower)*SIZE_FACTOR

func draw_body(foot:Vector2):
	var waist:=foot+Vector2(0,-300+joints[6]+2.5*sin(clock*1.85))*SIZE_FACTOR+travel*.45
	var spine:=deg_to_rad(joints[0])+lean*.35+.022*sin(clock*1.85)
	var shoulder:=waist+Vector2(-40,-63).rotated(spine)*SIZE_FACTOR
	var neck:=waist+Vector2(-65,-69).rotated(spine)*SIZE_FACTOR
	var saved:=alpha
	alpha*=1.-fading
	paint("skirt",foot+Vector2(travel.x*.45,122.),-glass_angle*.36,Color(.41,.6,.68,.32),Vector2(1.,-.365))
	for i in 2:paint("boot",foot+Vector2(-42.+i*69,-47)*SIZE_FACTOR,0.)
	arm(shoulder+Vector2(-19,5),4,Color(.56,.54,.6))
	paint("body",waist,spine)
	paint("head",neck,deg_to_rad(joints[1])+lean*.25+.026*sin(clock*1.77))
	# The curved cage swings about the waist. Separate brass-edged hem leaves lag the main bell.
	var skirt_size:=Vector2(1.+joints[6]*.0018,1.-joints[6]*.00295)
	var trans:=Transform2D(glass_angle,skirt_size*SIZE_FACTOR,0.,waist)
	for i in (0 if breaking>=0. else 7):
		var base:=trans*Vector2(-86+40*i,179+abs(i-3)*6)
		var turn:=glass_angle+.06*(3-i)+sin(clock*2.3+i*.8)*.062+ripple*.27+follow_through*.6
		var d:=Vector2(0,94+10*sin(i*3.2)).rotated(turn)*SIZE_FACTOR*skirt_size.y
		var h:=Vector2(21,0).rotated(turn)
		draw_set_transform(Vector2.ZERO)
		draw_colored_polygon(PackedVector2Array([base-h,base+h,base+d]),Color(.11,.23,.25,alpha*.91))
		draw_line(base-h,base+d,Color(.87,.68,.35,alpha*.7),1.7,true)
		draw_line(base+d,base+h,Color(.63,.84,.93,alpha*.54),1.,true)
	paint("skirt",waist,glass_angle,Color.WHITE,skirt_size)
	for i in (0 if breaking>=0. else MAX_CRISTALES):
		var q:Vector2=LAMPS[1][i]-Vector2(688,199)
		if i<shards() or fallen:
			draw_rect(Rect2(q-Vector2(7,9),Vector2(14,18)),Color(.085,.105,.12,.97*alpha))
			var last:=q
			for j in 6:
				var next:=last+Vector2(sin(j*4.+i)*12,-15)
				draw_line(last,next,Color(.07,.12,.16,alpha),2.4,true)
				draw_line(last+Vector2.RIGHT,next+Vector2.RIGHT,Color(.87,.99,1.,alpha*.9),1.,true)
				last=next
		else:
			for j in 5:draw_circle(q,24-j*4,Color(1,.58,.11,alpha*(.055+.02*sin(clock*2+i))))
			draw_rect(Rect2(q-Vector2(4,6),Vector2(8,12)),Color(1,.79,.36,alpha))
			draw_line(q-Vector2(0,6),q+Vector2(0,6),Color("604433",alpha),1.6)
			draw_line(q-Vector2(4,0),q+Vector2(4,0),Color("604433",alpha),1.4)
	emitter=arm(shoulder,2,Color.WHITE)
	alpha=saved
	if fading>0.:paint("fallen",foot,0.,Color(1,1,1,fading))
	draw_set_transform(Vector2.ZERO)

func hurt(m:EnemyVisual,strong:bool):
	if fallen:return
	if m.current_health<=0:
		fallen=true
		cuts=0
		warning=clock
		cue("crack2",-4)
		await step(4,Vector2(14,0),.055,.19)
		derrumbe.bus=AudioManager.mix162.route("impacto")
		derrumbe.play()
		spray(feet()+Vector2(0,-260),55,285)
		create_tween().tween_property(self,"alpha",0.,.72)
		breaking=0.
		await create_tween().tween_property(self,"breaking",1.38,1.38).finished
		return
	fracturar()
	cue("hurt",-10)
	await step(4,Vector2(16 if strong else 6,0),.064 if strong else .032,.14)
	await step(4,Vector2(3,0),.011,.12)
	await step(0,Vector2.ZERO,0,.09)

func act(m:EnemyVisual,move:Dictionary,mult:float):
	actions_taken+=1
	if m.stun_turns==0:
		if move.has("sweep"):
			battle.log_event("Los Ausentes atraviesan el reflejo.","ENEMY")
			await battle._execute_enemy_action(m,{"type":"ATTACK","name":"Los Ausentes","value":move.sweep},mult)
			pending_shadow=false
			if battle.player_current_health<=0 or m.current_health<=0:return
			await hold(.13)
		if move.name=="Ventana intacta":
			broken=shards()
			pending_shadow=broken>=2
	if m.stun_turns>0:
		await battle._execute_enemy_action(m,move,mult)
	elif move.get("glass",false) and move.hits==0:
		await hold(.22)
	elif move.type=="BLOCK":
		cue("sweep")
		await step(0,Vector2(-8,0),-.09,.17)
		sweep=clock
		await step(3,Vector2(-31,0),-.03,.38)
		spray(feet()+Vector2(-202,-38),24,170)
		await battle._execute_enemy_action(m,move,mult)
		await step(3,Vector2(-4,0),.04,.21)
	else:
		dust=move.name=="Cristal molido"
		cue("dust" if dust else "hum",-6)
		await step(0,Vector2(9,0),.065,.18)
		charging=1.
		await step(1,Vector2(19,0),.069,.48 if dust else .27)
		await battle._execute_enemy_action(m,move,mult)
	pendiente=false
	cuts=0
	fired=0
	if living(0):
		await step(0,Vector2.ZERO,0,.32)

func cast_hit(i:int,key:Dictionary):
	if key.name=="Los Ausentes":
		await shadow_strike()
		return
	if i==0:
		await step(2,Vector2(-33,0),-.043,.235)
	elif key.get("glass",false) and preload("res://scripts/map/verde.gd").green():
		# La esquirla que sigue permanece en órbita hasta que se lea el impacto.
		await hold(.11)
	charging=0.
	var cristal:bool=key.get("glass",false)
	handed=i
	fired=i+1 if cristal else 0
	from=perch(i) if cristal else emitter
	toward=to_local(battle.player_visual.clea.to_global(battle.player_visual.clea.follow))+Vector2(55,-212+i*27)
	if cristal:suelta=clock
	if cristal:cue("crack"+str(mini(i,2)),-8,1.12 if i==3 else 1.)
	projectile=0.
	await create_tween().tween_property(self,"projectile",1.,.225 if cristal else .345).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished
	projectile=-1.
	cue("cut",-8 if cristal else -5)
	spray(toward,47 if dust else 24,347)

func spray(center:Vector2,count:int,speed:float):
	for j in count:
		burst.append([center,Vector2(rng.randf_range(-1,1),rng.randf_range(-1.35,.25))*speed,clock,rng.randf_range(.25,.77),rng.randf_range(.8,4.4)])

const LAMPS=[[Vector2(250,389),Vector2(285,374),Vector2(334,397)],[Vector2(693,390),Vector2(738,371),Vector2(784,391),Vector2(830,376)],[Vector2(1247,388),Vector2(1298,375),Vector2(1345,400)],[Vector2(264,891),Vector2(310,874),Vector2(359,900)],[Vector2(735,880),Vector2(784,865),Vector2(829,891)],[Vector2(1244,928),Vector2(1300,914),Vector2(1346,933)]]
func prism(point:Vector2,angle:float,r:float,fade:float):
	if fade<=.001:return
	var d:=Vector2.from_angle(angle)*r
	var w:=sin(angle*1.7+clock*7.+r)
	var h:=d.orthogonal()*(.08+.23*absf(w))
	var a:=point+d
	var b:=point-d*.81+h*.26
	var u:=point+h*.61-d*.37
	var v:=point-h
	draw_colored_polygon(PackedVector2Array([a,u,b,v]),Color(.07,.27,.34,fade*.84))
	draw_colored_polygon(PackedVector2Array([a,u,b]),Color(.57,.91,.94,fade*(.53+.4*w)))
	draw_line(u,a,Color(1,.87,.58,fade),1.6,true)
	draw_line(a,v,Color(.76,1.,1.,fade*.92),1.25,true)
	draw_line(v,b,Color(.31,.74,.9,fade),1.,true)
	if w>.63 and r>10.:glint(u,(w-.63)*r,fade)

func glint(p:Vector2,r:float,f:float):
	for d in [Vector2(1,.21),Vector2(-.29,1.39)]:
		draw_line(p-d*r,p+d*r,Color(.89,.98,1.,f*.85),1.25,true)
	draw_circle(p,2.,Color(1,.96,.81,f))

func perch(i:int)->Vector2:
	# Cuatro alturas sobre el lado libre del vestido. El vaivén no cruza las puntas.
	var fase:=clock*2.15+i*2.1
	return feet()+Vector2(-254.-58.*sin(PI*i/3.)+12.*sin(fase*.71),-393.+i*91.+12.*cos(fase))

func trajectory(t:float,i:int)->Vector2:
	var bend:float=([-84.,78.,-135.,99.][handed]+sin(i*4.46)*float(115 if dust else 55))
	return from.lerp(toward,t)+Vector2(0.,4.*t*(1.-t)*bend)

func project():
	for i in range(fired,shards()):
		var u:=smoothstep(0.,.41,clock-float(fracture_times[i]))
		var q:Vector2=origenes[i].lerp(perch(i),u)
		q.y-=96.*sin(PI*u)
		var angulo:=PI*(1.-u)-.25+.26*sin(clock*2.+i)
		var r:=16.+20.*u
		var eje:=Vector2.from_angle(angulo)
		draw_line(q-eje*r*.84,q+eje*r,Color(.025,.08,.12,.64),10.,true)
		prism(q,angulo,r,1.)
		if u<1.:glint(q,22.*(1.-u),1.)
		else:glint(q-eje*r*.4,3.+2.*sin(clock*3.+i),.72)
	if projectile<0.:return
	for j in (14 if dust else 5):
		var t:=clampf(projectile*(1.+j*.019)-j*.019,0.,1.)
		var p:=trajectory(t,j)
		var dir:=(trajectory(t+.006,j)-p).angle()
		var span:=.28 if not j else .14
		var last:=p
		for k in range(1,10):
			var next:=trajectory(maxf(0.,t-span*k/9.),j)
			var col:=Color("ffd596") if j%3==1 else Color("8ee7fa")
			col.a=(1.-k/10.)*(.83 if j==0 else .46)
			draw_line(last,next,col,(3. if not j else 1.5)*(1.-k/11.),true)
			last=next
		prism(p,dir+(.03 if j==0 else .52*sin(t*11.+j)),(52. if dust else 39.) if j==0 else 9.+7*sin(j*.78),.98)
		if not j:glint(p,12.+sin(t*PI)*9.,.87)

func _draw():
	if not is_instance_valid(battle):return
	var foot:=feet()
	shadow(foot,alpha)
	for i in 44:
		var t:=fposmod(clock*.085+i*.373,1.)
		var p:=Vector2(foot.x*(.3+.7*fmod(i*.735,1.))+sin(t*4.+i)*38,foot.y-t*531)
		draw_circle(p,1.+sin(i*.8)*.5,Color(1,.78,.49,.4*sin(t*PI)))
	# Broken streaks of reflected glass in the wet joints of the paving.
	for i in 26:
		var y:=i*3.6
		var center:=foot+Vector2(39.+travel.x*.54-260*glass_angle+sin(y+clock*2.)*7,y+2)
		var half:=Vector2(96.-y*.75+sin(i*7.)*17.,0)
		var tint:=Color(.42,.82,.87,alpha*(1.-i/26.)*.14*(1.+.37*sin(clock*2.+i)))
		draw_line(center-half,center+half,tint,2.6,true)
		for j in range(shards(),MAX_CRISTALES):
			var q:=center+Vector2(-54.+41*j+sin(y*.8+j)*6.,0)
			draw_line(q,q+Vector2.RIGHT*(4.+4*sin(y+j)),Color(1,.65,.21,tint.a*2.),2.,true)
	draw_body(foot)
	project()
	if clock-sweep<.7:
		var t:=(clock-sweep)/.7
		for i in 16:prism(foot+Vector2(-305+344*t,-16-sin(t*PI)*(30+i*6)),t*4+i,9.,sin(t*PI))
	for b in burst:
		var t:float=clock-b[2]
		if t<b[3]:
			var p:Vector2=b[0]+b[1]*t+Vector2(0,620*t*t)
			if p.y>foot.y:p.y=foot.y-(p.y-foot.y)*.23
			prism(p,t*9+b[4],b[4]*2.7,1.-t/b[3])

func shadow_strike():
	var clea=battle.player_visual.clea
	origin_hit=to_local(clea.to_global(clea.follow))
	near_point=origin_hit+Vector2(42,-204)
	cue("void",-7,1.23)
	surge=0.
	await create_tween().tween_property(self,"surge",.68,.53).finished
	cue("crack2",-6,.78)
	cue("cut",-5,.68)
	spray(near_point,27,234)
	create_tween().tween_property(self,"surge",1.,.33).finished.connect(func():surge=-1.)

func draw_shadow():
	if surge<0.:return
	var u:=surge
	var fade:=1.-smoothstep(.69,1.,u)
	var rise:=smoothstep(.31,.68,u)
	var p:=origin_hit+Vector2(85,0)
	var ink:=Color(.024,.018,.047,.95*fade)
	var gold:=Color(.98,.72,.34,.84*fade)
	var lake:=feet()+Vector2(-145,7)
	var source:=to_local(get_viewport_rect().size*Vector2(.679,.265))
	for j in 5:
		var point:=source
		for k in range(1,24):
			var frac:=k/23.*smoothstep(0.,.16,u)
			var next:=source.lerp(lake,frac)+Vector2(sin(frac*7.+j*.5+u*4.)*29.,0.)*sin(PI*frac)
			veil.draw_line(point,next,Color(.045,.013,.07,fade*.67),4.5,true)
			if j==4:veil.draw_line(point,next,gold,1.2,true)
			point=next
		if j==2:veil.draw_circle(point,3.,gold)
	for j in 7:
		var s:=smoothstep(.11+.01*j,.32+.01*j,u)
		var trail:=PackedVector2Array()
		for k in 32:
			var h:=s*k/31.
			trail.append(lake.lerp(p,h)+Vector2(0,(5+j*1.8)*sin(h*8.+j*.48+u*4.)+sin(h*61.+j)*2.))
		if s>.01:
			veil.draw_polyline(trail,ink,7.*fade+.1,true)
			if j%3==0:veil.draw_polyline(trail,gold,1.2,true)
	if rise<=0.:return
	for j in 9:
		var q:=p+Vector2(j*7-31,0)
		var head:=near_point+Vector2(74,-35).rotated((j-4)*.35)*(1.-rise)
		var tip:=head+Vector2((j-4)*12.,(j-4)*7+sin(j*12.)*19.)
		var b:=q+Vector2(173+j*7,-113.+sin(j)*40.)
		var c:=head+Vector2(155+j*8,-140.+j*20)
		var prev:=q
		for k in range(1,24):
			var f:=k/23.*rise
			var next:=q.bezier_interpolate(b,c,tip,f)
			var w:=maxf(1.,(17.-15.*f)*fade)
			veil.draw_line(prev,next,ink,w,true)
			if j%2==0:veil.draw_line(prev,next,gold,.9,true)
			if k==19:
				veil.draw_circle(next,2.,gold)
				veil.draw_line(next-Vector2(1,5),next+Vector2(1,5),gold,1.1,true)
			if k%6==0:
				var mote:=next+Vector2.from_angle(3.82*j+k+u*4.)*(9.+19.*sin(k+j))
				veil.draw_circle(mote,1.5,gold)
			prev=next
