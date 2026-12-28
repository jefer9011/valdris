extends Control
## La intención pública y su explicación se derivan del mismo modelo que resuelve el turno.
const Metal=preload("res://scripts/ui/ritual/metal.gd")
var c
var chips:Array[Control]=[]
var last_content := ""
var previous:Control

var is_pack:=false
var subjects:Dictionary={}
var tool_name:Dictionary={}
func setup(combat):
	c=combat
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	is_pack=c.ring!=null and c.ring.pack
	if c.ring or c.captain or c.witness or c.dancer or c.coro52 or c.walker:
		for i in (3 if is_pack else 2 if c.ring and c.ring.has_method("golpe_gemelo") else 1):
			var chip:=Control.new()
			add_child(chip)
			chip.name="Intent"+str(i)
			chip.mouse_filter=MOUSE_FILTER_IGNORE
			chip.focus_mode=FOCUS_ALL
			chip.draw.connect(_paint.bind(i))
			chips.append(chip)

func showing() -> bool:
	return previous!=null and TooltipManager.anchor==previous and not TooltipManager.panels.is_empty() and TooltipManager.panels[0].modulate.a>0

func explain(node:Control,title:String,content:Callable):
	tool_name[node]=title
	subjects[node]=content
	if not node is Button:node.focus_mode=FOCUS_ALL

func _source(_i:int):
	if c.walker:return c.walker
	if c.coro52:return c.coro52
	return c.ring if c.ring else (c.captain if c.captain else (c.dancer if c.dancer else c.witness))

func _model(i:int):
	return c.ring.members[i] if c.ring else c.enemy

