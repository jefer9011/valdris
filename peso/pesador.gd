extends "res://scripts/combat/anillo.gd"

# A sentence is locked only after the last played card.
const TITLES=["Tributo impago","Tres dentelladas","Coraza de luto","Último suspiro"]
const BASE=[17,5,11,8]
const NAMES=["Silencio","Ataque","Bloqueo","Ofrenda"]
const SAMPLES=["anillo/presa0","anillo/salto1","anillo/herida2","escucha/bell10","anillo/acero02","v162/pesado1","v162/eco11","escucha/bell21","v162/impacto0","v162/grave1","anillo/presa1","anillo/presa2","escucha/bell30","anillo/acero21","v162/grave0","v162/luz0","v162/perfecto10"]
var seal:=0
var previous:=-1
var beam:=0.
var rate:=0.
var swing:=0.
var inertia:=0.
var trailing:=0.
var trail_speed:=0.
var settling:=0.
var bow:=0.
var recoil:=0.
var reach:=0.
var end:=0.
var strike:=-1.
var hit_kind:=0
var beast:Texture2D
var bones:=ArrayMesh.new()
var sounds:=[]
var echoes:=[]
var sheet := preload("res://peso/veredicto.gd").new()
var scene_mat:=ShaderMaterial.new()
var foil:=Color("e9bf72")
var umber:=Color("422817")

func setup(combat,_restored:bool):
	battle=combat
	# También al reanudar una partida creada con el nombre anterior.
	battle.encounter_names.assign([battle.enemy.enemy_data.enemy_name])
	members[0]=battle.enemy
	battle.enemy.hide()
	battle.enemy.detection_area.collision_layer=0
	battle.targeting_line.zones=pick
	detail=Label.new()
	add_child(detail)
	detail.hide()
	battle.combat_ui.ritual_layout.reflow()
	var bg:=TextureRect.new()
	battle.combat_ui.ritual_layout.backdrop.add_child(bg)
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bg.texture=load("res://peso/perrera.png")
	scene_mat.shader=preload("res://peso/sala.gdshader")
	bg.material=scene_mat
	var watchers=preload("res://peso/jaulas.gd").new()
	watchers.actor=self
	bg.add_child(watchers)
	beast=load("res://peso/galgo.png")
	rig()
	setup_board()
	add_child(sheet)
	sheet.z_index=39
	sheet.atlas = load("res://art/anillo/tinta_0.png")
	for path in SAMPLES:sounds.append(load("res://audio/"+path+".wav"))
	for i in 9:
		var p:=AudioStreamPlayer.new()
		add_child(p)
		p.bus=AudioManager.mix162.route("impacto")
		echoes.append(p)
	note(9,-9,.77)
	note(3,-12,.68)

func note(i,db,pitch):
	for p in echoes:
		if p.playing:continue
		p.stream=sounds[i]
		p.volume_db=db
		p.pitch_scale=pitch
		p.play()
		break

func pick(at:Vector2)->Node:
	if living(0) and Rect2(feet()-Vector2(370,450),Vector2(714,458)).has_point(at):return members[0]
	return null

func panel(_i:int=0)->Rect2:
	return Rect2(feet().x+153,102+Stage.margin(get_viewport_rect().size),225,55)

const CONDEMNATION_DAMAGE := 5
const LIMIT := 34
const MARK_AT := 50
var previous_closures: Array[int]=[]
var mark:=0
var rounds:=-1
var offering:=false
enum Sentence { WATCH, WARNING, SPENT }
var phase:=Sentence.WATCH
var attacks:=0
var guards:=0
var reward_due:=false
var chains_broken := false
var fracture:=-10.
var strokes:=0

func classify(data):
	if data.card_type==CardData.CardType.ATTACK:return 1
	if data.block>0 or data.id in ["bv_hilo","bv_bronce","bv_cilicio"]:return 2
	return 3

func judgment():
	var high:=0
	var chosen:=1
	for k in previous_closures:
		var count:=previous_closures.count(k)
		if count>=high:
			high=count
			chosen=k
	return chosen

