extends Node2D
const Rooms=preload("res://scripts/combat/bestiario.gd")
static var paint:Array=[]
var voice=preload('res://voz213.gd').new()
var battle
var time:=0.
var rise:=0.
var retreat:=0.
var impact:=0.
var strike:=0.
var guard:=0.
var blade:=false
var hp:=0
var toe_x:=1438.

func intent()->Dictionary:
	return battle.enemy.active_intention()

func feet()->Vector2:
	return to_global(anchors()[1])
var light:ColorRect
var poses=preload("res://fiel212.gd").new()
var edge:=Color("f84b32")
var scene_id:=""

static func remember(c):
	paint.clear()
	for n in c.combat_ui.ritual_layout.backdrop.get_children():
		if n is TextureRect and n.visible and n.texture and n.modulate.a>.02:
			paint.append([n.texture,n.material,n.modulate,n.stretch_mode,n.texture_filter])
			print("ORIGEN210 ",n.texture.resource_path)
	RunState.run_metrics.shadow209.room=Rooms.ORIGEN.get(RunState.current_enemy_path.get_file().get_basename(),10)

func setup(c,restored:bool):
	battle=c
	add_child(voice)
	voice.setup(["alzar","cubrir","corte","caida","herida","volver"])
	var ground=preload("res://huella213.gd").new()
	ground.actor=self
	c.add_child(ground)
	c.move_child(ground,c.get_node("EnemyContainer").get_index())
	var dust=preload("res://polvo212.gd").new()
	c.add_child(dust)
	c.move_child(dust,c.get_node("EnemyContainer").get_index())
	dust.setup(self)
	var wall=c.combat_ui.ritual_layout.backdrop
	for child in wall.get_children():child.hide()
	if paint.is_empty():
		var room=int(RunState.run_metrics.shadow209.get("room",4))
		Rooms.montar(c,room)
	else:
		for item in paint:
			var tex=TextureRect.new()
			tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			tex.mouse_filter=Control.MOUSE_FILTER_IGNORE
			tex.texture=item[0]
			tex.material=item[1]
			tex.modulate=item[2]
			tex.stretch_mode=item[3]
			tex.texture_filter=item[4]
			wall.add_child(tex)
			tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			scene_id=tex.texture.resource_path
			print("HEREDA210 ",scene_id)
		paint.clear()
	light=ColorRect.new()
	light.mouse_filter=Control.MOUSE_FILTER_IGNORE
	light.material=ShaderMaterial.new()
	light.material.shader=preload("res://carmesi210.gdshader")
	wall.add_child(light)
	light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp=c.enemy.current_health
	var area=c.enemy.detection_area
	area.get_node("CollisionShape2D").shape.size=Vector2(336,485)
	area.position=Vector2(173,350)

	c.enemy.get_node("IntentPlate").hide()
	c.enemy.intent_container.hide()
	c.enemy.health_bar_ui.hide()
	c.enemy.enemy_name_label.hide()
	c.enemy.sprite.self_modulate.a=0
	c.enemy.sprite.hide()
	c.enemy.health_changed.connect(hurt)
	if restored:rise=1.
	else:c.enemy.modulate.a=0

func hurt(value:int,_maximum:int):
	if value<hp:
		impact=1.
		if value>0:
			poses.play("hurt",.09)
			voice.cue("herida")
	hp=value

func emerge():
	print("NACE210 ",battle.player_visual.clea.to_global(battle.player_visual.clea.follow))
	await get_tree().create_timer(.37).timeout
	var tw=create_tween()
	voice.cue("alzar")
	tw.tween_property(self,"rise",1.,2.15)
	await tw.finished
	print("ENPIE210")

func act(move):
	blade=move.name=="Cae la espada"
	var prop="guard" if move.type=="BLOCK" else "strike"
	poses.play("guard" if prop=="guard" else ("fall" if blade else "cut"),.78 if blade else .65)
	print("GESTO210 ",move.name)
	var cue="cubrir" if prop=="guard" else ("caida" if blade else "corte")
	var audio=create_tween()
	audio.tween_interval(.19 if cue=="corte" else .105)
	audio.tween_callback(voice.cue.bind(cue))
	var tw=create_tween()
	tw.tween_property(self,prop,-.17,.29).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self,prop,1.,.49 if blade else .36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	create_tween().tween_property(self,prop,0.,.72).set_trans(Tween.TRANS_SINE)