func _entry(i:int)->Dictionary:
	if c.coro52:return c.coro52.intencion57()
	var a=_source(i)
	var m=_model(i)
	var hidden:bool=c.interpreter!=null and not a.known()
	var key:Dictionary=a.intent(m) if c.ring else a.intent()
	if a.has_method("glass_play"):return a.reading(m,key)
	var text:String=key.name
	var details:String=""
	var col:=CombatPalette.intention(key.type)
	if m.stun_turns > 0:
		var state := "Aturdida" if c.interpreter else "Aturdido"
		return {"value":"—","icon":"curse","text":state,"color":UITokens.CAT_DEBUFF,
			"title":m.enemy_data.enemy_name+" · "+state,"detail":Glosario.text("stun",m.stun_turns),"hidden":false}
	if hidden:
		text="Sin traducir"
		col=Color("ceb4fb")
	elif key.type in ["ATTACK","BLOCK","SANITY_ATTACK"]:
		text+="  "+str(m.get_intent_value(key))
	if key.type=="BLOCK" and not hidden:col=CombatPalette.BLOCK
	if c.walker:
		details=m.enemy_data.tactical_hint
	elif c.witness:
		details=a.info.text
		col=a.COLORS[a.phase]
		text=a.info.text.get_slice("\n",0)
		details=details.trim_prefix(text).strip_edges()
	elif c.interpreter:
		details=a.detail.text+"\n\n"+a.echo_label.text
	elif c.harvest and a.has_method("lectura_segador"):
		return a.lectura_segador(m,key,col)
	elif c.harvest:
		match m.current_intention_index % 4:
			0: details="Desde el quinto turno, Segar inflige +3 de daño."
			1: details="Aplica Atadura durante 2 turnos. Al menos 9 de Bloqueo evitan la penalización adicional de Cosechar.\nBloqueo · %d/9"%mini(9,c.player_block)
			2: details="Sin Atadura, Cosechar pierde su bonificación."
			3: details="El Cosechador prepara la siguiente siega."
		if m.current_intention_index % 4 == 2 and a.bound > 0:
			var bonus := 14 if a.exposed else 7
			details="Atadura · +%d de daño incluido en Cosechar."%bonus
	elif c.captain or c.dancer:
		text=a.action.text
		details=a.detail.text
	else:
		details=a.detail.text
	if not hidden:
		if m.weak_turns:details+="\nDébil  "+str(m.weak_turns)
		if m.vulnerable_turns:details+="\nVulnerable  "+str(m.vulnerable_turns)
	var icon:="sword"
	if key.type=="ATTACK_IGNORE_BLOCK" or DamageRules.intent_pierce(key)>0:icon="pierce"
	elif c.witness or key.type=="SANITY_ATTACK":icon="eye"
	elif key.type in ["BLOCK","GUARD_ALL","SUMMON_AND_BLOCK"]:icon="guard"
	elif key.type=="BUFF":icon="star"
	elif not str(key.type).begins_with("ATTACK"):icon="curse"
	if not hidden:
		if a.has_method("golpe_gemelo"):
			if key.type=="CHANNEL":return {"value":"✦","ancho":96,"icon":"star","text":text,"color":col,"title":text,"detail":key.description,"hidden":false}
			var valor:int=m.get_intent_value(key)
			if key.name=="Tres campanadas":
				return {"value":"%d → %d → %d"%[valor,valor,valor],"ancho":208,"icon":icon,"text":text,"color":col,"title":text,"detail":"Filo → Incienso → Nebulosa. Rompe el sello para reducir la respuesta a un golpe de 5.","hidden":false}
			var doble:bool=key.type=="ATTACK_MULTI"
			var nombre := "El Filo" if i==0 else "Brasa"
			var titulo := nombre if key.name == nombre else nombre + " · " + str(key.name)
			var orden:String="Incensario → Filo" if key.name=="Rito Cruzado" else "Filo → Incensario"
			return {"value":"%d → %d"%[valor,valor] if doble else str(valor),"ancho":157 if doble else 96,
				"icon":icon,"text":text,"color":col,"title":titulo,
				"detail":orden+"\nCada impacto consume Bloqueo por separado." if doble else key.description,"hidden":false}
		if a.has_method("siega"):
			var extra:="Con tres, la próxima acción empieza con una siega de 8. Cada ataque siembra una espiga y cada impacto que quita vida añade otra. El Bloqueo perfecto resta una."
			if key.has("sweep"):
				var hit=m.get_intent_value({"type":"ATTACK","name":"Siega pendiente","value":key.sweep})
				extra="Antes de actuar, inflige %d de daño bloqueable."%hit
			details+="\nEspigas · %d/3. %s"%[a.grain,extra]
			if key.type=="BLOCK":
				return {"value":m.get_intent_value(key),"icon":icon,"text":text,"color":col,"title":"Espigadora de Ecos · "+key.name,"detail":key.description+details,"rito":"Siega · %d"%m.get_intent_value({"type":"ATTACK","value":key.sweep}) if key.has("sweep") else "Espigas · %d/3"%a.grain,"hidden":false}
		if a.has_method("hilvan") and a.expires==c.turn_count and a.pair.size()==2:
			details+="\nHilo · Jugar una de las dos cartas marcadas descarta la otra."
		var parts:=preload("res://scripts/combat/precision.gd").split(c,m,key)
		if parts>1:
			var sequence:=PackedStringArray()
			for j in parts:
				sequence.append(str(preload("res://scripts/combat/precision.gd").portion(m.get_intent_value(key),parts,j,key)))
			if a.has_method("siega"):
				return {"value":" → ".join(sequence),"rito":"Siega · %d"%m.get_intent_value({"type":"ATTACK","value":key.sweep}) if key.has("sweep") else "Espigas · %d/3"%a.grain,"ancho":157,"icon":"sword","text":text,"color":col,"title":"Espigadora de Ecos · "+key.name,"detail":key.description+"\nImpactos · "+" → ".join(sequence)+details,"hidden":false}
			details+="\nRáfaga · "+" + ".join(sequence)+" de daño."
		if key.type=="ATTACK_IGNORE_BLOCK":details+="\nIgnora el Bloqueo."
		elif DamageRules.intent_pierce(key)>0:details+="\nPerforación · %d de daño atraviesan el Bloqueo."%DamageRules.intent_pierce(key)
		if a.has_method("hilvan") and key.name=="Bordar el destino":
			return {"value":m.get_intent_value(key),"icon":icon,"text":text,"color":col,"title":"El Descosido · Bordar el destino","detail":key.description+details,"rito":"Costura · %d/2"%a.stitches if a.stitches else "Hilo roto","hidden":false}
		if a.has_method("hilvan") and key.name=="Hilván":
			return {"value":m.get_intent_value(key),"icon":icon,"text":text,"color":col,"title":"El Descosido · Hilván","detail":key.description+details,"rito":["Abertura usada","Abertura +6","Hilván · 2"][a.stitches],"hidden":false}
		var rule:=str(key.get("description","")).strip_edges()
		# El Cosechador ya explica su regla en el detalle; no repetirla.
		if rule and not details.contains(rule) and not c.harvest and not c.witness and not (c.captain and c.captain.phase == 3):details=rule+"\n"+details
	if is_pack:details=details.replace("     /     "," · ").replace("     ·     "," · ")
	if key.type=="BIND":col=CombatPalette.VULNERABLE
	if c.captain and c.captain.phase == 3:
		# Es una reacción, no una intención de ganar cero de bloqueo.
		var refleja: bool = c.captain.mirror()
		return {"icon":"mirror" if refleja else "guard", "color":Metal.GOLD,
			"value":"100%" if refleja else str(c.captain.guard_damage()),
			"ancho":134 if refleja else 96, "hidden":false, "text":text,
			"title":m.enemy_data.enemy_name+"  ·  "+text, "detail":details}
	return {"value":-1 if hidden else m.get_intent_value(key),"icon":icon,"text":text,"color":col,"title":(text if c.witness else m.enemy_data.enemy_name+"  ·  "+text),"detail":details,"hidden":hidden}