func balanced():
	return attacks>0 and attacks==guards

func encounter_save() -> Dictionary:
	return {
		"seal": seal, "previous": previous, "closures": previous_closures.duplicate(),
		"mark": mark, "rounds": rounds, "offering": offering, "phase": phase,
		"attacks": attacks, "guards": guards, "reward_due": reward_due,
		"chains_broken": chains_broken,
	}

func encounter_load(state: Dictionary) -> void:
	if state.is_empty(): return
	seal = clampi(state.get("seal", 0), 0, 3)
	previous = clampi(state.get("previous", -1), -1, 3)
	previous_closures.assign(state.get("closures", []))
	mark = clampi(state.get("mark", 0), 0, 3)
	rounds = state.get("rounds", -1)
	offering = state.get("offering", false)
	phase = clampi(state.get("phase", Sentence.WATCH), Sentence.WATCH, Sentence.SPENT) as Sentence
	attacks = state.get("attacks", 0)
	guards = state.get("guards", 0)
	reward_due = state.get("reward_due", false)
	# Tras una carga las cadenas ya están rotas. No se repite el estallido.
	chains_broken = state.get("chains_broken", reward_due)
	fracture = -10.0
	beam = _beam_target()
	rate = 0.0
	update_board()
	battle.enemy._update_intention_ui()

func _beam_target() -> float:
	if phase == Sentence.WARNING:
		return clampf((attacks - guards) * .148, -.32, .32)
	return [0., .231, -.231, 0.][seal] + .058 * bow + .017 * sin(clock * 1.43)

func glass_play(data):
	seal=classify(data)
	if seal==1:attacks+=1
	if seal==2:guards+=1
	note(4,-17,1.1+.13*seal)
	note(3,-15,[1.,.71,.94,1.41][seal])
	if phase==Sentence.WARNING and balanced() and seal!=3:note(15,-10,1.12)

func intent(m:EnemyVisual)->Dictionary:
	var repeated:=previous==seal and seal!=0
	var counter:=seal in [1,2] and previous==3-seal
	var marked:=rounds>0 and seal==mark
	var v:int=BASE[seal]*(3 if seal==1 else 1)
	if repeated:
		v+=3 if seal==1 else 4
		if m.current_health<=42:v+=3
	if counter:v-=3
	if marked:v+=6
	var n:=3 if seal==1 else 1
	return {"type":"ATTACK_MULTI" if n==3 else "ATTACK","name":TITLES[seal],"value":int(v/n),"hits":n,"seal":seal,"repeated":repeated,"counter":counter,"marked":marked,"bite":offering and seal==3,"due":phase==Sentence.WARNING,"avoid":balanced()}

func reading(m,key):
	var v:int=m.get_intent_value(key)
	var value:="%d×3"%v if key.hits==3 else str(v)
	var lines:=PackedStringArray(["El cierre decide el golpe. Ataque 5×3 · Bloqueo 11 y Coraza +8 · Ofrenda 8 · Pasar sin jugar 17."])
	if previous>0:lines.append("Anterior · "+NAMES[previous])
	lines.append("Alternar Ataque y Bloqueo resta 3. Repetir suma 4 o 1 por dentellada, y otros 3 con 42 PV o menos.")
	if rounds>0:lines.append("Marca · "+NAMES[mark]+" suma 6 al cerrar. Turnos restantes · "+str(rounds))
	elif rounds<0:lines.append("A 50 PV marca el cierre más frecuente por dos turnos.")
	lines.append("Cada segunda Ofrenda añade 4. Acumuladas · "+str(int(offering)))
	if key.bite:value+=" +"+str(m.get_intent_value({"type":"ATTACK","value":4}))
	if key.due:
		if not key.avoid:value+=" +%d×2"%m.get_intent_value({"type":"ATTACK","value":CONDEMNATION_DAMAGE})
		lines.append("Iguala Ataques y Bloqueos (mínimo uno de cada) para evitar dos mordidas y aplicar Vulnerable durante un turno. Las Ofrendas no cuentan.")
	elif phase==Sentence.WATCH:lines.append("A 34 PV anuncia La condena.")
	var sub= NAMES[seal]
	if key.counter:sub+=" · −3"
	if key.repeated:sub+=" · Repite"
	if key.marked:sub+=" · +6"
	if seal==2:sub+=" · Coraza"
	return {"hidden":false,"title":"Juez de Lutos · "+key.name,"text":key.name,"detail":"\n".join(lines),"value":value,"icon":"sword","color":Color("ed9679"),"rito":sub,"ancho":238 if value.length()>6 else 165}

