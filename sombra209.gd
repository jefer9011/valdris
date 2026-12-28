extends "res://scripts/map/augurios.gd"

const PATH="res://sombra209.tres"
signal decision(index:int)


static func remember(m:Dictionary, offer:Array, chosen:String)->CardData:
	if m.has("shadow209"): return null
	var counts:Dictionary=m.get("omissions209",{})
	var seen={}
	var first:CardData
	for card in offer:
		if card.id==chosen or seen.has(card.id):continue
		seen[card.id]=true
		counts[card.id]=int(counts.get(card.id,0))+1
		if counts[card.id]==3 and first==null:first=card
	m.omissions209=counts
	if first:
		m.shadow209={"id":first.id,"path":first.resource_path,"name":first.card_name,"phase":"offer","previous":RunState.current_enemy_path,"elite":RunState.last_combat_was_elite,"damage":first.damage,"block":first.block}
	return first

static func art()->Texture2D:
	return preload("res://sombra209.png")

static func prepare(data:EnemyData):
	var info:Dictionary=RunState.run_metrics.shadow209
	var guard:bool=info.damage<=0
	var power:int=clampi(int(info.block if guard else info.damage)+4,7,14)
	data.art_texture=art()
	data.tactical_hint="La sombra recuerda %s. Cada tres turnos repite su gesto."%info.name
	data.intentions.assign([
		{"name":info.name,"type":"BLOCK" if guard else "ATTACK","value":power,"description":"Eco de la carta abandonada. "+("Gana %d de bloqueo." if guard else "Ataca por %d.")%power},
		{"name":"El paso de más","type":"ATTACK","value":9,"description":"La sombra avanza y ataca por 9."},
		{"name":"Cae la espada","type":"ATTACK","value":15,"description":"La hoja pierde el equilibrio. Ataque de 15."}])


var recovered:=false
func _cycle()->String:
	return "LA SOMBRA   ·   "+("REGRESO" if recovered else "AUGURIO")

func _add(label:String,note:String,index:int):
	var item=option(str(index),label,"")
	item.note=note
	book.options.append(item)

func open(won:bool)->int:
	recovered=won
	if not won:AudioManager.set_context("verde_augurio")
	name="Augurio209"
	layer=124
	motion=MapRitualDesign.motion_enabled
	accent=Color("f49b76")
	var info:Dictionary=RunState.run_metrics.shadow209
	var line:String="Clea se detuvo. Oyó una pisada más.\n\nTres veces dejaste atrás «%s». Las tres veces, tu sombra se agachó a recogerla."%info.name
	if won:line="Esta vez, al detenerte, sólo oyes tus pasos.\n\nEntre la suela y la piedra encuentras «%s». Aún está tibia."%info.name
	book={"key":"sombra","title":"La que sigue andando","line":line,"options":[],"whisper":""}
	if won:
		_add("Conservar el mazo","Dejar la carta en el suelo.",-1)
		var seen={}
		for i in RunState.current_deck.size():
			var c=RunState.current_deck[i]
			if c.id in ["bv_escudo","bv_golpe","bv_avanzar"] and c.id!=info.id and not seen.has(c.id):
				seen[c.id]=true
				_add("Entregar "+c.card_name,"Sustituirla por "+info.name+".",i)
	else:
		_add("Pisarle el pie","Volver al mapa sin coste.",-1)
		_add("Dar un paso más","Combatir por la carta. Si caes, termina la expedición.",0)
	_display("sombra",art())
	if not won:
		var sound=preload("res://voz213.gd").new()
		add_child(sound)
		sound.setup(["paso"])
		var step=create_tween()
		step.tween_interval(.47)
		step.tween_callback(sound.cue.bind("paso"))
	for i in actions.get_child_count():actions.get_child(i).name="Opcion"+str(i)
	if motion:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://presagio212.gdshader")
		picture.material=mat
		mat.set_shader_parameter("rest",won)
	print("AUGURIO209 ",info," VIDA ",RunState.player_current_health," CORDURA ",RunState.player_current_sanity)
	var picked:Dictionary=await chosen
	queue_free()
	return int(picked.get("id","-1"))

func _paint():
	if not motion or not picture.material:return
	picture.material.set_shader_parameter("seconds",clock)
	if clock<.4:return
	var scale_art=pen.size/Vector2(1024,1536)
	for i in 38:
		var u=fposmod(i*.618+clock*(.075+.011*(i%5)),1.)
		var x=338.+(i%11)*41.+u*58.+23.*sin(i+u*6.)
		var y=1340.+(x-309.)*.307-u*(160.+i%7*72.)
		var a=sin(u*PI)*.75
		var p=Vector2(x,y)*scale_art
		pen.draw_line(p,p+Vector2(sin(i+clock)*2,-2-i%4),Color(.065,.02,.02,a),1.4,true)
