extends Control
## La intención pública y su explicación se derivan del mismo modelo que resuelve el turno.
const Metal=preload("res://scripts/ui/ritual/metal.gd")
var c
var chips:Array[Control]=[]
var tip:PanelContainer
var head:Label
var body:RichTextLabel
var last_content:=""
var dwell:=0.
var previous:Control

var is_pack:=false
var subjects:Dictionary={}
var tool_name:Dictionary={}
func setup(combat):
	c=combat
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	is_pack=c.ring!=null and c.ring.pack
	if c.ring or c.captain or c.witness or c.dancer or c.coro52:
		for i in (3 if is_pack else 1):
			var chip:=Control.new()
			add_child(chip)
			chip.name="Intent"+str(i)
			chip.mouse_filter=MOUSE_FILTER_IGNORE
			chip.focus_mode=FOCUS_ALL
			chip.draw.connect(_paint.bind(i))
			chips.append(chip)
	tip=PanelContainer.new()
	tip.name="BattleTip"
	tip.z_index=190
	tip.mouse_filter=MOUSE_FILTER_IGNORE
	var box:=RitualDesign.tooltip_panel(RitualDesign.GOLD)
	tip.add_theme_stylebox_override("panel",box)
	# El tapete está en la capa 5 y la mano en la 20.
	var help_layer:=CanvasLayer.new()
	help_layer.layer=35
	add_child(help_layer)
	help_layer.add_child(tip)
	var column:=VBoxContainer.new()
	column.mouse_filter=MOUSE_FILTER_IGNORE
	tip.add_child(column)
	column.add_theme_constant_override("separation",4)
	head=RitualDesign.label("",20,Color("ffd490"),true)
	body=RichTextLabel.new()
	body.bbcode_enabled=true
	body.fit_content=true
	body.scroll_active=false
	RitualDesign.reading_text(body)
	body.add_theme_font_size_override("normal_font_size",18)
	for label in [head,body]:
		label.add_theme_constant_override("outline_size",1)
		label.add_theme_color_override("font_outline_color",Color("09060bd0"))
		label.mouse_filter=MOUSE_FILTER_IGNORE
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x=280
		column.add_child(label)
	tip.hide()

func explain(node:Control,title:String,content:Callable):
	tool_name[node]=title
	subjects[node]=content
	if not node is Button:node.focus_mode=FOCUS_ALL

func _source(_i:int):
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
	var text:String=key.name
	var details:String=""
	var col:=CombatPalette.intention(key.type)
	if m.stun_turns:
		text="Aturdido"
	elif hidden:
		text="Sin traducir"
		col=Color("ceb4fb")
	elif key.type in ["ATTACK","BLOCK","SANITY_ATTACK"]:
		text+="  "+str(m.get_intent_value(key))
	if key.type=="BLOCK" and not hidden:col=CombatPalette.BLOCK
	if c.witness:
		details=a.info.text
		col=a.COLORS[a.phase]
		text=a.info.text.get_slice("\n",0)
		details=details.trim_prefix(text).strip_edges()
	elif c.interpreter:
		details=a.detail.text+"\n\n"+a.echo_label.text
	elif c.harvest:
		details=a.detail.text.get_slice("\n",2)+"\n"+a.detail.text.get_slice("\n",3)
		if text=="Atar":details+="\nCon 9 de bloqueo evitas el daño adicional de Cosechar."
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
	elif m.stun_turns or not str(key.type).begins_with("ATTACK"):icon="curse"
	if not hidden and not m.stun_turns:
		if key.type=="ATTACK_IGNORE_BLOCK":details+="\nROMPE ESCUDO · ignora todo tu bloqueo."
		elif DamageRules.intent_pierce(key)>0:details+="\nROMPE ESCUDO · tu bloqueo no cubre %d de este golpe."%DamageRules.intent_pierce(key)
		var rule:=str(key.get("description","")).strip_edges()
		# El Cosechador ya explica su regla en el detalle; no repetirla.
		if rule and not details.contains(rule) and not c.harvest:details=rule+"\n"+details
	if is_pack:details=details.replace("     /     "," · ").replace("     ·     "," · ")
	if key.type=="BIND":col=CombatPalette.VULNERABLE
	if c.captain and c.captain.phase == 3 and not m.stun_turns:
		# Es una reacción, no una intención de ganar cero de bloqueo.
		var refleja: bool = c.captain.mirror()
		return {"icon":"mirror" if refleja else "guard", "color":Metal.GOLD,
			"value":"100%" if refleja else str(c.captain.guard_damage()),
			"ancho":134 if refleja else 96, "hidden":false, "text":text,
			"title":m.enemy_data.enemy_name+"  ·  "+text, "detail":details}
	return {"value":-1 if hidden else m.get_intent_value(key),"icon":icon,"text":text,"color":col,"title":(text if c.witness else m.enemy_data.enemy_name+"  ·  "+text),"detail":details,"hidden":hidden}

func _panel(i:int)->Rect2:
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
		chip.visible=is_instance_valid(m) and m.current_health>0 and a.visible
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
	if not c._help_available() or c._enemy_turn_active or c._action_in_progress or c.combat_ui.log_panel.visible or not c.active_tooltips.is_empty():active=null
	if previous!=active:
		if previous:previous.queue_redraw()
		previous=active
		if active:active.queue_redraw()
		dwell=0
	dwell+=dt
	if not active or dwell<.16:
		tip.hide()
		return
	title="✦   "+title
	if title!=head.text or last_content!=content:
		head.text=title
		last_content=content
		# Los paneles del HUD explican términos al pie; las intenciones se quedan compactas.
		body.text=Glosario.rich(content,[title.trim_prefix("✦   ")]) if active in subjects else CombatPalette.words(content)
		tip.reset_size()
	var bounds:=active.get_global_rect()
	var x:=bounds.position.x-tip.size.x-17.0 if bounds.get_center().x>size.x*.5 else bounds.end.x+17
	var y:=clampf(bounds.get_center().y-tip.size.y*.5,76,maxf(76,size.y-tip.size.y-18))
	if active in chips and is_pack and bounds.position.y-tip.size.y>=80:
		y=maxf(70,bounds.position.y-tip.size.y-10)
		x=bounds.get_center().x-tip.size.x*.5
	tip.position=Vector2(clampf(x,10,size.x-tip.size.x-10),y).round()
	tip.modulate.a=smoothstep(.16,.29,dwell)
	tip.show()