func bite(m,mult,amount:int,index:int):
	if battle.player_current_health<=0 or m.current_health<=0:return
	strokes=index
	await battle._execute_enemy_action(m,{"type":"ATTACK","name":"Hambre de los cautivos" if amount==4 else "La condena","value":amount,"hound":true},mult)

func act(m:EnemyVisual,move:Dictionary,mult:float):
	hit_kind=move.seal
	if rounds<0 and hit_kind>0:previous_closures.append(hit_kind)
	# El veredicto se anuncia antes del contacto. Cada cierre tiene su propio gesto.
	note([9, 0, 4, 7][hit_kind], -11, [.71, .78, .63, .88][hit_kind])
	var windup := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	windup.tween_property(self, "bow", [1.14, .84, -.53, 1.22][hit_kind], .29)
	windup.tween_property(self, "reach", [-.10, -.16, -.11, .12][hit_kind], .29)
	await windup.finished
	await battle._execute_enemy_action(m,move,mult)
	if move.bite:await bite(m,mult,4,0)
	if move.due:
		phase=Sentence.SPENT
		if move.avoid and battle.player_current_health>0 and m.current_health>0:
			reward_due=true
			chains_broken = true
			fracture=clock
			note(13,-6,.85)
			note(15,-8,.86)
			battle.log_event("Equilibrio · Condena anulada. Vulnerable durante el próximo turno.","INFO")
			await create_tween().tween_property(self,"bow",1.38,.26).finished
		else:
			await bite(m,mult,CONDEMNATION_DAMAGE,1)
			await bite(m,mult,CONDEMNATION_DAMAGE,2)
	if hit_kind==2 and m.current_health>0:
		note(4,-7,.65)
		await battle._execute_enemy_action(m,{"type":"BLOCK","name":"Coraza de luto","value":8},mult)
	if rounds>0:rounds-=1
	if rounds<0 and 0 < m.current_health and m.current_health<=MARK_AT and battle.player_current_health>0:
		mark=judgment()
		rounds=2
		note(12,-8,.73)
		battle.log_event("El juicio · "+NAMES[mark]+" suma 6 durante dos cierres.","ENEMY")
	if phase==Sentence.WATCH and 0 < m.current_health and m.current_health<=LIMIT and battle.player_current_health>0:
		phase=Sentence.WARNING
		note(10,-7,.82)
		note(14,-10,.72)
		battle.log_event("La condena · Equilibra Ataque y Bloqueo en este turno.","ENEMY")
	if hit_kind==3:offering=not offering
	previous=hit_kind
	attacks=0
	guards=0
	seal=0
	var recover:=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	recover.tween_property(self,"bow",0.,.42)
	recover.tween_property(self,"reach",0.,.36)
	await recover.finished

func after_advance(m):
	if reward_due:
		reward_due=false
		m.apply_vulnerable(1)
		note(16,-11,.97)