func _panel(i:int)->Rect2:
	if c.walker:return Rect2(c.walker.feet().x-91.,74.,230.,56.)
	if c.coro52:return Rect2(c.coro52.axis()-420.,95.,180.,56.)
	if c.ring:return c.ring.panel(i)
	var a=_source(i)
	return Rect2(a.eye().x+199,132,230,44) if c.witness else Rect2(a.feet().x-115,86+preload("res://scripts/ui/ritual/escenario.gd").margin(size),230,44)

func _paint(i:int):
	var chip:=chips[i]
	var entry:Dictionary=chip.get_meta("entry",{})
	if entry.is_empty():return
	var p:=chip.size*.5 if entry.hidden else Vector2(27,28)
	var hot:=chip==previous or chip.has_focus()
	if hot:
		for rad in range(37,27,-1):
			chip.draw_circle(p,rad,Color(Metal.IVORY,.035),true,-1,true)
		for angle in [-PI/2,PI/2]:
			chip.draw_arc(p,31,angle-.48,angle+.48,20,Metal.IVORY,1.5,true)
	if not entry.hidden:
		var font:=ThemeDB.fallback_font
		var strip:=RitualDesign.box(Color("100c12cc" if hot else "100c1299"),Color(Metal.LINE,.62 if hot else .24),1,0)
		strip.set_corner_radius_all(14)
		strip.shadow_size=7
		strip.shadow_color=Color("06040966")
		chip.draw_style_box(strip,Rect2(26,9,chip.size.x-26,38))
		chip.draw_string(font,Vector2(54,37),str(entry.value),HORIZONTAL_ALIGNMENT_CENTER,chip.size.x-57,24,entry.color)
		if entry.get("rito","")!="":
			chip.draw_string_outline(font,Vector2(-37,77),entry.rito,HORIZONTAL_ALIGNMENT_CENTER,chip.size.x+74,17,4,Color("100914"))
			chip.draw_string(font,Vector2(-37,77),entry.rito,HORIZONTAL_ALIGNMENT_CENTER,chip.size.x+74,17,Metal.GOLD)
		if entry.get("hereda",false):
			preload("res://scripts/ui/ritual/astro41.gd").star(chip,Vector2(chip.size.x-3,10),9.,Metal.GOLD)
	var ink:Color=entry.color
	chip.draw_circle(p,27,Color("0d090ad9" if hot else "0d090aa8"),true,-1,true)
	chip.draw_arc(p,26,0,TAU,48,Metal.IVORY if chip==previous or chip.has_focus() else Metal.LINE,2,true)
	chip.draw_arc(p,22,0,TAU,48,Color(ink,.42),1,true)
	if not entry.hidden:
		var phase:=Time.get_ticks_msec()*.001
		chip.draw_arc(p,30,phase,phase+2.25,36,Metal.GOLD,1.3,true)
		preload("res://scripts/ui/ritual/astro41.gd").star(chip,p+Vector2.UP*30,5.5,Metal.IVORY)
	if c.interpreter and entry.hidden:
		chip.draw_texture_rect(c.interpreter.RUNES[c.interpreter.word],Rect2(p-Vector2(22,14),Vector2(44,28)),false)
	else:
		preload("res://scripts/ui/ritual/insignia.gd").symbol(chip,p,entry.icon,ink)

var cursor:=Vector2(-1,-1)

func _input(event:InputEvent):
	if event is InputEventMouseMotion:
		cursor=get_global_transform_with_canvas().affine_inverse()*event.position

func _notification(what:int):
	if what==NOTIFICATION_WM_MOUSE_EXIT:
		cursor=Vector2(-1,-1)