func release():
	voice.cue("volver")
	print("VUELVE210")
	var tw=create_tween()
	tw.tween_property(self,"retreat",1.,1.55).set_trans(Tween.TRANS_SINE)
	await tw.finished

func _process(dt):
	if not is_instance_valid(battle) or not is_instance_valid(battle.player_visual):return
	time+=dt
	if not poses.body:poses.mount(self)
	poses.tick(dt,strike,guard,blade,impact)
	impact=maxf(0,impact-dt*3.6)
	if is_instance_valid(battle.enemy):
		battle.enemy.intent_container.hide()
		battle.enemy.health_bar_ui.hide()
		battle.enemy.enemy_name_label.hide()
		battle.enemy.sprite.hide()
		if rise<1. or retreat>0.:battle.enemy.modulate.a=smoothstep(.79,.99,rise)*(1.-smoothstep(0.,.28,retreat))
	var level=smoothstep(.03,.78,rise)*(1.-retreat)
	light.material.set_shader_parameter("strength",level)
	queue_redraw()

func anchors()->Array[Vector2]:
	var clea=battle.player_visual.clea
	var origin=to_local(clea.to_global(Vector2(clea.follow.x,0.)))
	# El modelo se libera antes de que termine el regreso al pie de Clea.
	if is_instance_valid(battle.enemy):
		toe_x=to_local(battle.enemy.sprite_container.global_position).x+battle.enemy.sprite_container.size.x*.5-32.
	var reach=smoothstep(0.,.53,rise)*(1.-smoothstep(.49,1.,retreat))
	return [origin,origin.lerp(Vector2(toe_x,origin.y),reach)]

func _draw():
	if not is_instance_valid(battle) or rise<=0 or retreat>=1.:
		if poses.body:poses.body.hide()
		return
	var ends=anchors()
	var origin:Vector2=ends[0]
	var foot:Vector2=ends[1]
	edge=Color("ffd58c") if is_instance_valid(battle.enemy) and battle.enemy.is_targeted else Color("f84b32")
	var black=Color("12080e")
	var flow=smoothstep(.31,.94,rise)*(1.-smoothstep(.03,.67,retreat))
	if flow<.015:
		if poses.body:poses.body.hide()
		return
	var points=poses.paint(self,foot,flow,impact)
	var tip:Vector2=points[0]
	var shoulder:Vector2=points[1]
	draw_set_transform(foot)
	if strike>.35:
		var clea=battle.player_visual.clea
		var dest=to_local(clea.to_global(clea.follow))+Vector2(82,-175)-foot
		var p=tip.lerp(dest,smoothstep(.35,.99,strike))
		var cut=PackedVector2Array()
		for q in 25:
			var u=q/24.
			cut.append(tip.lerp(p,u)+Vector2(0,sin(u*PI)*(78. if blade else -51.)*strike))
		for k in 3:
			draw_polyline(cut,Color(.12,.04,.21,.125),39.-k*9.,true)
		for i in 40:
			var j=(i*7+int(time*48.))%24
			var q=cut[j]+Vector2(0,sin(i*2.39+time*4.)*(7.+i%15))
			draw_circle(q,1.+i%3,black if i%6 else Color("fdc271"))
		draw_polyline(cut,black,9.,true)
		draw_polyline(cut,edge,2.,true)
	if guard>.15:
		for k in 3:
			draw_arc(shoulder,135.+k*9,2.14+.18*k,4.43-.15*k,48,Color(.078,.022,.066,guard),4.,true)
			draw_arc(shoulder,136.+k*9,2.14+.18*k,4.43-.15*k,48,Color(1,.52,.17,guard*.8),1.,true)
	draw_set_transform(Vector2.ZERO)