func cast_hit(i:int, action:Dictionary) -> void:
	var clea = battle.player_visual.clea
	var hound: bool = action.get("hound", false)
	var style := 4 if hound else hit_kind
	var step := strokes if hound else i
	# El siguiente impacto nace con la cabeza ya recogida.
	if i > 0 or hound:
		var reset := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		reset.tween_property(self, "reach", .15 if hound else .22, .14)
		reset.tween_property(self, "bow", -.42 if hound else .63 - .27*i, .14)
		await reset.finished
	var guarded:bool = battle.player_block > 0
	var destination := to_local(clea.to_global(clea.follow)) + Vector2(101 if guarded else 35, -207)
	if style == 1: destination.y += [-42, 23, -7][i]
	if hound: destination.y += [8, 32, -28][step]
	var duration:float = [.32, [.20,.17,.23][i], .31, .37, .34][style]
	var origin := feet()+Vector2(-340,-136)
	if hound:
		origin = Vector2(get_viewport_rect().size.x * [.48,.385,.525][step], feet().y-104.)
		note(10+step%2, -9, .92+.11*step)
	else:
		note([4,1,13,6][style], -12, [.58, .94 + .13*i, .79, .70][style])
	sheet.begin(style, step, origin, destination, guarded)
	var motion := create_tween().set_parallel()
	motion.tween_method(sheet.advance, 0., 1., duration)
	motion.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	motion.tween_property(self, "reach", [.48,[.82,.71,1.][i],.70,.42,.25][style], duration)
	motion.tween_property(self, "bow", [-.34,[-.43,.27,-.64][i],1.05,-1.02,-.86][style], duration)
	await motion.finished
	# El controlador aplica el daño al regresar de esta función, sin otra espera.
	strike = clock
	rate += [-1.3, .78 if step%2 else -.78, 1.35, -.68, .52][style]
	sheet.contact()
	note([5,8,13,15,8][style], -7 if not guarded else -10, [.73,.91+i*.13,.69,.74,1.18][style])
	if style != 1 or i == 2:
		note([9,6,5,7,0][style], -14, [.91,.82,.80,1.24,.91+.09*step][style])

func hurt(m:EnemyVisual,strong:bool):
	note(2,-8,.8)
	await create_tween().tween_property(self,"recoil",1. if strong else .65,.09).finished
	if m.current_health<=0:
		note(7,-4,.44)
		note(9,-6,.65)
		await create_tween().tween_property(self,"end",1.,1.1).finished
	else:
		await create_tween().set_trans(Tween.TRANS_SINE).tween_property(self,"recoil",0.,.24).finished

func _process(dt:float):
	clock+=dt
	update_board()
	var remain:=minf(dt,.08)
	while remain>0.:
		var h:=minf(remain,.008)
		var goal := _beam_target()
		if clock-fracture<.75:goal=0.
		settling=lerpf(settling,reach,1.-exp(-h*9.))
		rate+=((goal-beam)*123.-rate*16.)*h
		beam+=rate*h
		inertia+=((-swing-.37*reach+.24*recoil)*58.-inertia*5.-rate*2.)*h
		trail_speed+=((-trailing-.29*reach+.21*recoil)*46.-trail_speed*4.7+rate*1.7)*h
		trailing+=trail_speed*h
		swing+=inertia*h
		remain-=h
	scene_mat.set_shader_parameter("lean",beam)
	scene_mat.set_shader_parameter("time",clock)
	queue_redraw()

# Triangulated skin with separate weights at the neck, shoulders, paws and tail.
func rig():
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	var vertices:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for y in 33:
		for x in 49:
			var u:=Vector2(x/48.,y/32.)
			vertices.append(Vector3(u.x*720.-360.,u.y*480.-473.,0))
			uv.append(u)
			if x*y>0:
				var i:=y*49+x
				indices.append_array([i-50,i-49,i,i-50,i,i-1])
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=indices
	bones.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var skin:=MeshInstance2D.new()
	skin.mesh=bones
	skin.texture=beast
	skin.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://peso/piel.gdshader")
	skin.material=mat
	add_child(skin)
	skin.z_index=1
	add_child(crown)
	crown.z_index=2
	crown.draw.connect(balance)
	skin_node=skin