var arc_time:=0.
func _process(dt:float):
	arc_time+=dt
	if arc_time>=.05:
		arc_time=0.
		for node in chips:node.queue_redraw()
	var active:Control=null
	var title:=""
	var content:=""
	for i in chips.size():
		var chip:=chips[i]
		var m=_model(i)
		var a=_source(i)
		chip.visible=is_instance_valid(m) and m.current_health>0 and a.visible and (not c.walker or c.walker.rise>=.98)
		if not chip.visible:continue
		var entry:=_entry(i)
		var span:=Vector2(56 if entry.hidden else entry.get("ancho",96),56)
		var rect:=Rect2(_panel(i).get_center()-span*.5,span)
		chip.position=rect.position
		chip.size=rect.size
		if entry!=chip.get_meta("entry",{}):
			chip.set_meta("entry",entry)
			chip.queue_redraw()
		var foot:Vector2=rect.end if c.coro52 else a.origin()+Vector2(a.SIZE*.5,a.SIZE*.93) if c.witness else (a.feet(i) if c.ring else a.feet())
		var width:=158 if is_pack else 170
		var area:=Rect2(foot.x-width,rect.end.y,width*2,foot.y+62-rect.end.y)
		if a.has_method("golpe_gemelo"):area=Rect2(foot.x-135,rect.end.y,270,foot.y+62-rect.end.y)
		if c.witness:area=Rect2(foot.x-202,86,404,618)
		if c.coro52:area=rect.grow_individual(0,0,0,26 if entry.rito!="" else 0)
		if rect.has_point(cursor) or area.has_point(cursor) or chip.has_focus():
			active=chip
			title=entry.title
			content=entry.detail
	for node in subjects:
		if not node.is_visible_in_tree():continue
		if node.get_global_rect().has_point(get_global_transform()*cursor) or (node.has_focus() and (not node is Button or cursor==Vector2(-1,-1))):
			active=node
			title=tool_name[node]
			content=subjects[node].call()
	if not c._help_available() or c._enemy_turn_active or c._action_in_progress or c.combat_ui.log_panel.visible or is_instance_valid(c._tooltip_anchor):active=null
	if previous!=active:
		if is_instance_valid(previous):
			previous.queue_redraw()
			TooltipManager.dismiss(previous)
		previous=active
		if c.ring and c.ring.has_method("golpe_gemelo"):
			c.ring.foco_lectura = chips.find(active) if active else -1
		if active: active.queue_redraw()
		last_content=""
	if not active: return
	var signature := title+"\n"+content
	if signature==last_content: return
	last_content=signature
	var info := TooltipData.new(title,content,KeywordRegistry.accent_color(title),"hud")
	var zones:Array[Rect2] = c.tooltip_exclusions()
	if active in chips:
		var index := chips.find(active)
		var entry:Dictionary = active.get_meta("entry")
		var model = _model(index)
		info.kind = "intent"
		if is_pack:
			info.sabueso = index
			info.figura = c.ring
		elif c.walker and c.walker.poses.body:
			info.figura = c.walker.poses.body
		elif c.ring and c.ring.has_method("balanced"):
			info.figura = c.ring.skin_node
		elif c.coro52:
			info.figura = c.coro52.masks
		elif not (c.ring and c.ring.has_method("golpe_gemelo")):
			info.figura = _source(index)
		if c.ring and c.ring.has_method("golpe_gemelo"):
			info.lado_acolito = -1 if index == 0 else 1
		for vecino in chips:
			if vecino != active and vecino.is_visible_in_tree():
				info.otras_intenciones.append(vecino.get_global_rect().grow(4.))
		info.accent = entry.color
		info.insignia = "" if entry.hidden else entry.icon
		if not entry.get("rito", "").is_empty(): info.pie_intencion = 28.
		if c.interpreter:
			info.title = model.enemy_data.enemy_name
			var a = c.interpreter
			info.primary = "Lengua del Umbral · Sin traducción"
			info.accent = UITokens.CAT_SANITY
			if model.stun_turns:
				info.primary = Glosario.text("stun",model.stun_turns)
			elif a.known():
				var move:Dictionary = a.intent(model)
				var tag:String = ["El objetivo pierde 6 de Cordura.","Maldición · +8 de daño al siguiente golpe.","Gesto interrumpido." if a.interrupted() else "Dos ataques reducen el daño base a 9."][a.word]
				info.accent = UITokens.CAT_DAMAGE
				info.primary = "%s · %s\n%d de daño · %s"%[move.name,move.description,model.get_intent_value(move),tag]
			if a.curse and a.known() and not model.stun_turns:
				info.primary += "\nOrva activa · Plegaria Menor o Absolución disipan la maldición."
			if not a.echo.is_empty():
				info.secondary_header = "ÚLTIMO GESTO"
				info.secondary = a.echo.get_slice("   ·   ",0)+" · "+a.echo.get_slice("   ·   ",1).replace("   /   "," / ")+" "+a.echo.get_slice("   ·   ",2)
		else:
			var lines := PackedStringArray()
			for raw in content.split("\n",false):
				var line := raw.strip_edges()
				if line!="" and not title.contains(line) and not lines.has(line): lines.append(line)
			info.primary = "\n".join(lines)
	TooltipManager.request(active,info,zones)