var skin_node:MeshInstance2D
var crown:=Node2D.new()
func _draw():
	if not skin_node:return
	var f:=feet()
	var breath:=sin(clock*1.8)*4.+sin(clock*.87)*1.4
	var shoulder:=Vector2(28*recoil-88*reach,breath+bow*28.-recoil*13.+settling*14.+end*107.)
	# El peso pasa a la cruz. La balanza acompaña el hombro, las patas quedan plantadas.
	var t:=clock-strike
	var choque:=sin(PI*smoothstep(0.,.155,t))
	var ceder:=sin(PI*smoothstep(.105,.385,t))
	shoulder+=Vector2(-11.*choque+6.*ceder,9.*choque-3.*ceder)
	skin_node.position=f
	skin_node.material.set_shader_parameter("shoulder",shoulder)
	skin_node.material.set_shader_parameter("motion",Vector4(clock,bow,reach,recoil))
	skin_node.material.set_shader_parameter("loss",end)
	crown.position=f+Vector2(-72,-449)+shoulder
	crown.queue_redraw()
	Stage.shadow(self,f,327.,1.-end)
	for i in 40:
		var u:=fposmod(i*.618+clock*.054,1.)
		var point:=Vector2(80+fmod(251.*i,554.)+sin(clock+i)*12.,625.-u*488.)
		draw_circle(point,1.3,Color(.88,.84,.7,.38*sin(u*PI)))
	if end>0.:
		for i in 120:
			var p:=f+Vector2(sin(i*8.)*291.+end*98.*cos(i),-58.-fmod(i*59.,262.)-end*end*(111.+i))
			draw_circle(p,2.+i%4,Color(foil if i%5==0 else Color.BLACK,sin(end*PI)))

func balance():
	crown.modulate.a=1.-end
	var broken:=smoothstep(.0,.42,clock-fracture) if chains_broken else 0.
	var arm:=Vector2(151,0).rotated(beam+.8*end)
	crown.draw_line(-arm,arm,umber,7,true)
	crown.draw_line(-arm,arm,foil,2,true)
	crown.draw_circle(Vector2.ZERO,11.,umber)
	crown.draw_arc(Vector2.ZERO,10.,0.,TAU,20,foil,2.,true)
	crown.draw_circle(Vector2.ZERO,5.,foil)
	if rounds>0 or phase==Sentence.WARNING:
		var hue=Color("df9364") if phase==Sentence.WARNING and not balanced() else Color("ffdc85")
		for i in 18:
			var u=fposmod(i*.618+clock*.25,1.)
			var pos=arm*(u*2.-1.)+Vector2(0.,sin(clock*3+i)*8.)
			crown.draw_circle(pos,2.,Color(hue,sin(u*PI)))
	if chains_broken and clock - fracture < 1.2:
		var t=clampf((clock-fracture)/1.2,0.,1.)
		for i in 48:
			var p=Vector2((1 if i%2 else -1)*148.+t*sin(i*9.)*92.,42.+t*t*143.-t*(i%8)*22.)
			crown.draw_line(p,p+Vector2(2,6),Color(foil,1.-t),2.,true)
	for side in [-1,1]:
		var pivot:Vector2=arm*side
		var dish:=pivot+Vector2(0,78).rotated((swing if side==1 else trailing)+.021*sin(clock*2.+side))
		dish.y+=broken*18.
		for edge in [-1,1]:
			var tip:=dish+Vector2(edge*36.,0)
			crown.draw_line(pivot,tip,Color("311d12"),2.9,true)
			for link in 12:
				if broken>0. and absf(link-6)<broken*2.5:continue
				crown.draw_line(pivot.lerp(tip,link/12.),pivot.lerp(tip,(link+.74)/12.),Color("d1a567"),1.65,true)
		crown.draw_circle(pivot,5,umber)
		crown.draw_line(pivot*.12+Vector2(0,6),pivot*.75,Color("bb8b4b"),2.6,true)
		crown.draw_arc(pivot,5.,0,TAU,16,foil,1.6,true)
		var bowl:=PackedVector2Array()
		for j in 19:bowl.append(dish-Vector2(0,27)+Vector2.from_angle(.64+j*1.86/18.)*45.)
		crown.draw_colored_polygon(bowl,Color("38251c"))
		crown.draw_arc(dish-Vector2(0,27),42.,1.04,2.24,20,Color("966633"),4.,true)
		crown.draw_arc(dish-Vector2(0,27),45.,.64,2.50,24,umber,5,true)
		crown.draw_arc(dish-Vector2(0,27),45.,.64,2.50,24,foil,2,true)
		crown.draw_line(dish-Vector2(37,0),dish+Vector2(37,0),foil,3,true)
		if (phase==Sentence.WARNING and balanced()) or seal==3 or side*beam>.05:
			var c:=Color("f7784c") if seal==1 else Color("9acbde") if seal==2 else foil
			for k in 10:crown.draw_circle(dish,31-k*2.8,Color(c,.06))
			crown.draw_circle(dish,6,c)

var heading:Label
var line:Label
var footer:Label
var seal_board:=Node2D.new()
var sigils:=[]
var focused_mark:=false

func setup_board():
	add_child(seal_board)
	seal_board.z_index=7
	seal_board.draw.connect(draw_board)
	heading=RitualDesign.label("",25,foil,true)
	line=RitualDesign.label("",21,Color("f4e7cf"))
	footer=RitualDesign.label("",18,Color("d5b98a"))
	for l in [heading,line,footer]:
		l.mouse_filter=Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.position=Vector2(-310,[-3,30,60][seal_board.get_child_count()])
		l.size=Vector2(620,30)
		l.add_theme_constant_override("outline_size",4)
		seal_board.add_child(l)


func update_board():
	# Mantener libre la franja de atajos del mando incluso al cambiar de dispositivo.
	var view := get_viewport_rect().size
	seal_board.position = Vector2(view.x * .425, 134.0 + Stage.margin(view))
	seal_board.visible=end==0. and is_instance_valid(battle.enemy) and battle.enemy.current_health>0
	if not seal_board.visible:return
	var title="La balanza"
	var text="El último naipe decide la sentencia"
	var caption="Alterna Ataque y Bloqueo para reducir 3 de daño"
	var ink=foil
	if previous>0:
		text="Último cierre · "+NAMES[previous]
	if rounds>0:
		title="El juicio"
		text="Cerrar con %s añade 6 de daño"%NAMES[mark]
		caption="Marca · %d turno%s"%[rounds,"s" if rounds>1 else ""]
	if offering:caption+="   ·   Ofrendas 1/2"
	if phase==Sentence.WARNING:
		title="La condena   ·   %d × 2"%CONDEMNATION_DAMAGE
		text="Ataques   %d      ◆      Bloqueos   %d"%[attacks,guards]
		caption="Iguala ambos (mín. 1) para anularla y aplicar Vulnerable"
		ink=Color("f0a189")
		if balanced():
			title="Balanza en equilibrio"
			caption="Cierra así para anular la condena y aplicar Vulnerable"
			ink=Color("f8df96")
		if rounds>0: text+="      ·      %s +6"%NAMES[mark]
	elif phase==Sentence.SPENT and chains_broken and battle.enemy.vulnerable_turns>0:
		title="La balanza no encuentra culpa"
		text="Vulnerable   ·   Daño ×1,5 este turno"
		caption=""
	elif phase==Sentence.SPENT and rounds<=0:
		title="Cadenas rotas" if chains_broken else "Condena cumplida"
		text="Último cierre · "+NAMES[previous]
		caption=""
	heading.text=title
	if heading.get_theme_color("font_color")!=ink:heading.add_theme_color_override("font_color",ink)
	line.text=text
	footer.text=caption
	seal_board.queue_redraw()

func draw_board():
	var size_y=92 if footer.text else 61
	for i in 14:
		var w=195.+i*9.
		seal_board.draw_rect(Rect2(-w,-8.-i*.6,w*2.,size_y+i*1.2),Color(.035,.023,.044,.104))
	for side in [-1,1]:
		for j in 24:
			var pt=Vector2((201+j*4)*side,12)
			seal_board.draw_line(pt,pt+Vector2(4*side,0),Color(foil,(1.-j/24.)*.75),1.25,true)
		preload("res://scripts/ui/ritual/astro41.gd").star(seal_board,Vector2(195*side,12),6.+sin(clock*2),foil)
